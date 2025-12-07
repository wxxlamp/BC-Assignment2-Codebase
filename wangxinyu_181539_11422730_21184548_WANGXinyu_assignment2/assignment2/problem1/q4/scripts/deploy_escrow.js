const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying with:", deployer.address);

  // 模拟3个不同的地址
  // 实际部署时，你需要准备3个真实的钱包地址，或者自己填自己的3个小号
  // 这里演示方便，我们生成随机钱包，或者硬编码地址
  const buyer = "0x94237668ed7468353ac62cd159f2de1057915169"; // 替换为真实地址
  const seller = "0x698b381fb48f071a0ca9c8579d58f3dabb6cb9d8"; // 替换为真实地址
  const mediator = "0x9c35a436f7225bd0ba8565ab3bb767f52926b112"; // 替换为真实地址

  const Escrow = await ethers.getContractFactory("MultiSignatureEscrow");
  const escrow = await Escrow.deploy(buyer, seller, mediator);
  await escrow.waitForDeployment();

  console.log("Escrow deployed to:", escrow.target);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
