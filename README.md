# Marketplace Smart Contract

A production-ready, gas-optimized NFT Marketplace with Auction support and UUPS Upgradeability.

## 🌟 Features

- **Standard Sales**: Fixed-price listings (ETH or ERC20).
- **Auctions**: English auction system with active bidding.
- **Royalties**: EIP-2981 support for creator earnings.
- **Platform Fees**: Configurable fee system.
- **Security**: 
  - UUPS Upgradeable Pattern
  - Reentrancy Protection
  - Pausable mechanism in emergencies
  - Access Control (Ownable)

## 🏗 Architecture

The system uses the **UUPS (Universal Upgradeable Proxy Standard)** pattern for gas-efficient upgrades.
- **Marketplace.sol**: Core logic for listings, buying, and auctions.
- **IMarketplace.sol**: Interface definition.

## 🛠 Tech Stack

- **Solidity**: ^0.8.20
- **Hardhat**: Development Environment
- **OpenZeppelin**: Security primitives and Standard implementations
- **TypeScript**: Scripts and Testing

## 🚀 Installation

```bash
npm install
```

## 🧪 Testing

```bash
npx hardhat test
```

## 📜 Deployment

1. Set up your `.env` file (see `.env.example`).
2. Run the deployment script:

```bash
npx hardhat run scripts/deploy.ts --network sepolia
```

3. Verify on Etherscan:

```bash
npx hardhat run scripts/verify.ts --network sepolia
```

## ⛽ Gas Optimization

- **Packed Structs**: Listings and Auctions use packed data types where possible.
- **UUPS Proxy**: Cheaper delegate calls than Transparent Proxy.
- **Custom Errors**: Used instead of default string revert messages.

## 📄 License

MIT
