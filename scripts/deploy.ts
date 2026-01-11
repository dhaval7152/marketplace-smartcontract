import { ethers, upgrades } from "hardhat";

async function main() {
    const [deployer] = await ethers.getSigners();
    console.log("Deploying contracts with the account:", deployer.address);

    const Marketplace = await ethers.getContractFactory("Marketplace");

    // Initialize with feeRecipient (deployer for now) and platformFeeBps (250 = 2.5%)
    const feeRecipient = deployer.address;
    const platformFeeBps = 250;

    console.log("Deploying Marketplace Proxy...");
    const marketplace = await upgrades.deployProxy(Marketplace, [feeRecipient, platformFeeBps], {
        kind: "uups",
        initializer: "initialize"
    });

    await marketplace.waitForDeployment();

    const marketplaceAddress = await marketplace.getAddress();
    console.log("Marketplace deployed to:", marketplaceAddress);

    // Verification info
    console.log("\nTo verify on Etherscan:");
    console.log(`npx hardhat verify --network sepolia ${marketplaceAddress}`);
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
