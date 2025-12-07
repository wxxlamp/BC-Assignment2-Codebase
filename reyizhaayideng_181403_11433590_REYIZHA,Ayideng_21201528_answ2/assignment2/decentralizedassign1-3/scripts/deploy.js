async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);

  // 部署 ERC20 代币
  console.log("Deploying MyERC20Token...");
  const Token = await ethers.getContractFactory("MyERC20Token");
  const token = await Token.deploy("VoteToken", "VT", 1000000);
  await token.waitForDeployment();
  console.log("Token deployed to:", await token.getAddress());

  // 部署 Treasury 合约
  console.log("Deploying DecentralizedTreasury...");
  const Treasury = await ethers.getContractFactory("DecentralizedTreasury");
  const treasury = await Treasury.deploy(await token.getAddress());
  await treasury.waitForDeployment();
  console.log("Treasury deployed to:", await treasury.getAddress());

  // 向 Treasury 合约转入一些 ETH
  console.log("Funding Treasury with 10 ETH...");
  await deployer.sendTransaction({
    to: await treasury.getAddress(),
    value: ethers.parseEther("10.0")
  });
  console.log("Treasury funded with 10 ETH");

  console.log("\nDeployment complete!");
  console.log("Token address:", await token.getAddress());
  console.log("Treasury address:", await treasury.getAddress());
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });