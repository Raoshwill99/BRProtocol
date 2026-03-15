;; Bitcoin Restaking Protocol (BRP)
;; Stage 1: Restaking Vault Contract
;; Handles sBTC deposits, withdrawals, and stake tracking

;; ============================================================
;; TRAITS
;; ============================================================

;; SIP-010 Fungible Token Trait (defined inline for portability)
(define-trait sip-010-trait
  (
    ;; Transfer tokens
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))

    ;; Get token name
    (get-name () (response (string-ascii 32) uint))

    ;; Get token symbol
    (get-symbol () (response (string-ascii 32) uint))

    ;; Get number of decimals
    (get-decimals () (response uint uint))

    ;; Get balance of a principal
    (get-balance (principal) (response uint uint))

    ;; Get total supply
    (get-total-supply () (response uint uint))

    ;; Get token URI
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)
;; ============================================================
;; CONSTANTS
;; ============================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ZERO-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-VAULT-PAUSED (err u103))
(define-constant ERR-TRANSFER-FAILED (err u104))

;; ============================================================
;; DATA VARS
;; ============================================================

;; Total sBTC deposited across all stakers
(define-data-var total-staked uint u0)

;; Pause switch for emergency use
(define-data-var vault-paused bool false)

;; ============================================================
;; DATA MAPS
;; ============================================================

;; Tracks each staker's deposited balance
(define-map staker-balance
  { staker: principal }
  { amount: uint }
)

;; Tracks deposit timestamp per staker (for future reward calculation)
(define-map staker-deposit-block
  { staker: principal }
  { block: uint }
)

;; ============================================================
;; READ-ONLY FUNCTIONS
;; ============================================================

;; Get a staker's current balance
(define-read-only (get-balance (staker principal))
  (default-to
    { amount: u0 }
    (map-get? staker-balance { staker: staker })
  )
)

;; Get total staked in the vault
(define-read-only (get-total-staked)
  (var-get total-staked)
)

;; Get the block at which staker deposited
(define-read-only (get-deposit-block (staker principal))
  (default-to
    { block: u0 }
    (map-get? staker-deposit-block { staker: staker })
  )
)

;; Check if vault is paused
(define-read-only (is-paused)
  (var-get vault-paused)
)

;; ============================================================
;; PRIVATE FUNCTIONS
;; ============================================================

;; Check caller is contract owner
(define-private (is-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; ============================================================
;; PUBLIC FUNCTIONS
;; ============================================================

;; --- DEPOSIT ---
;; User deposits sBTC into the restaking vault
(define-public (deposit (token <sip-010-trait>) (amount uint))
  (begin
    ;; Vault must not be paused
    (asserts! (not (var-get vault-paused)) ERR-VAULT-PAUSED)

    ;; Amount must be greater than zero
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)

    ;; Transfer sBTC from user to this contract
    (match (contract-call? token transfer amount tx-sender (as-contract tx-sender) none)
      success
        (begin
          ;; Update staker balance
          (let ((current-balance (get amount (get-balance tx-sender))))
            (map-set staker-balance
              { staker: tx-sender }
              { amount: (+ current-balance amount) }
            )
          )

          ;; Record deposit block
          (map-set staker-deposit-block
            { staker: tx-sender }
            { block: block-height }
          )

          ;; Update total staked
          (var-set total-staked (+ (var-get total-staked) amount))

          (ok true)
        )
      error ERR-TRANSFER-FAILED
    )
  )
)

;; --- WITHDRAW ---
;; User withdraws their sBTC from the vault
(define-public (withdraw (token <sip-010-trait>) (amount uint))
  (begin
    ;; Vault must not be paused
    (asserts! (not (var-get vault-paused)) ERR-VAULT-PAUSED)

    ;; Amount must be greater than zero
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)

    ;; Check staker has enough balance
    (let ((current-balance (get amount (get-balance tx-sender))))
      (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)

      ;; Transfer sBTC back to user
      (match (as-contract (contract-call? token transfer amount tx-sender tx-sender none))
        success
          (begin
            ;; Update staker balance
            (map-set staker-balance
              { staker: tx-sender }
              { amount: (- current-balance amount) }
            )

            ;; Update total staked
            (var-set total-staked (- (var-get total-staked) amount))

            (ok true)
          )
        error ERR-TRANSFER-FAILED
      )
    )
  )
)

;; ============================================================
;; ADMIN FUNCTIONS
;; ============================================================

;; Pause the vault (emergency use only)
(define-public (pause-vault)
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (var-set vault-paused true)
    (ok true)
  )
)

;; Unpause the vault
(define-public (unpause-vault)
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (var-set vault-paused false)
    (ok true)
  )
)