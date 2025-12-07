const hre = require("hardhat");

async function main() {
  const SupplyChain = await hre.ethers.getContractFactory("SupplyChain");
  const supplyChain = await SupplyChain.deploy();
  await supplyChain.waitForDeployment();
  console.log("合约部署到:", supplyChain.target); // 打印合约地址
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});