const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  // 1. 部署 FanToken
  const FanToken = await ethers.getContractFactory("FanToken");
  const fanToken = await FanToken.deploy();
  await fanToken.waitForDeployment();
  console.log("FanToken deployed to:", fanToken.target);

  // 2. 部署 InfluencerNFT
  const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
  const influencerNFT = await InfluencerNFT.deploy(fanToken.target);
  await influencerNFT.waitForDeployment();
  console.log("InfluencerNFT deployed to:", influencerNFT.target);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
