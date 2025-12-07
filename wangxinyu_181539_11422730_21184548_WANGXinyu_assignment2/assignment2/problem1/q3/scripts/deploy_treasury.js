const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  // 1. 部署 Mock Token (作为投票代币)
  // 实际项目中这里可能是已经存在的代币地址，但为了演示我们新部署一个
  const Token = await ethers.getContractFactory("MockERC20");
  const token = await Token.deploy();
  await token.waitForDeployment();
  
  const tokenAddress = token.target;
  console.log("MockERC20 Token deployed to:", tokenAddress);

  // 2. 部署 Treasury (金库)
  // 构造函数需要传入投票代币的地址
  const Treasury = await ethers.getContractFactory("DecentralizedTreasury");
  const treasury = await Treasury.deploy(tokenAddress);
  await treasury.waitForDeployment();

  console.log("DecentralizedTreasury deployed to:", treasury.target);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
