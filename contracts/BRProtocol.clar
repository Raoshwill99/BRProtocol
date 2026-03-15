;; Bitcoin Restaking Protocol (BRP)
;; Stage 2: AVS Registry Contract
;; Protocols register as Actively Validated Services (AVS)
;; and define their reward rates, min stake, and slashing rules

;; ============================================================
;; CONSTANTS
;; ============================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ZERO-AMOUNT (err u101))
(define-constant ERR-AVS-NOT-FOUND (err u102))
(define-constant ERR-AVS-ALREADY-EXISTS (err u103))
(define-constant ERR-AVS-INACTIVE (err u104))
(define-constant ERR-INVALID-REWARD-RATE (err u105))
(define-constant ERR-REGISTRY-PAUSED (err u106))

;; Maximum reward rate allowed: 50% (represented as 5000 basis points)
(define-constant MAX-REWARD-RATE u5000)

;; ============================================================
;; DATA VARS
;; ============================================================

;; Auto-incrementing AVS ID counter
(define-data-var avs-count uint u0)

;; Pause switch for emergency use
(define-data-var registry-paused bool false)

;; ============================================================
;; DATA MAPS
;; ============================================================

;; Core AVS registry stores all registered services
(define-map avs-registry
  { avs-id: uint }
  {
    name: (string-ascii 64),
    owner: principal,
    reward-rate: uint,        ;; in basis points e.g. 500 = 5%
    min-stake: uint,          ;; minimum sBTC required to delegate
    slash-percentage: uint,   ;; % of stake slashed on misbehavior (basis points)
    active: bool,
    registered-block: uint,
    total-delegated: uint     ;; total sBTC delegated to this AVS
  }
)

;; Index to check if a principal already owns an AVS
(define-map avs-owner-index
  { owner: principal }
  { avs-id: uint }
)

;; ============================================================
;; READ-ONLY FUNCTIONS
;; ============================================================

;; Get full AVS details by ID
(define-read-only (get-avs (avs-id uint))
  (map-get? avs-registry { avs-id: avs-id })
)

;; Get AVS ID owned by a principal
(define-read-only (get-avs-by-owner (owner principal))
  (map-get? avs-owner-index { owner: owner })
)

;; Get total number of registered AVS services
(define-read-only (get-avs-count)
  (var-get avs-count)
)

;; Check if an AVS is active
(define-read-only (is-avs-active (avs-id uint))
  (match (map-get? avs-registry { avs-id: avs-id })
    avs (get active avs)
    false
  )
)

;; Get total sBTC delegated to a specific AVS
(define-read-only (get-total-delegated (avs-id uint))
  (match (map-get? avs-registry { avs-id: avs-id })
    avs (get total-delegated avs)
    u0
  )
)

;; Check if registry is paused
(define-read-only (is-paused)
  (var-get registry-paused)
)

;; ============================================================
;; PRIVATE FUNCTIONS
;; ============================================================

;; Check caller is contract owner
(define-private (is-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Validate reward rate is within acceptable bounds
(define-private (is-valid-reward-rate (rate uint))
  (and (> rate u0) (<= rate MAX-REWARD-RATE))
)

;; ============================================================
;; PUBLIC FUNCTIONS
;; ============================================================

;; --- REGISTER AVS ---
;; A protocol registers itself as an Actively Validated Service
(define-public (register-avs
  (name (string-ascii 64))
  (reward-rate uint)
  (min-stake uint)
  (slash-percentage uint))
  (begin
    ;; Registry must not be paused
    (asserts! (not (var-get registry-paused)) ERR-REGISTRY-PAUSED)

    ;; Reward rate must be valid
    (asserts! (is-valid-reward-rate reward-rate) ERR-INVALID-REWARD-RATE)

    ;; Slash percentage must be valid
    (asserts! (and (> slash-percentage u0) (<= slash-percentage u10000)) ERR-ZERO-AMOUNT)

    ;; Min stake must be greater than zero
    (asserts! (> min-stake u0) ERR-ZERO-AMOUNT)

    ;; Caller must not already own an AVS
    (asserts!
      (is-none (map-get? avs-owner-index { owner: tx-sender }))
      ERR-AVS-ALREADY-EXISTS
    )

    ;; Increment AVS counter
    (let ((new-id (+ (var-get avs-count) u1)))

      ;; Register the AVS
      (map-set avs-registry
        { avs-id: new-id }
        {
          name: name,
          owner: tx-sender,
          reward-rate: reward-rate,
          min-stake: min-stake,
          slash-percentage: slash-percentage,
          active: true,
          registered-block: block-height,
          total-delegated: u0
        }
      )

      ;; Record owner index
      (map-set avs-owner-index
        { owner: tx-sender }
        { avs-id: new-id }
      )

      ;; Update counter
      (var-set avs-count new-id)

      (ok new-id)
    )
  )
)

;; --- UPDATE AVS ---
;; AVS owner updates reward rate or min stake
(define-public (update-avs
  (avs-id uint)
  (new-reward-rate uint)
  (new-min-stake uint))
  (let ((avs (unwrap! (get-avs avs-id) ERR-AVS-NOT-FOUND)))
    ;; Only AVS owner can update
    (asserts! (is-eq tx-sender (get owner avs)) ERR-NOT-AUTHORIZED)

    ;; AVS must be active
    (asserts! (get active avs) ERR-AVS-INACTIVE)

    ;; Validate new reward rate
    (asserts! (is-valid-reward-rate new-reward-rate) ERR-INVALID-REWARD-RATE)

    ;; Validate new min stake
    (asserts! (> new-min-stake u0) ERR-ZERO-AMOUNT)

    ;; Apply updates
    (map-set avs-registry
      { avs-id: avs-id }
      (merge avs {
        reward-rate: new-reward-rate,
        min-stake: new-min-stake
      })
    )

    (ok true)
  )
)

;; --- DEACTIVATE AVS ---
;; AVS owner deactivates their service
(define-public (deactivate-avs (avs-id uint))
  (let ((avs (unwrap! (get-avs avs-id) ERR-AVS-NOT-FOUND)))
    ;; Only AVS owner can deactivate
    (asserts! (is-eq tx-sender (get owner avs)) ERR-NOT-AUTHORIZED)

    ;; AVS must currently be active
    (asserts! (get active avs) ERR-AVS-INACTIVE)

    ;; Set active to false
    (map-set avs-registry
      { avs-id: avs-id }
      (merge avs { active: false })
    )

    (ok true)
  )
)

;; --- REACTIVATE AVS ---
;; AVS owner reactivates a previously deactivated service
(define-public (reactivate-avs (avs-id uint))
  (let ((avs (unwrap! (get-avs avs-id) ERR-AVS-NOT-FOUND)))
    ;; Only AVS owner can reactivate
    (asserts! (is-eq tx-sender (get owner avs)) ERR-NOT-AUTHORIZED)

    ;; AVS must currently be inactive
    (asserts! (not (get active avs)) ERR-AVS-INACTIVE)

    ;; Set active to true
    (map-set avs-registry
      { avs-id: avs-id }
      (merge avs { active: true })
    )

    (ok true)
  )
)

;; --- UPDATE TOTAL DELEGATED ---
;; Called by Delegation Manager when stake is delegated or removed
;; Only contract owner (BRP system) can call this
(define-public (update-total-delegated (avs-id uint) (amount uint) (is-add bool))
  (let ((avs (unwrap! (get-avs avs-id) ERR-AVS-NOT-FOUND)))
    ;; Only contract owner can update delegation totals
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)

    ;; Update total delegated
    (map-set avs-registry
      { avs-id: avs-id }
      (merge avs {
        total-delegated: (if is-add
          (+ (get total-delegated avs) amount)
          (- (get total-delegated avs) amount))
      })
    )

    (ok true)
  )
)

;; ============================================================
;; ADMIN FUNCTIONS
;; ============================================================

;; Pause the registry (emergency use only)
(define-public (pause-registry)
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (var-set registry-paused true)
    (ok true)
  )
)

;; Unpause the registry
(define-public (unpause-registry)
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (var-set registry-paused false)
    (ok true)
  )
)