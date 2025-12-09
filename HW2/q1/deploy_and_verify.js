const { ethers } = require("hardhat");
const fs = require("fs");

async function main() {
  const [deployer] = await ethers.getSigners();
  
  console.log("🚀 Deploying Assignment 1 Contracts...");
  console.log("Deployer address:", deployer.address);
  console.log("Deployer balance:", ethers.utils.formatEther(await deployer.getBalance()), "ETH");

  const deploymentResults = {};

  try {
    // 1. Deploy SupplyChainTracker
    console.log("\n📦 Deploying SupplyChainTracker...");
    const SupplyChainTracker = await ethers.getContractFactory("SupplyChainTracker");
    const [manufacturer, distributor, retailer] = await ethers.getSigners();
    
    const supplyChainTracker = await SupplyChainTracker.deploy(
      manufacturer.address,
      distributor.address,
      retailer.address
    );
    await supplyChainTracker.deployed();
    deploymentResults.SupplyChainTracker = supplyChainTracker.address;
    console.log("✅ SupplyChainTracker deployed to:", supplyChainTracker.address);

    // 2. Deploy EnergyCreditTrading
    console.log("\n⚡ Deploying EnergyCreditTrading...");
    const EnergyCreditTrading = await ethers.getContractFactory("EnergyCreditTrading");
    const energyCreditTrading = await EnergyCreditTrading.deploy(ethers.utils.parseEther("0.001"));
    await energyCreditTrading.deployed();
    deploymentResults.EnergyCreditTrading = energyCreditTrading.address;
    console.log("✅ EnergyCreditTrading deployed to:", energyCreditTrading.address);

    // 3. Deploy DAOTreasury
    console.log("\n🏛️ Deploying DAOTreasury...");
    const DAOTreasury = await ethers.getContractFactory("DAOTreasury");
    const [user1, user2, user3] = await ethers.getSigners();
    
    const daoTreasury = await DAOTreasury.deploy(
      [user1.address, user2.address, user3.address],
      [
        ethers.utils.parseEther("1000"),
        ethers.utils.parseEther("2000"), 
        ethers.utils.parseEther("3000")
      ]
    );
    await daoTreasury.deployed();
    deploymentResults.DAOTreasury = daoTreasury.address;
    console.log("✅ DAOTreasury deployed to:", daoTreasury.address);

    // 4. Deploy MultiSignatureEscrow
    console.log("\n🔐 Deploying MultiSignatureEscrow...");
    const MultiSignatureEscrow = await ethers.getContractFactory("MultiSignatureEscrow");
    const [buyer, seller, mediator] = await ethers.getSigners();
    
    const multiSigEscrow = await MultiSignatureEscrow.deploy(
      buyer.address,
      seller.address,
      mediator.address
    );
    await multiSigEscrow.deployed();
    deploymentResults.MultiSignatureEscrow = multiSigEscrow.address;
    console.log("✅ MultiSignatureEscrow deployed to:", multiSigEscrow.address);

    // Save deployment information
    deploymentResults.network = (await ethers.provider.getNetwork()).name;
    deploymentResults.timestamp = new Date().toISOString();
    deploymentResults.deployer = deployer.address;

    fs.writeFileSync('deployment_results.json', JSON.stringify(deploymentResults, null, 2));
    console.log("\n💾 Deployment results saved to deployment_results.json");

    // Generate verification commands
    console.log("\n🔍 Verification Commands for Etherscan:");
    console.log(`npx hardhat verify --network sepolia ${supplyChainTracker.address} ${manufacturer.address} ${distributor.address} ${retailer.address}`);
    console.log(`npx hardhat verify --network sepolia ${energyCreditTrading.address} ${ethers.utils.parseEther("0.001")}`);
    console.log(`npx hardhat verify --network sepolia ${daoTreasury.address} "[${user1.address},${user2.address},${user3.address}]" "[${ethers.utils.parseEther("1000")},${ethers.utils.parseEther("2000")},${ethers.utils.parseEther("3000")}]"`);
    console.log(`npx hardhat verify --network sepolia ${multiSigEscrow.address} ${buyer.address} ${seller.address} ${mediator.address}`);

  } catch (error) {
    console.error("❌ Deployment failed:", error);
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });