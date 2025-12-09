const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contract with account:", deployer.address);

  // 用你刚才准备好的三个不同的地址替换这里
  const manufacturer = "0x94237668ed7468353ac62cd159f2de1057915169";
  const distributor = "0x698b381fb48f071a0ca9c8579d58f3dabb6cb9d8";
  const retailer = "0x9c35a436f7225bd0ba8565ab3bb767f52926b112";

  const Tracker = await ethers.getContractFactory("DecentralizedSupplyChainTracker");
  const tracker = await Tracker.deploy(manufacturer, distributor, retailer);

  // 【改动点1】等待部署完成
  await tracker.waitForDeployment();

  // 【改动点2】获取部署后的合约地址
  console.log("Contract deployed to:", tracker.target);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
