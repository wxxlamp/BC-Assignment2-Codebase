import hre from "hardhat";
const { ethers } = hre;

async function main() {
  console.log("Starting deployment of NFT-Based Influencer Reputation Platform...\n");

  // Get deployer account
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", ethers.formatEther(await ethers.provider.getBalance(deployer.address)), "ETH\n");

  // Deploy FanToken
  console.log("Deploying FanToken...");
  const FanToken = await ethers.getContractFactory("FanToken");
  const initialSupply = 1000000; // 1 million tokens
  const fanToken = await FanToken.deploy(initialSupply);
  await fanToken.waitForDeployment();
  const fanTokenAddress = await fanToken.getAddress();
  console.log("✓ FanToken deployed to:", fanTokenAddress);
  console.log("  Initial supply:", initialSupply, "FAN tokens\n");

  // Deploy InfluencerNFT
  console.log("Deploying InfluencerNFT...");
  const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
  const influencerNFT = await InfluencerNFT.deploy();
  await influencerNFT.waitForDeployment();
  const influencerNFTAddress = await influencerNFT.getAddress();
  console.log("✓ InfluencerNFT deployed to:", influencerNFTAddress, "\n");

  // Deploy ReputationManager
  console.log("Deploying ReputationManager...");
  const ReputationManager = await ethers.getContractFactory("ReputationManager");
  const reputationManager = await ReputationManager.deploy(influencerNFTAddress, fanTokenAddress);
  await reputationManager.waitForDeployment();
  const reputationManagerAddress = await reputationManager.getAddress();
  console.log("✓ ReputationManager deployed to:", reputationManagerAddress, "\n");

  // Setup authorizations
  console.log("Setting up contract authorizations...");
  
  // Authorize ReputationManager to update influence scores
  const tx1 = await influencerNFT.setAuthorizedManager(reputationManagerAddress, true);
  await tx1.wait();
  console.log("✓ ReputationManager authorized in InfluencerNFT");

  // Authorize ReputationManager to spend FanTokens
  const tx2 = await fanToken.setAuthorizedSpender(reputationManagerAddress, true);
  await tx2.wait();
  console.log("✓ ReputationManager authorized in FanToken\n");

  // Print deployment summary
  console.log("═══════════════════════════════════════════════════════════");
  console.log("DEPLOYMENT SUMMARY");
  console.log("═══════════════════════════════════════════════════════════");
  console.log("Network:", (await ethers.provider.getNetwork()).name);
  console.log("Chain ID:", (await ethers.provider.getNetwork()).chainId);
  console.log("Deployer:", deployer.address);
  console.log("───────────────────────────────────────────────────────────");
  console.log("FanToken:           ", fanTokenAddress);
  console.log("InfluencerNFT:      ", influencerNFTAddress);
  console.log("ReputationManager:  ", reputationManagerAddress);
  console.log("═══════════════════════════════════════════════════════════\n");

  // Save deployment info to file
  const deploymentInfo = {
    network: (await ethers.provider.getNetwork()).name,
    chainId: Number((await ethers.provider.getNetwork()).chainId),
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: {
      FanToken: fanTokenAddress,
      InfluencerNFT: influencerNFTAddress,
      ReputationManager: reputationManagerAddress
    },
    configuration: {
      fanTokenInitialSupply: initialSupply,
      tierThresholds: {
        Bronze: 0,
        Silver: 1000,
        Gold: 5000,
        Platinum: 10000,
        Diamond: 50000
      },
      pointsPerInteraction: {
        like: 1,
        share: 5,
        comment: 3,
        donationPerWei: 10,
        fanTokenSpent: 2
      }
    }
  };

  const fs = await import('fs');
  fs.writeFileSync(
    './deployment-info.json',
    JSON.stringify(deploymentInfo, null, 2)
  );
  console.log("Deployment info saved to deployment-info.json");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
