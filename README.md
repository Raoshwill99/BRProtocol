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
│  Stage 1 │ Restaking Vault        │ sBTC in/out     │
│  Stage 2 │ AVS Registry           │ Service marketplace │
│  Stage 3 │ Delegation Manager     │ Stake → AVS routing │
│  Stage 4 │ Reward Distributor     │ Multi-yield logic   │
│  Stage 5 │ Slashing Contract      │ Penalty enforcement │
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

### Stage 2 — AVS Registry
**Status:** Coming in Stage 2

---

### Stage 3 — Delegation Manager
**Status:** Coming in Stage 3

---

### Stage 4 — Reward Distributor
**Status:** Coming in Stage 4

---

### Stage 5 — Slashing Contract
**Status:** Coming in Stage 5

---

## Milestones

| Milestone | Deliverable | Timeline | Status |
|---|---|---|---|
| 1 | Protocol architecture + Restaking Vault contract | Weeks 1–3 | ✅ In Progress |
| 2 | AVS Registry & Security Marketplace | Weeks 4–5 | 🔜 Upcoming |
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
│   ├── avs-registry.clar           # Stage 2 🔜
│   ├── delegation-manager.clar     # Stage 3 🔜
│   ├── reward-distributor.clar     # Stage 4 🔜
│   └── slashing-contract.clar      # Stage 5 🔜
├── tests/
│   └── restaking-vault_test.ts     # Stage 1 tests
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
```

---

## Changelog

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
