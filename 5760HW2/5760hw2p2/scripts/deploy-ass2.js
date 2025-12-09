const { ethers } = require("hardhat");

async function main() {
  const [deployer, updater] = await ethers.getSigners();
  console.log("Deployer:", deployer.address);

  // 1) FanToken (optional)
  const FanToken = await ethers.getContractFactory("FanToken");
  const fanToken = await FanToken.deploy();
  await fanToken.waitForDeployment();
  console.log("FanToken:", await fanToken.getAddress());

  // 2) ReputationManager
  const ReputationManager = await ethers.getContractFactory("ReputationManager");
  const rep = await ReputationManager.deploy(await fanToken.getAddress());
  await rep.waitForDeployment();
  console.log("ReputationManager:", await rep.getAddress());

  // set updater (simulate oracle)
  await (await rep.setUpdater(updater.address, true)).wait();
  console.log("Updater set:", updater.address);

  // 3) InfluencerNFT
  const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
  const nft = await InfluencerNFT.deploy(await rep.getAddress());
  await nft.waitForDeployment();
  console.log("InfluencerNFT:", await nft.getAddress());

  console.log("\n=== Verify commands ===");
  console.log(`pnpm exec hardhat verify --network sepolia ${await fanToken.getAddress()}`);
  console.log(`pnpm exec hardhat verify --network sepolia ${await rep.getAddress()} "${await fanToken.getAddress()}"`);
  console.log(`pnpm exec hardhat verify --network sepolia ${await nft.getAddress()} "${await rep.getAddress()}"`);
}

main().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
