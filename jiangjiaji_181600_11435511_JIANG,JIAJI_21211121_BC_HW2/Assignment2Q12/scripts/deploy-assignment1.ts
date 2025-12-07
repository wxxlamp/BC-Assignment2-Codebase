import { ethers } from "hardhat";

async function main() {
  const [deployer, addr1, addr2] = await ethers.getSigners();
  
  console.log("========================================");
  console.log("Deploying Assignment 1 Contracts");
  console.log("========================================");
  console.log("Deploying with account:", deployer.address);
  console.log("Account balance:", ethers.utils.formatEther(await deployer.getBalance()), "ETH\n");

  // 1. Deploy SupplyChainTracker
  console.log("1️⃣  Deploying SupplyChainTracker...");
  const SupplyChain = await ethers.getContractFactory("SupplyChainTracker");
  const supplyChain = await SupplyChain.deploy(
    deployer.address,  // manufacturer
    addr1.address,     // distributor
    addr2.address      // retailer
  );
  await supplyChain.deployed();
  console.log("   ✅ SupplyChainTracker deployed to:", supplyChain.address);
  console.log("   - Manufacturer:", deployer.address);
  console.log("   - Distributor:", addr1.address);
  console.log("   - Retailer:", addr2.address, "\n");

  // Wait for confirmations
  await supplyChain.deployTransaction.wait(2);

  // 2. Deploy EnergyCreditMarketplace
  console.log("2️⃣  Deploying EnergyCreditMarketplace...");
  const initialPrice = ethers.utils.parseEther("0.001"); // 0.001 ETH per credit
  const Energy = await ethers.getContractFactory("EnergyCreditMarketplace");
  const energy = await Energy.deploy(initialPrice);
  await energy.deployed();
  console.log("   ✅ EnergyCreditMarketplace deployed to:", energy.address);
  console.log("   - Initial price:", ethers.utils.formatEther(initialPrice), "ETH per credit\n");

  await energy.deployTransaction.wait(2);

  // 3. Deploy TreasuryDAO
  console.log("3️⃣  Deploying TreasuryDAO...");
  const Treasury = await ethers.getContractFactory("TreasuryDAO");
  const treasury = await Treasury.deploy();
  await treasury.deployed();
  console.log("   ✅ TreasuryDAO deployed to:", treasury.address);
  
  // Get governance token address
  const govTokenAddress = await treasury.governanceToken();
  console.log("   - GovernanceToken deployed to:", govTokenAddress, "\n");

  await treasury.deployTransaction.wait(2);

  // 4. Deploy MultiSigEscrow
  console.log("4️⃣  Deploying MultiSigEscrow...");
  const Escrow = await ethers.getContractFactory("MultiSigEscrow");
  const escrow = await Escrow.deploy(
    deployer.address,  // buyer
    addr1.address,     // seller
    addr2.address      // mediator
  );
  await escrow.deployed();
  console.log("   ✅ MultiSigEscrow deployed to:", escrow.address);
  console.log("   - Buyer:", deployer.address);
  console.log("   - Seller:", addr1.address);
  console.log("   - Mediator:", addr2.address, "\n");

  await escrow.deployTransaction.wait(2);

  // Summary
  console.log("\n========================================");
  console.log("📋 Deployment Summary");
  console.log("========================================");
  console.log("Network:", (await ethers.provider.getNetwork()).name);
  console.log("\n📝 Contract Addresses:");
  console.log("SupplyChainTracker:      ", supplyChain.address);
  console.log("EnergyCreditMarketplace: ", energy.address);
  console.log("TreasuryDAO:             ", treasury.address);
  console.log("GovernanceToken:         ", govTokenAddress);
  console.log("MultiSigEscrow:          ", escrow.address);

  console.log("\n🔍 Etherscan Verification Commands:");
  console.log("========================================");
  console.log(`npx hardhat verify --network sepolia ${supplyChain.address} "${deployer.address}" "${addr1.address}" "${addr2.address}"`);
  console.log(`npx hardhat verify --network sepolia ${energy.address} "${initialPrice}"`);
  console.log(`npx hardhat verify --network sepolia ${treasury.address}`);
  console.log(`npx hardhat verify --network sepolia ${govTokenAddress}`);
  console.log(`npx hardhat verify --network sepolia ${escrow.address} "${deployer.address}" "${addr1.address}" "${addr2.address}"`);

  console.log("\n✅ All contracts deployed successfully!");
  console.log("========================================\n");

  // Save deployment info to file
  const fs = require("fs");
  const deploymentInfo = {
    network: (await ethers.provider.getNetwork()).name,
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: {
      SupplyChainTracker: {
        address: supplyChain.address,
        constructorArgs: [deployer.address, addr1.address, addr2.address]
      },
      EnergyCreditMarketplace: {
        address: energy.address,
        constructorArgs: [initialPrice.toString()]
      },
      TreasuryDAO: {
        address: treasury.address,
        constructorArgs: []
      },
      GovernanceToken: {
        address: govTokenAddress,
        constructorArgs: []
      },
      MultiSigEscrow: {
        address: escrow.address,
        constructorArgs: [deployer.address, addr1.address, addr2.address]
      }
    }
  };

  fs.writeFileSync(
    "deployment-assignment1.json",
    JSON.stringify(deploymentInfo, null, 2)
  );
  console.log("📄 Deployment info saved to deployment-assignment1.json");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
