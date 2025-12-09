const hre = require("hardhat");
require("dotenv").config();

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  // Problem1
  const SupplyChainTracker = await hre.ethers.getContractFactory("SupplyChainTracker");
  const p1Contract = await SupplyChainTracker.deploy(
    process.env.MANUFACTURER,
    process.env.DISTRIBUTOR,
    process.env.RETAILER
  );
  await p1Contract.waitForDeployment();
  console.log("Problem1 deployed to:", await p1Contract.getAddress());

  // Problem2
  const EnergyCredits = await hre.ethers.getContractFactory("EnergyCredits");
  const initialPrice = hre.ethers.parseEther("0.01");
  const p2Contract = await EnergyCredits.deploy(initialPrice);
  await p2Contract.waitForDeployment();
  console.log("Problem2 deployed to:", await p2Contract.getAddress());

  // Problem3
  const TreasuryDAO = await hre.ethers.getContractFactory("TreasuryDAO");
  const p3Contract = await TreasuryDAO.deploy();
  await p3Contract.waitForDeployment();
  console.log("Problem3 deployed to:", await p3Contract.getAddress());

  // Problem4
  const Escrow = await hre.ethers.getContractFactory("Escrow");
  const p4Contract = await Escrow.deploy(
    process.env.BUYER,
    process.env.SELLER,
    process.env.MEDIATOR
  );
  await p4Contract.waitForDeployment();
  console.log("Problem4 deployed to:", await p4Contract.getAddress());

  console.log("All contracts deployed successfully!");
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
