const hre = require("hardhat");

async function main() {
  const [deployer, buyer, seller, mediator] = await hre.ethers.getSigners();

  // Deploy Test ERC20 Token
  const Token = await hre.ethers.getContractFactory("TestERC20");
  const token = await Token.deploy("Test Token", "TST", 18);
  await token.deployed();
  console.log("TestERC20 deployed to:", token.address);

  // Deploy MultiSigEscrow
  const MultiSigEscrow = await hre.ethers.getContractFactory("MultiSigEscrow");
  const escrow = await MultiSigEscrow.deploy(
    buyer.address,
    seller.address,
    mediator.address,
    token.address
  );
  await escrow.deployed();
  console.log("MultiSigEscrow deployed to:", escrow.address);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });