# ⚛️ NukePower Token (NPT)

> **Real SMR Revenue. On-Chain. Automatically Distributed.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-blue.svg)](https://soliditylang.org/)
[![Network](https://img.shields.io/badge/Network-Ethereum%20Sepolia-purple.svg)](https://sepolia.etherscan.io/)
[![Status](https://img.shields.io/badge/Status-Testnet%20Live-green.svg)]()
[![Verified](https://img.shields.io/badge/Etherscan-Verified%20✅-brightgreen.svg)](https://sepolia.etherscan.io/address/0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22#code)

---

## 🌐 What is NukePower Token?

NukePower Token (NPT) is a **Real-World Asset (RWA) protocol** that tokenizes the actual operating revenue of Small Modular Reactor (SMR) power plants on the Ethereum blockchain.

**In plain English:** SMR plants generate electricity revenue. That revenue flows through a Singapore SPC (Special Purpose Company), gets verified on-chain via Chainlink Oracle, and **30% is automatically distributed to NPT holders as USDC every month.**

```
SMR Plant → SPC (Singapore) → Chainlink Oracle → Distributor Contract → NPT Holders (USDC/month)
```

| Metric | Value |
|--------|-------|
| Token Name | NukePower Token |
| Symbol | NPT |
| Total Supply | 50,000,000 NPT (fixed, no minting) |
| Token Standard | ERC-20 (Ethereum) |
| Distribution Currency | USDC |
| Holder Revenue Share | 30% of verified SMR revenue |
| Network (Current) | Ethereum Sepolia Testnet |
| Network (Planned) | Ethereum Mainnet |

---

## 📋 Contract Addresses (Sepolia Testnet)

| Contract | Address | Status |
|----------|---------|--------|
| NukePowerToken (NPT) | [`0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22`](https://sepolia.etherscan.io/address/0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22#code) | ✅ Verified |
| Distributor.sol | TBD — Testnet deployment pending | 🔄 In Progress |

---

## 🏗️ Repository Structure

```
NukePowerToken/
├── contracts/
│   ├── NukePowerToken.sol          # Main ERC-20 token contract (verified)
│   └── Distributor.sol             # SMR revenue distribution contract (demo)
├── dapp/
│   ├── NPT_DApp.html               # User-facing web interface
├── docs/
│   ├── npt-whitepaper_V1_1_0.html  # Whitepaper v1.1 (May 2026)
│   ├── npt-add-to-metamask.html    # MetaMask token registration guide
│   └── NPT_Deployment_Guide.md     # Deployment & verification guide
└── README.md
```

---

## 💡 Token Distribution

| Category | Allocation | Amount | Vesting |
|----------|-----------|--------|---------|
| Community | 45% | 22,500,000 NPT | Staged release |
| RWA Partners | 25% | 12,500,000 NPT | 24-month linear |
| Public Sale | 20% | 10,000,000 NPT | TGE unlock |
| Team | 10% | 5,000,000 NPT | 6mo cliff + 36mo linear |

---

## 📊 Revenue Distribution Model

| Scenario | SMR Units | Annual Revenue | Distribution Pool (30%) | 1,000 NPT Annual | 1,000 NPT Monthly |
|----------|-----------|---------------|------------------------|------------------|-------------------|
| Phase 1 | 1 | $10M | $3M | $60 | ~$5 |
| Phase 2 | 5 | $50M | $15M | $300 | ~$25 |
| Phase 3 | 10 | $100M | $30M | $600 | ~$50 |
| Phase 4 | 50 | $500M | $150M | $3,000 | ~$250 |

---

## 🔑 Smart Contract Features

### NukePowerToken.sol
- ERC-20 standard implementation
- 12-month lockup with refund mechanism
- Presale allocation management (Seed / Private / Public tiers)
- SMR RWA investment proof metadata (on-chain)
- Emergency pause (Pausable)
- Reentrancy protection (ReentrancyGuard)

### Distributor.sol (Demo)
- Revenue deposit by SMR partner (USDC)
- Automatic 30/15/55 split (holders / protocol / reserve)
- Pull-based individual reward claiming
- Push-based batch distribution (admin)
- Round-based distribution history

---

## 🗺️ Roadmap

| Quarter | Milestone | Status |
|---------|-----------|--------|
| Q1 2026 | Testnet deployment + Core contracts | ✅ Complete |
| Q1 2026 | Whitepaper v1.1 + Technical documentation | ✅ Complete |
| Q1 2026 | Etherscan source verification | ✅ Complete |
| Q1 2026 | 4-wallet token distribution structure | ✅ Complete |
| Q2 2026 | GitHub publish + Distributor.sol deployment | 🔄 In Progress |
| Q2 2026 | First SMR partner LOI | 📋 Planned |
| Q2 2026 | Singapore SPC incorporation | 📋 Planned |
| Q3 2026 | Pilot revenue distribution + Oracle protocol validation | 📋 Planned |
| Q4 2026 | Security audit (CertiK / Hacken) | 📋 Planned |
| Q1 2027 | Mainnet launch + TGE | 📋 Planned |
| Q4 2027 | 10 SMR plants integrated | 📋 Planned |

---

## ⚙️ Deployment Guide

See [`docs/NPT_Deployment_Guide.md`](docs/NPT_Deployment_Guide.md) for full instructions.

**Quick Start:**
1. Open [Remix IDE](https://remix.ethereum.org)
2. Load `contracts/NukePowerToken.sol`
3. Compile: Solidity `0.8.20`, EVM `paris`, Optimizer `200 runs`
4. Deploy via MetaMask (Sepolia Testnet)
5. Verify on [Sepolia Etherscan](https://sepolia.etherscan.io)

---

## 🛡️ Security

- [x] ReentrancyGuard on all ETH/token transfer functions
- [x] Ownable access control
- [x] Pausable emergency stop
- [x] Zero-address validation
- [x] Etherscan source code verified
- [ ] Professional audit pending (pre-mainnet)

---

## ⚖️ Legal

NPT tokens are utility tokens within the NukePower Protocol ecosystem. This repository does not constitute investment advice, financial counsel, or a securities offering.

- Legal entity: Singapore SPC (in formation)
- Revenue distribution: Subject to SMR partner agreements
- Governing law: Singapore (planned)

---

## 📬 Contact

For partnership inquiries (SMR operators, institutional investors):
- Email: [contact@nukepowerprotocol.io]
- LinkedIn: [Link]

---

*© 2026 NukePower Protocol — All Rights Reserved*
*Whitepaper v1.1 · May 2026*
