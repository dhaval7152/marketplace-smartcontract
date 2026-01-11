import { expect } from "chai";
import { ethers, upgrades } from "hardhat";
import { Marketplace, MockNFT, MockToken } from "../typechain-types";
import { HardhatEthersSigner } from "@nomicfoundation/hardhat-ethers/signers";

describe("Marketplace", function () {
    let marketplace: Marketplace;
    let mockNFT: MockNFT;
    let mockToken: MockToken;
    let owner: HardhatEthersSigner;
    let seller: HardhatEthersSigner;
    let buyer: HardhatEthersSigner;
    let feeRecipient: HardhatEthersSigner;
    let royaltyRecipient: HardhatEthersSigner;

    const PLATFORM_FEE_BPS = 250; // 2.5%

    beforeEach(async function () {
        [owner, seller, buyer, feeRecipient, royaltyRecipient] = await ethers.getSigners();

        // Deploy Mock NFT
        const MockNFTFactory = await ethers.getContractFactory("MockNFT");
        mockNFT = await MockNFTFactory.deploy();

        // Deploy Mock Token
        const MockTokenFactory = await ethers.getContractFactory("MockToken");
        mockToken = await MockTokenFactory.deploy();

        // Deploy Marketplace
        const MarketplaceFactory = await ethers.getContractFactory("Marketplace");
        marketplace = (await upgrades.deployProxy(MarketplaceFactory, [feeRecipient.address, PLATFORM_FEE_BPS], {
            kind: "uups",
            initializer: "initialize",
        })) as unknown as Marketplace;
        await marketplace.waitForDeployment();

        // Mint NFT to seller
        await mockNFT.mint(seller.address);

        // Mint Tokens to buyer
        await mockToken.mint(buyer.address, ethers.parseEther("1000"));
    });

    describe("Listings (Fixed Price)", function () {
        it("Should list an NFT successfully", async function () {
            await mockNFT.connect(seller).approve(await marketplace.getAddress(), 0);
            await expect(marketplace.connect(seller).listToken(await mockNFT.getAddress(), 0, ethers.parseEther("1"), ethers.ZeroAddress))
                .to.emit(marketplace, "ItemListed")
                .withArgs(seller.address, await mockNFT.getAddress(), 0, ethers.parseEther("1"), 0); // 0 = FixedPrice
        });

        it("Should fail if price is 0", async function () {
            await mockNFT.connect(seller).approve(await marketplace.getAddress(), 0);
            await expect(marketplace.connect(seller).listToken(await mockNFT.getAddress(), 0, 0, ethers.ZeroAddress))
                .to.be.revertedWithCustomError(marketplace, "InvalidPrice");
        });
    });

    describe("Buying (Fixed Price)", function () {
        beforeEach(async function () {
            await mockNFT.connect(seller).approve(await marketplace.getAddress(), 0);
            await marketplace.connect(seller).listToken(await mockNFT.getAddress(), 0, ethers.parseEther("1"), ethers.ZeroAddress);
        });

        it("Should buy an NFT with Native ETH", async function () {
            const price = ethers.parseEther("1");
            const platformFee = (price * BigInt(PLATFORM_FEE_BPS)) / 10000n;
            const sellerRevenue = price - platformFee;

            const initialSellerBalance = await ethers.provider.getBalance(seller.address);
            const initialFeeBalance = await ethers.provider.getBalance(feeRecipient.address);

            await expect(marketplace.connect(buyer).buyToken(await mockNFT.getAddress(), 0, { value: price }))
                .to.emit(marketplace, "ItemSold")
                .withArgs(buyer.address, await mockNFT.getAddress(), 0, price, ethers.ZeroAddress);

            expect(await mockNFT.ownerOf(0)).to.equal(buyer.address);

            // Check balances
            expect(await ethers.provider.getBalance(feeRecipient.address)).to.equal(initialFeeBalance + platformFee);
            expect(await ethers.provider.getBalance(seller.address)).to.equal(initialSellerBalance + sellerRevenue);
        });
    });

    describe("Auctions", function () {
        it("Should create an auction", async function () {
            await mockNFT.connect(seller).approve(await marketplace.getAddress(), 0);
            const duration = 3600; // 1 hour
            await expect(marketplace.connect(seller).createAuction(
                await mockNFT.getAddress(),
                0,
                ethers.parseEther("1"),
                ethers.ZeroAddress,
                duration
            ))
                .to.emit(marketplace, "ItemListed")
                .withArgs(seller.address, await mockNFT.getAddress(), 0, ethers.parseEther("1"), 1); // 1 = Auction
        });

        it("Should place a bid", async function () {
            await mockNFT.connect(seller).approve(await marketplace.getAddress(), 0);
            await marketplace.connect(seller).createAuction(await mockNFT.getAddress(), 0, ethers.parseEther("1"), ethers.ZeroAddress, 3600);

            await expect(marketplace.connect(buyer).bid(await mockNFT.getAddress(), 0, 0, { value: ethers.parseEther("1.1") }))
                .to.emit(marketplace, "BidPlaced")
                .withArgs(buyer.address, await mockNFT.getAddress(), 0, ethers.parseEther("1.1"));
        });
    });
});
