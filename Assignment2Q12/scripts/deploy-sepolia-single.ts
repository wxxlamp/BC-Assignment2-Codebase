// Deployment script for Sepolia testnet with single account
// Deploys contracts that don't require multiple unique addresses
import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  
  console.log("========================================");
  console.log("Deploying Contracts to Sepolia Testnet");
  console.log("========================================");
  console.log("Deploying with account:", deployer.address);
  console.log("Account balance:", ethers.utils.formatEther(await deployer.getBalance()), "ETH\n");

  const deployedContracts: any = {};

  // 1. Deploy EnergyCreditMarketplace
  console.log("1️⃣  Deploying EnergyCreditMarketplace...");
  try {
    const initialPrice = ethers.utils.parseEther("0.001"); // 0.001 ETH per credit
    const Energy = await ethers.getContractFactory("EnergyCreditMarketplace");
    const energy = await Energy.deploy(initialPrice);
    await energy.deployed();
    console.log("   ✅ EnergyCreditMarketplace deployed to:", energy.address);
    console.log("   - Initial price:", ethers.utils.formatEther(initialPrice), "ETH per credit");
    await energy.deployTransaction.wait(2);
    deployedContracts.EnergyCreditMarketplace = energy.address;
  } catch (error) {
    console.log("   ❌ Failed to deploy EnergyCreditMarketplace:", error);
  }

  // 2. Deploy TreasuryDAO
  console.log("\n2️⃣  Deploying TreasuryDAO...");
  try {
    const Treasury = await ethers.getContractFactory("TreasuryDAO");
    const treasury = await Treasury.deploy();
    await treasury.deployed();
    console.log("   ✅ TreasuryDAO deployed to:", treasury.address);
    
    // Get governance token address
    const govTokenAddress = await treasury.governanceToken();
    console.log("   - GovernanceToken deployed to:", govTokenAddress);
    await treasury.deployTransaction.wait(2);
    deployedContracts.TreasuryDAO = treasury.address;
    deployedContracts.GovernanceToken = govTokenAddress;
  } catch (error) {
    console.log("   ❌ Failed to deploy TreasuryDAO:", error);
  }

  // 3. Attempt to deploy SupplyChainTracker (using deployer for all roles)
  console.log("\n3️⃣  Deploying SupplyChainTracker (single account mode)...");
  try {
    // Generate dummy addresses for testing
    const wallet1 = ethers.Wallet.createRandom();
    const wallet2 = ethers.Wallet.createRandom();
    
    const SupplyChain = await ethers.getContractFactory("SupplyChainTracker");
    const supplyChain = await SupplyChain.deploy(
      deployer.address,  // manufacturer
      wallet1.address,   // distributor (dummy)
      wallet2.address    // retailer (dummy)
    );
    await supplyChain.deployed();
    console.log("   ✅ SupplyChainTracker deployed to:", supplyChain.address);
    console.log("   - Manufacturer (your account):", deployer.address);
    console.log("   - Distributor (dummy):", wallet1.address);
    console.log("   - Retailer (dummy):", wallet2.address);
    console.log("   ⚠️  Note: Distributor and Retailer are dummy addresses for demo only");
    await supplyChain.deployTransaction.wait(2);
    deployedContracts.SupplyChainTracker = supplyChain.address;
  } catch (error) {
    console.log("   ❌ Failed to deploy SupplyChainTracker:", error);
  }

  // 4. Attempt to deploy MultiSigEscrow (using dummy addresses)
  console.log("\n4️⃣  Deploying MultiSigEscrow (single account mode)...");
  try {
    const wallet3 = ethers.Wallet.createRandom();
    const wallet4 = ethers.Wallet.createRandom();
    
    const Escrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await Escrow.deploy(
      deployer.address,  // buyer
      wallet3.address,   // seller (dummy)
      wallet4.address    // mediator (dummy)
    );
    await escrow.deployed();
    console.log("   ✅ MultiSigEscrow deployed to:", escrow.address);
    console.log("   - Buyer (your account):", deployer.address);
    console.log("   - Seller (dummy):", wallet3.address);
    console.log("   - Mediator (dummy):", wallet4.address);
    console.log("   ⚠️  Note: Seller and Mediator are dummy addresses for demo only");
    await escrow.deployTransaction.wait(2);
    deployedContracts.MultiSigEscrow = escrow.address;
  } catch (error) {
    console.log("   ❌ Failed to deploy MultiSigEscrow:", error);
  }

  // Summary
  console.log("\n========================================");
  console.log("📋 Deployment Summary");
  console.log("========================================");
  console.log("Network: Sepolia Testnet");
  console.log("\n📝 Successfully Deployed Contract Addresses:");
  
  Object.entries(deployedContracts).forEach(([name, address]) => {
    console.log(`${name}: ${address}`);
  });

  console.log("\n🔗 View on Etherscan:");
  Object.entries(deployedContracts).forEach(([name, address]) => {
    console.log(`${name}: https://sepolia.etherscan.io/address/${address}`);
  });

  console.log("\n✅ Deployment completed!");
  console.log("========================================\n");

  // Save deployment info to file
  const fs = require("fs");
  const deploymentInfo = {
    network: "sepolia",
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: deployedContracts
  };

  fs.writeFileSync(
    "deployment-sepolia.json",
    JSON.stringify(deploymentInfo, null, 2)
  );
  console.log("📄 Deployment info saved to deployment-sepolia.json");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
