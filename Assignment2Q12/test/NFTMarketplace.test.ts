import { expect } from "chai";
import { ethers } from "hardhat";

describe("NFTMarketplace - Trading Strategy Tests", function () {
  let marketplace: any;
  let influencerNFT: any;
  let owner: any;
  let seller: any;
  let buyer: any;
  let buyer2: any;
  let creator: any;

  const PLATFORM_FEE = 250; // 2.5%
  const CREATOR_ROYALTY = 500; // 5%

  beforeEach(async function () {
    [owner, seller, buyer, buyer2, creator] = await ethers.getSigners();

    // Deploy InfluencerNFT
    const InfluencerNFTFactory = await ethers.getContractFactory("InfluencerNFT");
    influencerNFT = await InfluencerNFTFactory.deploy();
    await influencerNFT.deployed();

    // Deploy NFTMarketplace
    const MarketplaceFactory = await ethers.getContractFactory("NFTMarketplace");
    marketplace = await MarketplaceFactory.deploy();
    await marketplace.deployed();

    // Mint NFT to seller
    await influencerNFT.connect(seller).mintCreatorNFT(
      "TestCreator",
      "Gaming",
      "ipfs://test"
    );

    // Approve marketplace
    await influencerNFT.connect(seller).setApprovalForAll(marketplace.address, true);
  });

  describe("Deployment", function () {
    it("should set correct initial values", async function () {
      expect(await marketplace.platformFeePercent()).to.equal(PLATFORM_FEE);
      expect(await marketplace.creatorRoyaltyPercent()).to.equal(CREATOR_ROYALTY);
      expect(await marketplace.feeRecipient()).to.equal(owner.address);
    });

    it("should set owner correctly", async function () {
      expect(await marketplace.owner()).to.equal(owner.address);
    });
  });

  describe("Fixed-Price Listings", function () {
    const LISTING_PRICE = ethers.utils.parseEther("1");

    it("should allow listing NFT for sale", async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );

      const listing = await marketplace.listings(1);
      expect(listing.seller).to.equal(seller.address);
      expect(listing.price).to.equal(LISTING_PRICE);
      expect(listing.isActive).to.be.true;
      expect(listing.isAuction).to.be.false;
    });

    it("should emit ItemListed event", async function () {
      await expect(
        marketplace.connect(seller).listItem(
          influencerNFT.address,
          1,
          LISTING_PRICE
        )
      )
        .to.emit(marketplace, "ItemListed")
        .withArgs(1, seller.address, influencerNFT.address, 1, LISTING_PRICE, false);
    });

    it("should reject listing with zero price", async function () {
      await expect(
        marketplace.connect(seller).listItem(influencerNFT.address, 1, 0)
      ).to.be.revertedWith("Price must be greater than 0");
    });

    it("should reject listing from non-owner", async function () {
      await expect(
        marketplace.connect(buyer).listItem(
          influencerNFT.address,
          1,
          LISTING_PRICE
        )
      ).to.be.revertedWith("Not the owner");
    });

    it("should reject listing without marketplace approval", async function () {
      await influencerNFT.connect(seller).setApprovalForAll(marketplace.address, false);
      
      await expect(
        marketplace.connect(seller).listItem(
          influencerNFT.address,
          1,
          LISTING_PRICE
        )
      ).to.be.revertedWith("Marketplace not approved");
    });

    it("should increment listing counter", async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );

      expect(await marketplace.listingCounter()).to.equal(1);
    });
  });

  describe("Buying NFTs", function () {
    const LISTING_PRICE = ethers.utils.parseEther("1");

    beforeEach(async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );
    });

    it("should allow buying listed NFT", async function () {
      await marketplace.connect(buyer).buyItem(1, { value: LISTING_PRICE });

      expect(await influencerNFT.ownerOf(1)).to.equal(buyer.address);
    });

    it("should emit ItemSold event", async function () {
      await expect(
        marketplace.connect(buyer).buyItem(1, { value: LISTING_PRICE })
      )
        .to.emit(marketplace, "ItemSold")
        .withArgs(1, buyer.address, seller.address, LISTING_PRICE);
    });

    it("should deactivate listing after purchase", async function () {
      await marketplace.connect(buyer).buyItem(1, { value: LISTING_PRICE });

      const listing = await marketplace.listings(1);
      expect(listing.isActive).to.be.false;
    });

    it("should distribute payment correctly", async function () {
      const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
      const ownerBalanceBefore = await ethers.provider.getBalance(owner.address);

      await marketplace.connect(buyer).buyItem(1, { value: LISTING_PRICE });

      const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
      const ownerBalanceAfter = await ethers.provider.getBalance(owner.address);

      // Platform fee: 2.5%
      const platformFee = LISTING_PRICE.mul(PLATFORM_FEE).div(10000);
      // Seller gets: 97.5% (no royalty since seller is creator)
      const sellerAmount = LISTING_PRICE.sub(platformFee);

      expect(sellerBalanceAfter.sub(sellerBalanceBefore)).to.equal(sellerAmount);
      expect(ownerBalanceAfter.sub(ownerBalanceBefore)).to.equal(platformFee);
    });

    it("should reject purchase with incorrect payment", async function () {
      const wrongAmount = ethers.utils.parseEther("0.5");
      
      await expect(
        marketplace.connect(buyer).buyItem(1, { value: wrongAmount })
      ).to.be.revertedWith("Incorrect payment amount");
    });

    it("should reject seller buying own item", async function () {
      await expect(
        marketplace.connect(seller).buyItem(1, { value: LISTING_PRICE })
      ).to.be.revertedWith("Cannot buy your own item");
    });

    it("should reject buying inactive listing", async function () {
      await marketplace.connect(buyer).buyItem(1, { value: LISTING_PRICE });
      
      await expect(
        marketplace.connect(buyer2).buyItem(1, { value: LISTING_PRICE })
      ).to.be.revertedWith("Listing not active");
    });
  });

  describe("Auction Listings", function () {
    const STARTING_PRICE = ethers.utils.parseEther("1");
    const DURATION = 3600; // 1 hour

    it("should allow listing NFT for auction", async function () {
      await marketplace.connect(seller).listItemForAuction(
        influencerNFT.address,
        1,
        STARTING_PRICE,
        DURATION
      );

      const listing = await marketplace.listings(1);
      expect(listing.seller).to.equal(seller.address);
      expect(listing.price).to.equal(STARTING_PRICE);
      expect(listing.isActive).to.be.true;
      expect(listing.isAuction).to.be.true;
    });

    it("should emit ItemListed event for auction", async function () {
      await expect(
        marketplace.connect(seller).listItemForAuction(
          influencerNFT.address,
          1,
          STARTING_PRICE,
          DURATION
        )
      )
        .to.emit(marketplace, "ItemListed")
        .withArgs(1, seller.address, influencerNFT.address, 1, STARTING_PRICE, true);
    });

    it("should reject auction with zero starting price", async function () {
      await expect(
        marketplace.connect(seller).listItemForAuction(
          influencerNFT.address,
          1,
          0,
          DURATION
        )
      ).to.be.revertedWith("Starting price must be greater than 0");
    });

    it("should reject auction with too short duration", async function () {
      await expect(
        marketplace.connect(seller).listItemForAuction(
          influencerNFT.address,
          1,
          STARTING_PRICE,
          100 // Less than 300 seconds
        )
      ).to.be.revertedWith("Auction duration must be at least 5 minutes");
    });

    it("should reject auction with too long duration", async function () {
      const eightDays = 8 * 24 * 3600;
      await expect(
        marketplace.connect(seller).listItemForAuction(
          influencerNFT.address,
          1,
          STARTING_PRICE,
          eightDays
        )
      ).to.be.revertedWith("Auction duration too long");
    });
  });

  describe("Bidding on Auctions", function () {
    const STARTING_PRICE = ethers.utils.parseEther("1");
    const DURATION = 3600;

    beforeEach(async function () {
      await marketplace.connect(seller).listItemForAuction(
        influencerNFT.address,
        1,
        STARTING_PRICE,
        DURATION
      );
    });

    it("should allow placing bid", async function () {
      const bidAmount = ethers.utils.parseEther("1.5");
      await marketplace.connect(buyer).placeBid(1, { value: bidAmount });

      const listing = await marketplace.listings(1);
      expect(listing.highestBidder).to.equal(buyer.address);
      expect(listing.highestBid).to.equal(bidAmount);
    });

    it("should emit BidPlaced event", async function () {
      const bidAmount = ethers.utils.parseEther("1.5");
      
      await expect(
        marketplace.connect(buyer).placeBid(1, { value: bidAmount })
      )
        .to.emit(marketplace, "BidPlaced")
        .withArgs(1, buyer.address, bidAmount);
    });

    it("should refund previous bidder when outbid", async function () {
      const bid1 = ethers.utils.parseEther("1.5");
      const bid2 = ethers.utils.parseEther("2");

      await marketplace.connect(buyer).placeBid(1, { value: bid1 });
      
      const buyerBalanceBefore = await ethers.provider.getBalance(buyer.address);
      await marketplace.connect(buyer2).placeBid(1, { value: bid2 });
      const buyerBalanceAfter = await ethers.provider.getBalance(buyer.address);

      expect(buyerBalanceAfter.sub(buyerBalanceBefore)).to.equal(bid1);
    });

    it("should reject bid below starting price", async function () {
      const lowBid = ethers.utils.parseEther("0.5");
      
      await expect(
        marketplace.connect(buyer).placeBid(1, { value: lowBid })
      ).to.be.revertedWith("Bid below starting price");
    });

    it("should reject bid not higher than current highest", async function () {
      const bid1 = ethers.utils.parseEther("1.5");
      await marketplace.connect(buyer).placeBid(1, { value: bid1 });

      await expect(
        marketplace.connect(buyer2).placeBid(1, { value: bid1 })
      ).to.be.revertedWith("Bid not high enough");
    });

    it("should reject seller bidding on own auction", async function () {
      const bidAmount = ethers.utils.parseEther("1.5");
      
      await expect(
        marketplace.connect(seller).placeBid(1, { value: bidAmount })
      ).to.be.revertedWith("Cannot bid on your own item");
    });
  });

  describe("Ending Auctions", function () {
    const STARTING_PRICE = ethers.utils.parseEther("1");
    const DURATION = 300; // 5 minutes for faster testing

    beforeEach(async function () {
      await marketplace.connect(seller).listItemForAuction(
        influencerNFT.address,
        1,
        STARTING_PRICE,
        DURATION
      );
    });

    it("should end auction and transfer NFT to winner", async function () {
      const bidAmount = ethers.utils.parseEther("1.5");
      await marketplace.connect(buyer).placeBid(1, { value: bidAmount });

      // Fast forward time
      await ethers.provider.send("evm_increaseTime", [DURATION + 1]);
      await ethers.provider.send("evm_mine", []);

      await marketplace.endAuction(1);

      expect(await influencerNFT.ownerOf(1)).to.equal(buyer.address);
    });

    it("should emit AuctionEnded event", async function () {
      const bidAmount = ethers.utils.parseEther("1.5");
      await marketplace.connect(buyer).placeBid(1, { value: bidAmount });

      await ethers.provider.send("evm_increaseTime", [DURATION + 1]);
      await ethers.provider.send("evm_mine", []);

      await expect(marketplace.endAuction(1))
        .to.emit(marketplace, "AuctionEnded")
        .withArgs(1, buyer.address, bidAmount);
    });

    it("should reject ending auction before time expires", async function () {
      await expect(
        marketplace.endAuction(1)
      ).to.be.revertedWith("Auction not ended");
    });

    it("should handle auction with no bids", async function () {
      await ethers.provider.send("evm_increaseTime", [DURATION + 1]);
      await ethers.provider.send("evm_mine", []);

      await expect(marketplace.endAuction(1))
        .to.emit(marketplace, "AuctionEnded")
        .withArgs(1, ethers.constants.AddressZero, 0);

      // NFT should stay with seller
      expect(await influencerNFT.ownerOf(1)).to.equal(seller.address);
    });
  });

  describe("Cancelling Listings", function () {
    const LISTING_PRICE = ethers.utils.parseEther("1");

    it("should allow seller to cancel fixed-price listing", async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );

      await marketplace.connect(seller).cancelListing(1);

      const listing = await marketplace.listings(1);
      expect(listing.isActive).to.be.false;
    });

    it("should emit ListingCancelled event", async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );

      await expect(marketplace.connect(seller).cancelListing(1))
        .to.emit(marketplace, "ListingCancelled")
        .withArgs(1);
    });

    it("should reject cancellation from non-seller", async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );

      await expect(
        marketplace.connect(buyer).cancelListing(1)
      ).to.be.revertedWith("Not the seller");
    });

    it("should reject cancelling auction with bids", async function () {
      await marketplace.connect(seller).listItemForAuction(
        influencerNFT.address,
        1,
        LISTING_PRICE,
        3600
      );

      const bidAmount = ethers.utils.parseEther("1.5");
      await marketplace.connect(buyer).placeBid(1, { value: bidAmount });

      await expect(
        marketplace.connect(seller).cancelListing(1)
      ).to.be.revertedWith("Auction has bids");
    });
  });

  describe("Platform Fees and Royalties", function () {
    it("should allow owner to update platform fee", async function () {
      const newFee = 500; // 5%
      await marketplace.updatePlatformFee(newFee);
      expect(await marketplace.platformFeePercent()).to.equal(newFee);
    });

    it("should emit PlatformFeeUpdated event", async function () {
      const newFee = 500;
      await expect(marketplace.updatePlatformFee(newFee))
        .to.emit(marketplace, "PlatformFeeUpdated")
        .withArgs(newFee);
    });

    it("should reject platform fee above 10%", async function () {
      const highFee = 1001; // 10.01%
      await expect(
        marketplace.updatePlatformFee(highFee)
      ).to.be.revertedWith("Fee too high");
    });

    it("should allow owner to update royalty", async function () {
      const newRoyalty = 1000; // 10%
      await marketplace.updateCreatorRoyalty(newRoyalty);
      expect(await marketplace.creatorRoyaltyPercent()).to.equal(newRoyalty);
    });

    it("should emit RoyaltyUpdated event", async function () {
      const newRoyalty = 1000;
      await expect(marketplace.updateCreatorRoyalty(newRoyalty))
        .to.emit(marketplace, "RoyaltyUpdated")
        .withArgs(newRoyalty);
    });

    it("should reject royalty above 20%", async function () {
      const highRoyalty = 2001; // 20.01%
      await expect(
        marketplace.updateCreatorRoyalty(highRoyalty)
      ).to.be.revertedWith("Royalty too high");
    });

    it("should allow owner to update fee recipient", async function () {
      await marketplace.updateFeeRecipient(buyer.address);
      expect(await marketplace.feeRecipient()).to.equal(buyer.address);
    });

    it("should reject zero address as fee recipient", async function () {
      await expect(
        marketplace.updateFeeRecipient(ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid address");
    });
  });

  describe("View Functions", function () {
    const LISTING_PRICE = ethers.utils.parseEther("1");

    beforeEach(async function () {
      await marketplace.connect(seller).listItem(
        influencerNFT.address,
        1,
        LISTING_PRICE
      );
    });

    it("should return listing details", async function () {
      const listing = await marketplace.getListing(1);
      expect(listing.seller).to.equal(seller.address);
      expect(listing.price).to.equal(LISTING_PRICE);
      expect(listing.isActive).to.be.true;
    });

    it("should check if auction has ended", async function () {
      await marketplace.connect(seller).listItemForAuction(
        influencerNFT.address,
        1,
        LISTING_PRICE,
        300
      );

      expect(await marketplace.isAuctionEnded(2)).to.be.false;

      await ethers.provider.send("evm_increaseTime", [301]);
      await ethers.provider.send("evm_mine", []);

      expect(await marketplace.isAuctionEnded(2)).to.be.true;
    });
  });
});
