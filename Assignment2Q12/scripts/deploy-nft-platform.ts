import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  
  console.log("========================================");
  console.log("Deploying NFT Influencer Platform");
  console.log("========================================");
  console.log("Deploying with account:", deployer.address);
  console.log("Account balance:", ethers.utils.formatEther(await deployer.getBalance()), "ETH\n");

  // 1. Deploy FanToken
  console.log("1️⃣  Deploying FanToken (ERC-20)...");
  const FanToken = await ethers.getContractFactory("FanToken");
  const fanToken = await FanToken.deploy();
  await fanToken.deployed();
  console.log("   ✅ FanToken deployed to:", fanToken.address);
  
  const initialSupply = await fanToken.INITIAL_SUPPLY();
  const tokensPerBoost = await fanToken.TOKENS_PER_BOOST();
  console.log("   - Initial supply:", ethers.utils.formatEther(initialSupply), "FAN");
  console.log("   - Tokens per boost:", ethers.utils.formatEther(tokensPerBoost), "FAN\n");

  await fanToken.deployTransaction.wait(2);

  // 2. Deploy InfluencerNFT
  console.log("2️⃣  Deploying InfluencerNFT (ERC-721)...");
  const NFT = await ethers.getContractFactory("InfluencerNFT");
  const nft = await NFT.deploy();
  await nft.deployed();
  console.log("   ✅ InfluencerNFT deployed to:", nft.address);
  
  const silverThreshold = await nft.SILVER_THRESHOLD();
  const goldThreshold = await nft.GOLD_THRESHOLD();
  console.log("   - Silver threshold:", silverThreshold.toString(), "points");
  console.log("   - Gold threshold:", goldThreshold.toString(), "points\n");

  await nft.deployTransaction.wait(2);

  // 3. Deploy ReputationManager
  console.log("3️⃣  Deploying ReputationManager...");
  const Manager = await ethers.getContractFactory("ReputationManager");
  const manager = await Manager.deploy(nft.address, fanToken.address);
  await manager.deployed();
  console.log("   ✅ ReputationManager deployed to:", manager.address);
  
  const pointsPerLike = await manager.POINTS_PER_LIKE();
  const pointsPerShare = await manager.POINTS_PER_SHARE();
  const pointsPerDonation = await manager.POINTS_PER_DONATION();
  const pointsPerBoost = await manager.POINTS_PER_FAN_BOOST();
  console.log("   - Points per like:", pointsPerLike.toString());
  console.log("   - Points per share:", pointsPerShare.toString());
  console.log("   - Points per donation:", pointsPerDonation.toString());
  console.log("   - Points per fan boost:", pointsPerBoost.toString(), "\n");

  await manager.deployTransaction.wait(2);

  // 4. Setup: Authorize ReputationManager in FanToken
  console.log("4️⃣  Configuring contracts...");
  console.log("   - Authorizing ReputationManager as FanToken spender...");
  const authTx = await fanToken.addAuthorizedSpender(manager.address);
  await authTx.wait(1);
  console.log("   ✅ ReputationManager authorized in FanToken");

  // 5. Transfer NFT ownership to ReputationManager for automated score updates
  console.log("   - Transferring InfluencerNFT ownership to ReputationManager...");
  const transferTx = await nft.transferOwnership(manager.address);
  await transferTx.wait(1);
  console.log("   ✅ InfluencerNFT ownership transferred to ReputationManager\n");

  // Summary
  console.log("\n========================================");
  console.log("📋 Deployment Summary");
  console.log("========================================");
  console.log("Network:", (await ethers.provider.getNetwork()).name);
  console.log("\n📝 Contract Addresses:");
  console.log("FanToken:            ", fanToken.address);
  console.log("InfluencerNFT:       ", nft.address);
  console.log("ReputationManager:   ", manager.address);

  console.log("\n🔍 Etherscan Verification Commands:");
  console.log("========================================");
  console.log(`npx hardhat verify --network sepolia ${fanToken.address}`);
  console.log(`npx hardhat verify --network sepolia ${nft.address}`);
  console.log(`npx hardhat verify --network sepolia ${manager.address} "${nft.address}" "${fanToken.address}"`);

  console.log("\n📊 Platform Configuration:");
  console.log("========================================");
  console.log("Tier System:");
  console.log("  - Bronze: 0-99 points");
  console.log("  - Silver: 100-499 points");
  console.log("  - Gold: 500+ points");
  console.log("\nPoint System:");
  console.log("  - Like: 1 point");
  console.log("  - Share: 5 points");
  console.log("  - Donation: 10 points");
  console.log("  - Fan Boost: 50 points (costs 10 FAN tokens)");

  console.log("\n✅ NFT Platform deployed and configured successfully!");
  console.log("========================================\n");

  // Save deployment info to file
  const fs = require("fs");
  const deploymentInfo = {
    network: (await ethers.provider.getNetwork()).name,
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: {
      FanToken: {
        address: fanToken.address,
        constructorArgs: []
      },
      InfluencerNFT: {
        address: nft.address,
        constructorArgs: []
      },
      ReputationManager: {
        address: manager.address,
        constructorArgs: [nft.address, fanToken.address]
      }
    },
    configuration: {
      tierThresholds: {
        bronze: "0-99",
        silver: "100-499",
        gold: "500+"
      },
      pointSystem: {
        like: pointsPerLike.toString(),
        share: pointsPerShare.toString(),
        donation: pointsPerDonation.toString(),
        fanBoost: pointsPerBoost.toString()
      },
      tokenEconomics: {
        initialSupply: ethers.utils.formatEther(initialSupply),
        tokensPerBoost: ethers.utils.formatEther(tokensPerBoost)
      }
    }
  };

  fs.writeFileSync(
    "deployment-nft-platform.json",
    JSON.stringify(deploymentInfo, null, 2)
  );
  console.log("📄 Deployment info saved to deployment-nft-platform.json\n");

  // Example usage
  console.log("📖 Example Usage:");
  console.log("========================================");
  console.log("// Mint creator NFT");
  console.log(`const tx = await nft.mintCreatorNFT("Creator Name", "Gaming", "ipfs://metadata-uri");`);
  console.log("\n// Record engagement (as oracle)");
  console.log(`await manager.recordLike(creatorAddress);`);
  console.log(`await manager.recordShare(creatorAddress);`);
  console.log("\n// Fan boosts creator");
  console.log(`await fanToken.approve(manager.address, ethers.utils.parseEther("10"));`);
  console.log(`await manager.boostWithTokens(creatorAddress, ethers.utils.parseEther("10"));`);
  console.log("========================================\n");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
