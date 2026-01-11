// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IMarketplace {
    enum ListingType {
        FixedPrice,
        Auction
    }

    struct Listing {
        address seller;
        address nftContract;
        uint256 tokenId;
        uint256 price;
        address payToken;
        bool isActive;
        ListingType listingType;
    }

    struct Auction {
        uint256 highestBid;
        address highestBidder;
        uint256 endTime;
        bool settled;
    }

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

    function listToken(address _nftContract, uint256 _tokenId, uint256 _price, address _payToken) external;
    function buyToken(address _nftContract, uint256 _tokenId) external payable;
    function cancelListing(address _nftContract, uint256 _tokenId) external;
    function updateListing(address _nftContract, uint256 _tokenId, uint256 _newPrice) external;
    function createAuction(address _nftContract, uint256 _tokenId, uint256 _startPrice, address _payToken, uint256 _duration) external;
    function bid(address _nftContract, uint256 _tokenId, uint256 _bidAmount) external payable;
    function endAuction(address _nftContract, uint256 _tokenId) external;
    function setPlatformFee(uint256 _feeBps) external;
    function setFeeRecipient(address _recipient) external;
    function pause() external;
    function unpause() external;
}
