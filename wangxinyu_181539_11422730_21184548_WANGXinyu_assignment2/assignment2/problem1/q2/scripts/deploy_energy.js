const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying EnergyMarket with account:", deployer.address);

  // 初始价格：比如 0.001 ETH (用 Wei 表示)
  const initialPrice = ethers.parseEther("0.001");

  const Market = await ethers.getContractFactory("DecentralizedEnergyCreditMarket");
  const market = await Market.deploy(initialPrice);

  await market.waitForDeployment();

  console.log("Energy Market deployed to:", market.target);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
