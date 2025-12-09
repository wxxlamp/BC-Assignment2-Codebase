import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  
  console.log("========================================");
  console.log("Deploying NFT Marketplace");
  console.log("========================================");
  console.log("Deploying with account:", deployer.address);
  console.log("Account balance:", ethers.utils.formatEther(await deployer.getBalance()), "ETH\n");

  // Deploy NFTMarketplace
  console.log("1️⃣  Deploying NFTMarketplace...");
  const Marketplace = await ethers.getContractFactory("NFTMarketplace");
  const marketplace = await Marketplace.deploy();
  await marketplace.deployed();
  console.log("   ✅ NFTMarketplace deployed to:", marketplace.address);
  
  const platformFee = await marketplace.platformFeePercent();
  const royalty = await marketplace.creatorRoyaltyPercent();
  const feeRecipient = await marketplace.feeRecipient();
  
  console.log("   - Platform fee:", platformFee.toString(), "(2.5%)");
  console.log("   - Creator royalty:", royalty.toString(), "(5%)");
  console.log("   - Fee recipient:", feeRecipient);

  await marketplace.deployTransaction.wait(2);

  // Summary
  console.log("\n========================================");
  console.log("📋 Deployment Summary");
  console.log("========================================");
  console.log("Network:", (await ethers.provider.getNetwork()).name);
  console.log("\n📝 Contract Address:");
  console.log("NFTMarketplace:", marketplace.address);

  console.log("\n🔍 Etherscan Verification Command:");
  console.log("========================================");
  console.log(`npx hardhat verify --network sepolia ${marketplace.address}`);

  console.log("\n📊 Marketplace Configuration:");
  console.log("========================================");
  console.log("Platform Fee: 2.5%");
  console.log("Creator Royalty: 5%");
  console.log("Fee Recipient:", feeRecipient);
  console.log("\nSupported Features:");
  console.log("  ✅ Fixed-price listings");
  console.log("  ✅ Auction listings");
  console.log("  ✅ Bidding system");
  console.log("  ✅ Platform fee collection");
  console.log("  ✅ Creator royalty payments");
  console.log("  ✅ Listing cancellation");

  console.log("\n✅ NFT Marketplace deployed successfully!");
  console.log("========================================\n");

  // Save deployment info to file
  const fs = require("fs");
  const deploymentInfo = {
    network: (await ethers.provider.getNetwork()).name,
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contract: {
      NFTMarketplace: {
        address: marketplace.address,
        constructorArgs: []
      }
    },
    configuration: {
      platformFee: platformFee.toString(),
      creatorRoyalty: royalty.toString(),
      feeRecipient: feeRecipient
    }
  };

  fs.writeFileSync(
    "deployment-marketplace.json",
    JSON.stringify(deploymentInfo, null, 2)
  );
  console.log("📄 Deployment info saved to deployment-marketplace.json\n");

  // Example usage
  console.log("📖 Example Usage:");
  console.log("========================================");
  console.log("// List NFT for fixed-price sale");
  console.log(`await nft.setApprovalForAll(marketplace.address, true);`);
  console.log(`await marketplace.listItem(nftAddress, tokenId, ethers.utils.parseEther("1"));`);
  console.log("\n// Buy NFT");
  console.log(`await marketplace.buyItem(listingId, { value: ethers.utils.parseEther("1") });`);
  console.log("\n// List NFT for auction");
  console.log(`await marketplace.listItemForAuction(nftAddress, tokenId, ethers.utils.parseEther("1"), 3600);`);
  console.log("\n// Place bid");
  console.log(`await marketplace.placeBid(listingId, { value: ethers.utils.parseEther("1.5") });`);
  console.log("\n// End auction");
  console.log(`await marketplace.endAuction(listingId);`);
  console.log("========================================\n");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
