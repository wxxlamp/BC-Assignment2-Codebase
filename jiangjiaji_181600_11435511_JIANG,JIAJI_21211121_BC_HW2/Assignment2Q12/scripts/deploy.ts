// Deployment script to deploy all contracts for quick local testing
// SPDX-License-Identifier: MIT
import { ethers } from "hardhat";

async function main() {
  const signers = await ethers.getSigners();
  const owner = signers[0];
  
  console.log("Deploying contracts with account:", owner.address);
  console.log("Account balance:", ethers.utils.formatEther(await owner.getBalance()), "ETH");

  // For Sepolia: use owner address for all roles if only one signer available
  const addr1 = signers[1]?.address || owner.address;
  const addr2 = signers[2]?.address || owner.address;
  const addr3 = signers[3]?.address || owner.address;

  // 1) SupplyChainTracker
  console.log("\nDeploying SupplyChainTracker...");
  const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
  const sc = await SupplyChainTracker.deploy(addr1, addr2, addr3);
  await sc.deployed();
  console.log("✅ SupplyChainTracker:", sc.address);

  // 2) EnergyCreditMarketplace
  console.log("\nDeploying EnergyCreditMarketplace...");
  const EnergyCreditMarketplace = await ethers.getContractFactory("EnergyCreditMarketplace");
  const ec = await EnergyCreditMarketplace.deploy(ethers.utils.parseEther("0.001"));
  await ec.deployed();
  console.log("✅ EnergyCreditMarketplace:", ec.address);

  // 3) TreasuryDAO (GovernanceToken is deployed inside)
  console.log("\nDeploying TreasuryDAO...");
  const TreasuryDAO = await ethers.getContractFactory("TreasuryDAO");
  const treasury = await TreasuryDAO.deploy();
  await treasury.deployed();
  console.log("✅ TreasuryDAO:", treasury.address);

  // 4) MultiSigEscrow
  console.log("\nDeploying MultiSigEscrow...");
  const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
  const ms = await MultiSigEscrow.deploy(addr1, addr2, addr3);
  await ms.deployed();
  console.log("✅ MultiSigEscrow:", ms.address);
  
  console.log("\n🎉 All contracts deployed successfully!");
}
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});


