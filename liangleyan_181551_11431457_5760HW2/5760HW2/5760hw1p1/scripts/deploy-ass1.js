const { ethers } = require("hardhat");

async function main() {
  const [deployer, manufacturer, distributor, retailer, buyer, seller, mediator] =
    await ethers.getSigners();

  console.log("Deployer:", deployer.address);

  // 1) SupplyChainTracker
  const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
  const sct = await SupplyChainTracker.deploy(
    manufacturer.address,
    distributor.address,
    retailer.address
  );
  await sct.waitForDeployment();
  const sctAddr = await sct.getAddress();
  console.log("SupplyChainTracker:", sctAddr);

  // 2) EnergyCreditMarket (initialPrice= 1e15 wei as example)
  const EnergyCreditMarket = await ethers.getContractFactory("EnergyCreditMarket");
  const ecm = await EnergyCreditMarket.deploy(ethers.parseUnits("0.001", "ether"));
  await ecm.waitForDeployment();
  const ecmAddr = await ecm.getAddress();
  console.log("EnergyCreditMarket:", ecmAddr);

  // 3) TreasuryDAO (payable constructor)
  const TreasuryDAO = await ethers.getContractFactory("TreasuryDAO");
  const dao = await TreasuryDAO.deploy({ value: ethers.parseEther("0.1") });
  await dao.waitForDeployment();
  const daoAddr = await dao.getAddress();
  console.log("TreasuryDAO:", daoAddr);

  // 4) MultiSigEscrow
  const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
  const escrow = await MultiSigEscrow.deploy(
    buyer.address,
    seller.address,
    mediator.address
  );
  await escrow.waitForDeployment();
  const escrowAddr = await escrow.getAddress();
  console.log("MultiSigEscrow:", escrowAddr);

  console.log("\n=== Verify commands ===");
  console.log(`pnpm exec hardhat verify --network sepolia ${sctAddr} "${manufacturer.address}" "${distributor.address}" "${retailer.address}"`);
  console.log(`pnpm exec hardhat verify --network sepolia ${ecmAddr} "${ethers.parseUnits("0.001", "ether").toString()}"`);
  console.log(`pnpm exec hardhat verify --network sepolia ${daoAddr}`);
  console.log(`pnpm exec hardhat verify --network sepolia ${escrowAddr} "${buyer.address}" "${seller.address}" "${mediator.address}"`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
