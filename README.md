# Bitcoin Restaking Protocol (BRP)

> "Turn one Bitcoin stake into security for multiple protocols."

BRP is a Bitcoin restaking protocol built natively on Stacks. Users deposit sBTC once into a restaking vault and delegate that stake to secure multiple Actively Validated Services (AVS) across the ecosystem — earning multiple reward streams from a single deposit.

Built for the Stacks Ecosystem Getting Started Grant Program.

---

## Table of Contents

- [Overview](#overview)
- [Problem](#problem)
- [Solution](#solution)
- [Architecture](#architecture)
- [Smart Contracts](#smart-contracts)
- [Milestones](#milestones)
- [Getting Started](#getting-started)
- [Testing](#testing)
- [Changelog](#changelog)
- [License](#license)

---

## Overview

Bitcoin is the most valuable asset in crypto, yet the vast majority of it remains economically idle. Even when BTC enters DeFi through sBTC, it typically secures only one protocol at a time. BRP changes that.

By creating a shared economic security layer on Stacks, BRP allows:

- **Stakers** to earn multiple yield streams from one sBTC deposit
- **Protocols** to borrow economic security instead of bootstrapping it independently
- **The ecosystem** to grow stronger with every new AVS that joins the marketplace

---

## Problem

- Bitcoin capital is underutilized — even in DeFi
- Infrastructure like oracles, bridges, and middleware lack economic security
- Every protocol on Stacks must independently bootstrap its own security
- No shared security layer exists on Stacks today

---

## Solution

A restaking vault where users:

1. Deposit sBTC once
2. Delegate that stake to secure multiple AVS services
3. Earn staking yield + security rewards + protocol incentives simultaneously

A slashing mechanism ensures restakers are economically incentivized to back only reliable services, creating a self-regulating security marketplace.

---

## Architecture

BRP is composed of 5 smart contracts, each handling a distinct layer of the protocol:

```
┌─────────────────────────────────────────────────────┐
│                    BRP Architecture                  │
├─────────────────────────────────────────────────────┤
│  Stage 1 │ Restaking Vault        │ sBTC in/out          │
│  Stage 2 │ AVS Registry           │ Service marketplace  │
│  Stage 3 │ Delegation Manager     │ Stake → AVS routing  │
│  Stage 4 │ Reward Distributor     │ Multi-yield logic    │
│  Stage 5 │ Slashing Contract      │ Penalty enforcement  │
└─────────────────────────────────────────────────────┘
```

---

## Smart Contracts

### Stage 1 — Restaking Vault ✅
**File:** `contracts/restaking-vault.clar`
**Status:** Complete
**Last updated:** Stage 1

The foundation of BRP. Handles all sBTC deposits, withdrawals, and stake tracking.

#### Key Features
- sBTC deposit and withdrawal using inline SIP-010 trait (portable across testnet/mainnet)
- Per-staker balance tracking via `staker-balance` map
- Deposit block tracking for future reward calculation
- Total vault TVL tracking via `total-staked` data var
- Emergency pause/unpause by contract owner

#### Functions

| Function | Type | Description |
|---|---|---|
| `deposit` | public | Deposit sBTC into the vault |
| `withdraw` | public | Withdraw sBTC from the vault |
| `get-balance` | read-only | Get a staker's current balance |
| `get-total-staked` | read-only | Get total sBTC in the vault |
| `get-deposit-block` | read-only | Get block height of staker's deposit |
| `is-paused` | read-only | Check if vault is paused |
| `pause-vault` | public (owner) | Emergency pause |
| `unpause-vault` | public (owner) | Resume vault operations |

#### Error Codes

| Code | Constant | Meaning |
|---|---|---|
| u100 | ERR-NOT-AUTHORIZED | Caller is not contract owner |
| u101 | ERR-ZERO-AMOUNT | Deposit/withdraw amount is zero |
| u102 | ERR-INSUFFICIENT-BALANCE | Staker balance too low to withdraw |
| u103 | ERR-VAULT-PAUSED | Vault is currently paused |
| u104 | ERR-TRANSFER-FAILED | sBTC transfer failed |

#### Design Decisions
- SIP-010 trait is defined **inline** rather than imported from an external address. This makes the contract fully portable across testnet and mainnet without dependency risk.
- Deposit block is recorded per staker to support reward calculation in Stage 4.

---

### Stage 2 — AVS Registry ✅
**File:** `contracts/avs-registry.clar`
**Status:** Complete
**Last updated:** Stage 2

The service marketplace of BRP. Protocols register as Actively Validated Services (AVS) and define their reward rates, minimum stake requirements, and slashing rules.

#### Key Features
- Protocol registration with reward rate, min stake, and slash percentage
- Basis points system for precise reward rate representation (500 = 5%)
- MAX-REWARD-RATE cap (5000 basis points = 50%) prevents unrealistic promises
- Owner index prevents one principal registering multiple AVS services
- AVS update, deactivation, and reactivation by service owner
- Total delegated TVL tracking per AVS updated by Delegation Manager
- Emergency pause/unpause by contract owner

#### Functions

| Function | Type | Description |
|---|---|---|
| `register-avs` | public | Register a protocol as an AVS service |
| `update-avs` | public | Update reward rate or min stake |
| `deactivate-avs` | public (owner) | Deactivate an AVS service |
| `reactivate-avs` | public (owner) | Reactivate a previously deactivated AVS |
| `update-total-delegated` | public (system) | Update TVL delegated to an AVS |
| `get-avs` | read-only | Get full AVS details by ID |
| `get-avs-by-owner` | read-only | Get AVS ID owned by a principal |
| `get-avs-count` | read-only | Get total number of registered AVS services |
| `get-total-delegated` | read-only | Get total sBTC delegated to a specific AVS |
| `is-avs-active` | read-only | Check if an AVS is currently active |
| `is-paused` | read-only | Check if registry is paused |
| `pause-registry` | public (owner) | Emergency pause |
| `unpause-registry` | public (owner) | Resume registry operations |

#### Error Codes

| Code | Constant | Meaning |
|---|---|---|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized |
| u101 | ERR-ZERO-AMOUNT | Amount or rate is zero or invalid |
| u102 | ERR-AVS-NOT-FOUND | AVS ID does not exist |
| u103 | ERR-AVS-ALREADY-EXISTS | Caller already owns a registered AVS |
| u104 | ERR-AVS-INACTIVE | AVS is not currently active |
| u105 | ERR-INVALID-REWARD-RATE | Reward rate exceeds maximum allowed |
| u106 | ERR-REGISTRY-PAUSED | Registry is currently paused |

#### Design Decisions
- Reward rates use **basis points** rather than percentages for precision. 500 = 5%, 1000 = 10%, 5000 = 50% (maximum allowed).
- **MAX-REWARD-RATE** is enforced at registration and update to prevent protocols from advertising unsustainable yields that could mislead stakers.
- **Owner index** ensures one principal can only own one AVS at a time, preventing registry spam and Sybil-style manipulation.
- **update-total-delegated** is a system-only function callable exclusively by the contract owner (BRP system). The Delegation Manager calls this whenever stake is delegated or removed, keeping per-AVS TVL accurate.
- Slash percentage is defined at registration so stakers can assess risk before delegating — full transparency before capital commitment.

---

### Stage 3 — Delegation Manager
**File:** `contracts/delegation-manager.clar`
**Status:** Coming in Stage 3

---

### Stage 4 — Reward Distributor
**File:** `contracts/reward-distributor.clar`
**Status:** Coming in Stage 4

---

### Stage 5 — Slashing Contract
**File:** `contracts/slashing-contract.clar`
**Status:** Coming in Stage 5

---

## Milestones

| Milestone | Deliverable | Timeline | Status |
|---|---|---|---|
| 1 | Protocol architecture + Restaking Vault contract | Weeks 1–3 | ✅ Complete |
| 2 | AVS Registry & Security Marketplace | Weeks 4–5 | ✅ Complete |
| 3 | Delegation Manager | Weeks 6–7 | 🔜 Upcoming |
| 4 | Reward Distributor | Weeks 8–9 | 🔜 Upcoming |
| 5 | Slashing Contract + Testnet Deployment | Weeks 10–12 | 🔜 Upcoming |

---

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) — Stacks smart contract development tool
- Node.js v18+
- Git

### Installation

```bash
git clone https://github.com/YOUR_USERNAME/bitcoin-restaking-protocol
cd bitcoin-restaking-protocol
clarinet integrate
```

### Project Structure

```
bitcoin-restaking-protocol/
├── contracts/
│   ├── restaking-vault.clar        # Stage 1 ✅
│   ├── avs-registry.clar           # Stage 2 ✅
│   ├── delegation-manager.clar     # Stage 3 🔜
│   ├── reward-distributor.clar     # Stage 4 🔜
│   └── slashing-contract.clar      # Stage 5 🔜
├── tests/
│   ├── restaking-vault_test.ts     # Stage 1 tests
│   └── avs-registry_test.ts        # Stage 2 tests
├── settings/
│   └── Devnet.toml
├── Clarinet.toml
└── README.md
```

---

## Testing

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test tests/restaking-vault_test.ts
clarinet test tests/avs-registry_test.ts
```

---

## Changelog

### Stage 2 — AVS Registry
- Implemented AVS registration with reward rate, min stake, and slash percentage
- Added basis points system for precise reward rate representation
- Enforced MAX-REWARD-RATE cap at 5000 basis points (50%)
- Added owner index to prevent duplicate AVS registration per principal
- Implemented update-avs for rate and min stake adjustments post-registration
- Implemented deactivate-avs and reactivate-avs for service lifecycle management
- Added update-total-delegated as system-only function for TVL tracking
- Added emergency pause/unpause matching vault pattern
- Defined full error code system (u100–u106)

### Stage 1 — Restaking Vault
- Initialized project repository
- Defined SIP-010 trait inline for portability (no external address dependency)
- Implemented deposit function with balance and block tracking
- Implemented withdraw function with balance validation
- Added total TVL tracking
- Added emergency pause/unpause for contract owner
- Defined full error code system (u100–u104)

---

## Built On

- [Stacks](https://stacks.co) — Bitcoin Layer 2
- [sBTC](https://stacks.co/sbtc) — Programmable Bitcoin
- [Clarity](https://clarity-lang.org) — Smart contract language

---

## License

MIT License — open for the Stacks ecosystem to build on.

---

*This project is being developed as part of the Stacks Ecosystem Getting Started Grant Program.*