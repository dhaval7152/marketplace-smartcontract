# 💎 NFT Marketplace Smart Contract

![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)
![Solidity](https://img.shields.io/badge/Solidity-%5E0.8.20-363636.svg)
![Hardhat](https://img.shields.io/badge/Built%20With-Hardhat-yellow.svg)
![OpenZeppelin](https://img.shields.io/badge/Security-OpenZeppelin-blue)

> A production-grade, gas-optimized decentralized marketplace for NFT trading, featuring English Auctions, Fixed-Price sales, and EIP-2981 Royalty standard support.

> **Note**: This repository is a substantial update and modernization of a previous project. It has been re-architected to meet current industry standards (Solidity 0.8.20+, UUPS patterns, and gas optimization).

---

## 📋 Table of Contents

- [Overview](#-overview)
- [Architecture](#-architecture)
- [Features](#-features)
- [Prerequisites](#-prerequisites)
- [Installation](#-installation)
- [Testing](#-testing)
- [Deployment](#-deployment)
- [Security](#-security)
- [License](#-license)

---

## 🔎 Overview

This repository contains the smart contract infrastructure for a high-performance NFT Marketplace. Built with modern Solidity standards, it utilizes the **UUPS (Universal Upgradeable Proxy Standard)** pattern to ensure the protocol can evolve without costly data migrations.

The marketplace supports both **ERC721** and **ERC1155** (via adapters if verified) asset standards and allows for trading in native ETH or ERC20 tokens.

## 🏗 Architecture

The system is designed with modularity and security in mind.

```mermaid
graph TD
    User((User))
    Admin((Admin))
    
    subgraph "Core Protocol"
        Proxy[UUPS Proxy]
        Impl[Marketplace Logic]
        Storage[Contract Storage]
    end
    
    subgraph "External Standards"
        ERC721[NFT Contract]
        ERC20[Payment Token]
        Royalty[EIP-2981]
    end
    
    User --"Buy / Bid"--> Proxy
    User --"List / Auction"--> Proxy
    Admin --"Upgrade / Pause"--> Proxy
    
    Proxy --"DelegateCall"--> Impl
    Impl --"Read/Write"--> Storage
    Impl -.-> ERC721
    Impl -.-> ERC20
    Impl -.-> Royalty
```

## ✨ Features

- **🛍️ Flexible Listings**: Sellers can list items for a fixed price or start an auction.
- **🔨 English Auctions**: Fully on-chain bidding system with bid tracking and automatic extensions (optional config).
- **👑 Royalties**: Native support for **EIP-2981**, ensuring creators get paid on secondary sales.
- **🛡️ Security First**:
  - **Reentrancy Protection**: `ReentrancyGuard` on all state-changing functions.
  - **Pausable**: Emergency stop mechanism for admin safety.
  - **Access Control**: Granular permissioning for fee settings and upgrades.
- **⚡ Gas Optimization**:
  - Packed structs to minimize storage slots.
  - Custom errors for reduced deployment and runtime costs.

## 🛠 Prerequisites

- [Node.js](https://nodejs.org/) v18+
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

## 🚀 Installation

Clone the repository and install dependencies:

```bash
git clone https://github.com/your-org/marketplace-smartcontract.git
cd marketplace-smartcontract
npm install
```

## 🧪 Testing

We use **Hardhat** and **Chai** for a comprehensive test suite.

```bash
# Run all unit tests
npx hardhat test

# Run with gas reporting
REPORT_GAS=true npx hardhat test
```

## 📜 Deployment

Configure your network settings in `.env` (see `.env.example`).

**Deploy to Sepolia Testnet:**

```bash
npx hardhat run scripts/deploy.ts --network sepolia
```

**Verify on Etherscan:**

```bash
npx hardhat run scripts/verify.ts --network sepolia
```

## 🔐 Security

This project adheres to strict security practices.
- **Audit Status**: Internal Review Completed. External Audit Pending.
- **Upgrades**: Only the `owner` can authorize contract upgrades.
- **Bounty**: Please view `SECURITY.md` for bug bounty information.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
