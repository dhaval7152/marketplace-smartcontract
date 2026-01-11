// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts/interfaces/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/common/ERC2981.sol";

// Custom Errors
error InvalidPrice();
error InvalidFee();
error NotOwner();
error NotApproved();
error AlreadyListed();
error NotListed();
error AuctionNotActive();
error AuctionEnded();
error BidTooLow();
error InvalidDuration();

/**
 * @title Marketplace
 * @notice NFT Marketplace with Fixed Price and Auction support.
 * @dev Implements UUPS Upgradeable pattern.
 */
contract Marketplace is
    Initializable,
    OwnableUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable,
    UUPSUpgradeable
{
    // --- Structs ---

    enum ListingType {
        FixedPrice,
        Auction
    }

    struct Listing {
        address seller;
        address nftContract;
        uint256 tokenId;
        uint256 price; // Starting price for auction
        address payToken; // address(0) for native ETH
        bool isActive;
        ListingType listingType;
    }

    struct Auction {
        uint256 highestBid;
        address highestBidder;
        uint256 endTime;
        bool settled;
    }

    // --- State Variables ---

    uint256 public platformFeeBps; // Basis points (e.g., 250 = 2.5%)
    address public feeRecipient;

    // nftContract -> tokenId -> Listing
    mapping(address => mapping(uint256 => Listing)) public listings;
    
    // nftContract -> tokenId -> Auction
    mapping(address => mapping(uint256 => Auction)) public auctions;

    // --- Events ---

    event ItemListed(
        address indexed seller,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 price,
        ListingType listingType
    );

    event ItemSold(
        address indexed buyer,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 price,
        address payToken
    );

    event ListingCancelled(
        address indexed seller,
        address indexed nftContract,
        uint256 indexed tokenId
    );
    
    event BidPlaced(
        address indexed bidder,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 amount
    );

    event AuctionSettled(
        address indexed winner,
        address indexed nftContract,
        uint256 indexed tokenId,
        uint256 amount
    );

    // --- Initializer ---

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(address _feeRecipient, uint256 _platformFeeBps) public initializer {
        __Ownable_init();
        __Pausable_init();
        __ReentrancyGuard_init();
        __UUPSUpgradeable_init();

        feeRecipient = _feeRecipient;
        platformFeeBps = _platformFeeBps;
    }

    // --- Admin Functions ---

    function setPlatformFee(uint256 _feeBps) external onlyOwner {
        if (_feeBps > 1000) revert InvalidFee(); // Max 10%
        platformFeeBps = _feeBps;
    }

    function setFeeRecipient(address _recipient) external onlyOwner {
        require(_recipient != address(0), "Invalid address");
        feeRecipient = _recipient;
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}

    // --- Core Marketplace Functions ---

    /**
     * @notice List an NFT for fixed price sale
     * @param _nftContract Address of the NFT contract
     * @param _tokenId Token ID to list
     * @param _price Price in payToken (or wei if native)
     * @param _payToken Address of ERC20 payment token, or address(0) for native ETH
     */
    function listToken(
        address _nftContract,
        uint256 _tokenId,
        uint256 _price,
        address _payToken
    ) external whenNotPaused nonReentrant {
        if (_price == 0) revert InvalidPrice();
        IERC721 nft = IERC721(_nftContract);
        if (nft.ownerOf(_tokenId) != msg.sender) revert NotOwner();
        if (!nft.isApprovedForAll(msg.sender, address(this)) && nft.getApproved(_tokenId) != address(this)) {
            revert NotApproved();
        }
        
        listings[_nftContract][_tokenId] = Listing({
            seller: msg.sender,
            nftContract: _nftContract,
            tokenId: _tokenId,
            price: _price,
            payToken: _payToken,
            isActive: true,
            listingType: ListingType.FixedPrice
        });

        emit ItemListed(msg.sender, _nftContract, _tokenId, _price, ListingType.FixedPrice);
    }

    /**
     * @notice Buy a fixed price listed NFT
     * @param _nftContract Address of the NFT contract
     * @param _tokenId Token ID to buy
     */
    function buyToken(address _nftContract, uint256 _tokenId) external payable whenNotPaused nonReentrant {
        Listing storage listing = listings[_nftContract][_tokenId];
        if (!listing.isActive || listing.listingType != ListingType.FixedPrice) revert NotListed();

        uint256 price = listing.price;
        address seller = listing.seller;
        address payToken = listing.payToken;

        // Mark sold before transfer to prevent reentrancy (though Guard handles it)
        delete listings[_nftContract][_tokenId];

        _processPayment(payToken, msg.sender, seller, price, _nftContract, _tokenId);
        
        // Transfer NFT
        IERC721(_nftContract).safeTransferFrom(seller, msg.sender, _tokenId);

        emit ItemSold(msg.sender, _nftContract, _tokenId, price, payToken);
    }

    function cancelListing(address _nftContract, uint256 _tokenId) external nonReentrant {
        Listing storage listing = listings[_nftContract][_tokenId];
        if (listing.seller != msg.sender) revert NotOwner();
        delete listings[_nftContract][_tokenId];
        emit ListingCancelled(msg.sender, _nftContract, _tokenId);
    }

    function updateListing(
        address _nftContract,
        uint256 _tokenId,
        uint256 _newPrice
    ) external nonReentrant {
        if (_newPrice == 0) revert InvalidPrice();
        Listing storage listing = listings[_nftContract][_tokenId];
        if (listing.seller != msg.sender) revert NotOwner();
        if (!listing.isActive || listing.listingType != ListingType.FixedPrice) revert NotListed();
        
        listing.price = _newPrice;
        emit ItemListed(msg.sender, _nftContract, _tokenId, _newPrice, ListingType.FixedPrice);
    }

    // --- Auction Functions ---

    function createAuction(
        address _nftContract,
        uint256 _tokenId,
        uint256 _startPrice,
        address _payToken,
        uint256 _duration
    ) external whenNotPaused nonReentrant {
        if (_startPrice == 0) revert InvalidPrice();
        if (_duration < 15 minutes || _duration > 7 days) revert InvalidDuration();
        
        IERC721 nft = IERC721(_nftContract);
        if (nft.ownerOf(_tokenId) != msg.sender) revert NotOwner();
        // Check approval...
        
        listings[_nftContract][_tokenId] = Listing({
            seller: msg.sender,
            nftContract: _nftContract,
            tokenId: _tokenId,
            price: _startPrice,
            payToken: _payToken,
            isActive: true,
            listingType: ListingType.Auction
        });

        auctions[_nftContract][_tokenId] = Auction({
            highestBid: 0,
            highestBidder: address(0),
            endTime: block.timestamp + _duration,
            settled: false
        });

        emit ItemListed(msg.sender, _nftContract, _tokenId, _startPrice, ListingType.Auction);
    }

    function bid(address _nftContract, uint256 _tokenId, uint256 _bidAmount) external payable whenNotPaused nonReentrant {
        Listing storage listing = listings[_nftContract][_tokenId];
        Auction storage auction = auctions[_nftContract][_tokenId];
        
        if (!listing.isActive || listing.listingType != ListingType.Auction) revert NotListed();
        if (block.timestamp >= auction.endTime) revert AuctionEnded();

        uint256 currentHighestBid = auction.highestBid == 0 ? listing.price : auction.highestBid;
        
        // Validation
        if (listing.payToken == address(0)) {
            if (msg.value <= currentHighestBid) revert BidTooLow();
        } else {
            if (_bidAmount <= currentHighestBid) revert BidTooLow();
            // Check allowance/balance logic would be here, but we transferFrom immediately for valid bids
        }

        // Refund previous bidder
        if (auction.highestBidder != address(0)) {
             if (listing.payToken == address(0)) {
                 (bool sent, ) = payable(auction.highestBidder).call{value: auction.highestBid}("");
                 require(sent, "Refund failed");
             } else {
                 IERC20(listing.payToken).transfer(auction.highestBidder, auction.highestBid);
             }
        }

        // Lock new bid
        if (listing.payToken == address(0)) {
            auction.highestBid = msg.value;
        } else {
            IERC20(listing.payToken).transferFrom(msg.sender, address(this), _bidAmount);
            auction.highestBid = _bidAmount;
        }
        
        auction.highestBidder = msg.sender;
        emit BidPlaced(msg.sender, _nftContract, _tokenId, auction.highestBid);
    }

    function endAuction(address _nftContract, uint256 _tokenId) external nonReentrant {
        Listing storage listing = listings[_nftContract][_tokenId];
        Auction storage auction = auctions[_nftContract][_tokenId];
        
        if (!listing.isActive || listing.listingType != ListingType.Auction) revert NotListed();
        if (block.timestamp < auction.endTime) revert AuctionNotActive();
        if (auction.settled) revert AuctionEnded();

        auction.settled = true;
        listing.isActive = false;

        if (auction.highestBidder != address(0)) {
             // Settle payment
             _processPaymentInternal(
                 listing.payToken, 
                 auction.highestBid, 
                 listing.seller, 
                 _nftContract, 
                 _tokenId
            );
            
            // Transfer NFT
            IERC721(_nftContract).safeTransferFrom(listing.seller, auction.highestBidder, _tokenId);
            
            emit AuctionSettled(auction.highestBidder, _nftContract, _tokenId, auction.highestBid);
        } else {
            // No bids, just cancel/reset?
            // User can relist.
        }
    }

    // --- Internal Helpers ---

    function _processPayment(
        address payToken,
        address buyer,
        address seller,
        uint256 price,
        address nftContract,
        uint256 tokenId
    ) internal {
        // Collect funds from buyer first if ERC20
        if (payToken != address(0)) {
            IERC20(payToken).transferFrom(buyer, address(this), price);
        } else {
            require(msg.value >= price, "Insufficient funds");
        }
        
        _processPaymentInternal(payToken, price, seller, nftContract, tokenId);
    }

    function _processPaymentInternal(
        address payToken,
        uint256 amount,
        address seller,
        address nftContract,
        uint256 tokenId
    ) internal {
         uint256 fee = (amount * platformFeeBps) / 10000;
         uint256 royaltyAmount = 0;
         address royaltyRecipient = address(0);

         // EIP-2981 Royalty Check
         try IERC2981(nftContract).royaltyInfo(tokenId, amount) returns (address receiver, uint256 royalty) {
             royaltyRecipient = receiver;
             royaltyAmount = royalty;
         } catch {}

         uint256 sellerAmount = amount - fee - royaltyAmount;

         if (payToken == address(0)) {
             // Native ETH
             if (fee > 0) {
                 (bool sentFee, ) = payable(feeRecipient).call{value: fee}("");
                 require(sentFee, "Fee transfer failed");
             }
             if (royaltyAmount > 0 && royaltyRecipient != address(0)) {
                 (bool sentRoyalty, ) = payable(royaltyRecipient).call{value: royaltyAmount}("");
                 require(sentRoyalty, "Royalty transfer failed");
             }
             (bool sentSeller, ) = payable(seller).call{value: sellerAmount}("");
             require(sentSeller, "Seller transfer failed");
         } else {
             // ERC20
             if (fee > 0) {
                 IERC20(payToken).transfer(feeRecipient, fee);
             }
             if (royaltyAmount > 0 && royaltyRecipient != address(0)) {
                 IERC20(payToken).transfer(royaltyRecipient, royaltyAmount);
             }
             IERC20(payToken).transfer(seller, sellerAmount);
         }
    }
}
