const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", (await deployer.getBalance()).toString());

  // Deploy FanToken
  const FanToken = await ethers.getContractFactory("FanToken");
  const fanToken = await FanToken.deploy();
  await fanToken.deployed();
  console.log("FanToken deployed to:", fanToken.address);

  // Deploy InfluencerNFT
  const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
  const influencerNFT = await InfluencerNFT.deploy();
  await influencerNFT.deployed();
  console.log("InfluencerNFT deployed to:", influencerNFT.address);

  // Deploy ReputationManager
  const ReputationManager = await ethers.getContractFactory("ReputationManager");
  const reputationManager = await ReputationManager.deploy(influencerNFT.address);
  await reputationManager.deployed();
  console.log("ReputationManager deployed to:", reputationManager.address);

  // Set up contract relationships
  console.log("Setting up contract relationships...");
  await influencerNFT.setReputationManager(reputationManager.address);
  await reputationManager.setFanToken(fanToken.address);
  await fanToken.setReputationManager(reputationManager.address);

  console.log("Deployment completed!");
  console.log("FanToken:", fanToken.address);
  console.log("InfluencerNFT:", influencerNFT.address);
  console.log("ReputationManager:", reputationManager.address);

  // Save deployment addresses to file
  const fs = require("fs");
  const deploymentInfo = {
    fanToken: fanToken.address,
    influencerNFT: influencerNFT.address,
    reputationManager: reputationManager.address,
    network: "sepolia",
    timestamp: new Date().toISOString()
  };
  
  fs.writeFileSync("deployment.json", JSON.stringify(deploymentInfo, null, 2));
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });