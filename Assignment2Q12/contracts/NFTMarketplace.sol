// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title NFTMarketplace
 * @dev Decentralized marketplace for trading InfluencerNFTs
 *      Supports fixed-price listings, auctions, and royalty payments
 */
contract NFTMarketplace is ReentrancyGuard, Ownable {
    
    // Platform fee percentage (e.g., 250 = 2.5%)
    uint256 public platformFeePercent = 250; // 2.5%
    uint256 public constant FEE_DENOMINATOR = 10000;
    
    // Royalty percentage for creators (e.g., 500 = 5%)
    uint256 public creatorRoyaltyPercent = 500; // 5%
    
    struct Listing {
        address seller;
        address nftContract;
        uint256 tokenId;
        uint256 price;
        bool isActive;
        bool isAuction;
        uint256 auctionEndTime;
        address highestBidder;
        uint256 highestBid;
    }
    
    // Mapping from listing ID to Listing
    mapping(uint256 => Listing) public listings;
    uint256 public listingCounter;
    
    // Mapping to track creator royalty recipients
    mapping(address => mapping(uint256 => address)) public creatorOf;
    
    // Platform fee recipient
    address public feeRecipient;
    
    // Events
    event ItemListed(
        uint256 indexed listingId,
        address indexed seller,
        address indexed nftContract,
        uint256 tokenId,
        uint256 price,
        bool isAuction
    );
    
    event ItemSold(
        uint256 indexed listingId,
        address indexed buyer,
        address indexed seller,
        uint256 price
    );
    
    event ListingCancelled(uint256 indexed listingId);
    
    event BidPlaced(
        uint256 indexed listingId,
        address indexed bidder,
        uint256 amount
    );
    
    event AuctionEnded(
        uint256 indexed listingId,
        address indexed winner,
        uint256 finalPrice
    );
    
    event PlatformFeeUpdated(uint256 newFee);
    event RoyaltyUpdated(uint256 newRoyalty);
    
    constructor() {
        feeRecipient = msg.sender;
    }
    
    /**
     * @dev List NFT for fixed-price sale
     * @param nftContract Address of the NFT contract
     * @param tokenId Token ID to list
     * @param price Sale price in wei
     */
    function listItem(
        address nftContract,
        uint256 tokenId,
        uint256 price
    ) external nonReentrant returns (uint256) {
        require(price > 0, "Price must be greater than 0");
        
        IERC721 nft = IERC721(nftContract);
        require(nft.ownerOf(tokenId) == msg.sender, "Not the owner");
        require(
            nft.isApprovedForAll(msg.sender, address(this)) ||
            nft.getApproved(tokenId) == address(this),
            "Marketplace not approved"
        );
        
        listingCounter++;
        uint256 listingId = listingCounter;
        
        listings[listingId] = Listing({
            seller: msg.sender,
            nftContract: nftContract,
            tokenId: tokenId,
            price: price,
            isActive: true,
            isAuction: false,
            auctionEndTime: 0,
            highestBidder: address(0),
            highestBid: 0
        });
        
        // Record creator for royalty (if not already set)
        if (creatorOf[nftContract][tokenId] == address(0)) {
            creatorOf[nftContract][tokenId] = msg.sender;
        }
        
        emit ItemListed(listingId, msg.sender, nftContract, tokenId, price, false);
        return listingId;
    }
    
    /**
     * @dev List NFT for auction
     * @param nftContract Address of the NFT contract
     * @param tokenId Token ID to list
     * @param startingPrice Minimum bid price
     * @param duration Auction duration in seconds
     */
    function listItemForAuction(
        address nftContract,
        uint256 tokenId,
        uint256 startingPrice,
        uint256 duration
    ) external nonReentrant returns (uint256) {
        require(startingPrice > 0, "Starting price must be greater than 0");
        require(duration >= 300, "Auction duration must be at least 5 minutes");
        require(duration <= 7 days, "Auction duration too long");
        
        IERC721 nft = IERC721(nftContract);
        require(nft.ownerOf(tokenId) == msg.sender, "Not the owner");
        require(
            nft.isApprovedForAll(msg.sender, address(this)) ||
            nft.getApproved(tokenId) == address(this),
            "Marketplace not approved"
        );
        
        listingCounter++;
        uint256 listingId = listingCounter;
        
        listings[listingId] = Listing({
            seller: msg.sender,
            nftContract: nftContract,
            tokenId: tokenId,
            price: startingPrice,
            isActive: true,
            isAuction: true,
            auctionEndTime: block.timestamp + duration,
            highestBidder: address(0),
            highestBid: 0
        });
        
        // Record creator for royalty (if not already set)
        if (creatorOf[nftContract][tokenId] == address(0)) {
            creatorOf[nftContract][tokenId] = msg.sender;
        }
        
        emit ItemListed(listingId, msg.sender, nftContract, tokenId, startingPrice, true);
        return listingId;
    }
    
    /**
     * @dev Buy NFT at fixed price
     * @param listingId ID of the listing
     */
    function buyItem(uint256 listingId) external payable nonReentrant {
        Listing storage listing = listings[listingId];
        require(listing.isActive, "Listing not active");
        require(!listing.isAuction, "Item is in auction");
        require(msg.value == listing.price, "Incorrect payment amount");
        require(msg.sender != listing.seller, "Cannot buy your own item");
        
        listing.isActive = false;
        
        // Transfer NFT to buyer
        IERC721(listing.nftContract).safeTransferFrom(
            listing.seller,
            msg.sender,
            listing.tokenId
        );
        
        // Distribute payment
        _distributePayment(
            listing.nftContract,
            listing.tokenId,
            listing.seller,
            msg.value
        );
        
        emit ItemSold(listingId, msg.sender, listing.seller, msg.value);
    }
    
    /**
     * @dev Place bid on auction
     * @param listingId ID of the auction listing
     */
    function placeBid(uint256 listingId) external payable nonReentrant {
        Listing storage listing = listings[listingId];
        require(listing.isActive, "Listing not active");
        require(listing.isAuction, "Not an auction");
        require(block.timestamp < listing.auctionEndTime, "Auction ended");
        require(msg.sender != listing.seller, "Cannot bid on your own item");
        require(msg.value >= listing.price, "Bid below starting price");
        require(msg.value > listing.highestBid, "Bid not high enough");
        
        // Refund previous highest bidder
        if (listing.highestBidder != address(0)) {
            payable(listing.highestBidder).transfer(listing.highestBid);
        }
        
        listing.highestBidder = msg.sender;
        listing.highestBid = msg.value;
        
        emit BidPlaced(listingId, msg.sender, msg.value);
    }
    
    /**
     * @dev End auction and transfer NFT to winner
     * @param listingId ID of the auction listing
     */
    function endAuction(uint256 listingId) external nonReentrant {
        Listing storage listing = listings[listingId];
        require(listing.isActive, "Listing not active");
        require(listing.isAuction, "Not an auction");
        require(block.timestamp >= listing.auctionEndTime, "Auction not ended");
        
        listing.isActive = false;
        
        if (listing.highestBidder != address(0)) {
            // Transfer NFT to winner
            IERC721(listing.nftContract).safeTransferFrom(
                listing.seller,
                listing.highestBidder,
                listing.tokenId
            );
            
            // Distribute payment
            _distributePayment(
                listing.nftContract,
                listing.tokenId,
                listing.seller,
                listing.highestBid
            );
            
            emit AuctionEnded(listingId, listing.highestBidder, listing.highestBid);
            emit ItemSold(listingId, listing.highestBidder, listing.seller, listing.highestBid);
        } else {
            // No bids, auction failed
            emit AuctionEnded(listingId, address(0), 0);
        }
    }
    
    /**
     * @dev Cancel listing (only for fixed-price or auctions with no bids)
     * @param listingId ID of the listing
     */
    function cancelListing(uint256 listingId) external nonReentrant {
        Listing storage listing = listings[listingId];
        require(listing.isActive, "Listing not active");
        require(listing.seller == msg.sender, "Not the seller");
        
        if (listing.isAuction) {
            require(listing.highestBidder == address(0), "Auction has bids");
        }
        
        listing.isActive = false;
        emit ListingCancelled(listingId);
    }
    
    /**
     * @dev Internal function to distribute payment with fees and royalties
     */
    function _distributePayment(
        address nftContract,
        uint256 tokenId,
        address seller,
        uint256 amount
    ) internal {
        uint256 platformFee = (amount * platformFeePercent) / FEE_DENOMINATOR;
        uint256 royalty = 0;
        
        // Pay royalty to creator if not the seller
        address creator = creatorOf[nftContract][tokenId];
        if (creator != address(0) && creator != seller) {
            royalty = (amount * creatorRoyaltyPercent) / FEE_DENOMINATOR;
            payable(creator).transfer(royalty);
        }
        
        // Pay platform fee
        payable(feeRecipient).transfer(platformFee);
        
        // Pay seller
        uint256 sellerAmount = amount - platformFee - royalty;
        payable(seller).transfer(sellerAmount);
    }
    
    /**
     * @dev Update platform fee (only owner)
     * @param newFee New fee percentage (max 1000 = 10%)
     */
    function updatePlatformFee(uint256 newFee) external onlyOwner {
        require(newFee <= 1000, "Fee too high");
        platformFeePercent = newFee;
        emit PlatformFeeUpdated(newFee);
    }
    
    /**
     * @dev Update creator royalty (only owner)
     * @param newRoyalty New royalty percentage (max 2000 = 20%)
     */
    function updateCreatorRoyalty(uint256 newRoyalty) external onlyOwner {
        require(newRoyalty <= 2000, "Royalty too high");
        creatorRoyaltyPercent = newRoyalty;
        emit RoyaltyUpdated(newRoyalty);
    }
    
    /**
     * @dev Update fee recipient (only owner)
     * @param newRecipient New fee recipient address
     */
    function updateFeeRecipient(address newRecipient) external onlyOwner {
        require(newRecipient != address(0), "Invalid address");
        feeRecipient = newRecipient;
    }
    
    /**
     * @dev Get listing details
     * @param listingId ID of the listing
     */
    function getListing(uint256 listingId) external view returns (Listing memory) {
        return listings[listingId];
    }
    
    /**
     * @dev Check if auction has ended
     * @param listingId ID of the listing
     */
    function isAuctionEnded(uint256 listingId) external view returns (bool) {
        Listing memory listing = listings[listingId];
        return listing.isAuction && block.timestamp >= listing.auctionEndTime;
    }
}
