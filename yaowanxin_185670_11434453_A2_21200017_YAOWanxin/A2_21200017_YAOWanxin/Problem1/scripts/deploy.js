const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

/**
 * Deployment script for all four smart contracts
 * Supports deployment to local Hardhat network and Sepolia testnet
 */

// Configuration for constructor parameters
const DEPLOYMENT_CONFIG = {
  SupplyChainTracker: {
    // These will be set to deployer address or specified addresses
    manufacturer: null, // Will be set dynamically
    distributor: null,
    retailer: null
  },
  EnergyCreditTrading: {
    initialPrice: hre.ethers.parseEther("0.001") // 0.001 ETH per credit
  },
  TreasuryManagement: {
    // No constructor parameters needed (deployer gets initial voting power)
  },
  MultiSigEscrow: {
    buyer: null, // Will be set dynamically
    seller: null,
    mediator: null
  }
};

// Retry configuration
const MAX_RETRIES = 3;
const RETRY_DELAY = 5000; // 5 seconds

/**
 * Sleep utility for retry delays
 */
function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

/**
 * Deploy a single contract with retry logic
 */
async function deployContractWithRetry(contractName, constructorArgs, retries = MAX_RETRIES) {
  for (let attempt = 1; attempt <= retries; attempt++) {
    try {
      console.log(`\n📦 Deploying ${contractName}... (Attempt ${attempt}/${retries})`);
      
      const ContractFactory = await hre.ethers.getContractFactory(contractName);
      const contract = await ContractFactory.deploy(...constructorArgs);
      
      // Wait for deployment to complete
      await contract.waitForDeployment();
      
      const address = await contract.getAddress();
      const deploymentTx = contract.deploymentTransaction();
      
      console.log(`✅ ${contractName} deployed successfully!`);
      console.log(`   Address: ${address}`);
      console.log(`   Transaction Hash: ${deploymentTx.hash}`);
      
      return {
        name: contractName,
        address: address,
        transactionHash: deploymentTx.hash,
        constructorArgs: constructorArgs,
        contract: contract
      };
      
    } catch (error) {
      console.error(`❌ Deployment attempt ${attempt} failed for ${contractName}:`, error.message);
      
      if (attempt < retries) {
        console.log(`⏳ Retrying in ${RETRY_DELAY / 1000} seconds...`);
        await sleep(RETRY_DELAY);
      } else {
        throw new Error(`Failed to deploy ${contractName} after ${retries} attempts: ${error.message}`);
      }
    }
  }
}

/**
 * Verify deployment by checking contract code
 */
async function verifyDeployment(address, contractName) {
  try {
    const code = await hre.ethers.provider.getCode(address);
    
    if (code === "0x" || code === "0x0") {
      throw new Error(`No contract code found at address ${address}`);
    }
    
    console.log(`✓ Verified: ${contractName} has code at ${address}`);
    return true;
  } catch (error) {
    console.error(`✗ Verification failed for ${contractName}:`, error.message);
    return false;
  }
}

/**
 * Test basic contract interaction
 */
async function testContractInteraction(deploymentResult) {
  const { name, contract } = deploymentResult;
  
  try {
    console.log(`\n🧪 Testing ${name} interaction...`);
    
    switch (name) {
      case "SupplyChainTracker":
        const participants = await contract.getParticipants();
        console.log(`   ✓ getParticipants() returned: ${participants.length} addresses`);
        break;
        
      case "EnergyCreditTrading":
        const summary = await contract.getMarketSummary();
        console.log(`   ✓ getMarketSummary() returned price: ${summary[0]}`);
        break;
        
      case "TreasuryManagement":
        const balance = await contract.getTreasuryBalance();
        console.log(`   ✓ getTreasuryBalance() returned: ${balance}`);
        break;
        
      case "MultiSigEscrow":
        const status = await contract.getEscrowStatus();
        console.log(`   ✓ getEscrowStatus() returned: ${status}`);
        break;
    }
    
    return true;
  } catch (error) {
    console.error(`   ✗ Interaction test failed for ${name}:`, error.message);
    return false;
  }
}

/**
 * Save deployment information to JSON file
 */
function saveDeploymentInfo(deployments, networkName) {
  const reportsDir = path.join(__dirname, "..", "reports");
  
  // Create reports directory if it doesn't exist
  if (!fs.existsSync(reportsDir)) {
    fs.mkdirSync(reportsDir, { recursive: true });
  }
  
  const deploymentInfo = {
    network: networkName,
    chainId: hre.network.config.chainId,
    timestamp: new Date().toISOString(),
    deployer: deployments.deployer,
    contracts: deployments.contracts.map(d => ({
      name: d.name,
      address: d.address,
      transactionHash: d.transactionHash,
      constructorArgs: d.constructorArgs.map(arg => {
        // Convert BigInt to string for JSON serialization
        if (typeof arg === 'bigint') {
          return arg.toString();
        }
        return arg;
      })
    }))
  };
  
  const filename = `deployment-${networkName}-${Date.now()}.json`;
  const filepath = path.join(reportsDir, filename);
  
  fs.writeFileSync(filepath, JSON.stringify(deploymentInfo, null, 2));
  console.log(`\n💾 Deployment info saved to: ${filepath}`);
  
  return filepath;
}

/**
 * Main deployment function
 */
async function main() {
  console.log("🚀 Starting Smart Contract Deployment");
  console.log("=====================================\n");
  
  // Get network information
  const network = hre.network.name;
  const chainId = hre.network.config.chainId;
  console.log(`📡 Network: ${network} (Chain ID: ${chainId})`);
  
  // Get deployer account
  const [deployer, addr1, addr2, addr3] = await hre.ethers.getSigners();
  console.log(`👤 Deployer: ${deployer.address}`);
  
  // Check deployer balance
  const balance = await hre.ethers.provider.getBalance(deployer.address);
  console.log(`💰 Deployer Balance: ${hre.ethers.formatEther(balance)} ETH`);
  
  if (balance === 0n) {
    throw new Error("Deployer account has no funds!");
  }
  
  // Set up constructor parameters
  // For SupplyChainTracker: use deployer and next two addresses
  DEPLOYMENT_CONFIG.SupplyChainTracker.manufacturer = deployer.address;
  DEPLOYMENT_CONFIG.SupplyChainTracker.distributor = addr1 ? addr1.address : deployer.address;
  DEPLOYMENT_CONFIG.SupplyChainTracker.retailer = addr2 ? addr2.address : deployer.address;
  
  // For MultiSigEscrow: use three different addresses
  DEPLOYMENT_CONFIG.MultiSigEscrow.buyer = deployer.address;
  DEPLOYMENT_CONFIG.MultiSigEscrow.seller = addr1 ? addr1.address : deployer.address;
  DEPLOYMENT_CONFIG.MultiSigEscrow.mediator = addr2 ? addr2.address : deployer.address;
  
  console.log("\n📋 Constructor Parameters:");
  console.log("   SupplyChainTracker:");
  console.log(`     - Manufacturer: ${DEPLOYMENT_CONFIG.SupplyChainTracker.manufacturer}`);
  console.log(`     - Distributor: ${DEPLOYMENT_CONFIG.SupplyChainTracker.distributor}`);
  console.log(`     - Retailer: ${DEPLOYMENT_CONFIG.SupplyChainTracker.retailer}`);
  console.log("   EnergyCreditTrading:");
  console.log(`     - Initial Price: ${hre.ethers.formatEther(DEPLOYMENT_CONFIG.EnergyCreditTrading.initialPrice)} ETH`);
  console.log("   TreasuryManagement:");
  console.log(`     - No constructor parameters (deployer gets initial voting power)`);
  console.log("   MultiSigEscrow:");
  console.log(`     - Buyer: ${DEPLOYMENT_CONFIG.MultiSigEscrow.buyer}`);
  console.log(`     - Seller: ${DEPLOYMENT_CONFIG.MultiSigEscrow.seller}`);
  console.log(`     - Mediator: ${DEPLOYMENT_CONFIG.MultiSigEscrow.mediator}`);
  
  const deployments = [];
  
  try {
    // Deploy SupplyChainTracker
    const supplyChain = await deployContractWithRetry(
      "SupplyChainTracker",
      [
        DEPLOYMENT_CONFIG.SupplyChainTracker.manufacturer,
        DEPLOYMENT_CONFIG.SupplyChainTracker.distributor,
        DEPLOYMENT_CONFIG.SupplyChainTracker.retailer
      ]
    );
    deployments.push(supplyChain);
    
    // Deploy EnergyCreditTrading
    const energyCredit = await deployContractWithRetry(
      "EnergyCreditTrading",
      [DEPLOYMENT_CONFIG.EnergyCreditTrading.initialPrice]
    );
    deployments.push(energyCredit);
    
    // Deploy TreasuryManagement
    const treasury = await deployContractWithRetry(
      "TreasuryManagement",
      []
    );
    deployments.push(treasury);
    
    // Deploy MultiSigEscrow
    const escrow = await deployContractWithRetry(
      "MultiSigEscrow",
      [
        DEPLOYMENT_CONFIG.MultiSigEscrow.buyer,
        DEPLOYMENT_CONFIG.MultiSigEscrow.seller,
        DEPLOYMENT_CONFIG.MultiSigEscrow.mediator
      ]
    );
    deployments.push(escrow);
    
    console.log("\n\n✅ All Contracts Deployed Successfully!");
    console.log("========================================");
    
    // Verify all deployments
    console.log("\n🔍 Verifying Deployments...");
    let allVerified = true;
    for (const deployment of deployments) {
      const verified = await verifyDeployment(deployment.address, deployment.name);
      if (!verified) {
        allVerified = false;
      }
    }
    
    if (!allVerified) {
      console.warn("\n⚠️  Some deployments could not be verified!");
    } else {
      console.log("\n✅ All deployments verified!");
    }
    
    // Test basic interactions
    console.log("\n🧪 Testing Contract Interactions...");
    let allTestsPassed = true;
    for (const deployment of deployments) {
      const testPassed = await testContractInteraction(deployment);
      if (!testPassed) {
        allTestsPassed = false;
      }
    }
    
    if (!allTestsPassed) {
      console.warn("\n⚠️  Some interaction tests failed!");
    } else {
      console.log("\n✅ All interaction tests passed!");
    }
    
    // Save deployment information
    const deploymentData = {
      deployer: deployer.address,
      contracts: deployments
    };
    saveDeploymentInfo(deploymentData, network);
    
    // Print summary
    console.log("\n\n📊 Deployment Summary");
    console.log("=====================");
    console.log(`Network: ${network}`);
    console.log(`Chain ID: ${chainId}`);
    console.log(`Deployer: ${deployer.address}`);
    console.log("\nDeployed Contracts:");
    deployments.forEach(d => {
      console.log(`  • ${d.name}`);
      console.log(`    Address: ${d.address}`);
      console.log(`    TX Hash: ${d.transactionHash}`);
    });
    
    console.log("\n🎉 Deployment Complete!");
    
  } catch (error) {
    console.error("\n\n❌ Deployment Failed!");
    console.error("=====================");
    console.error(error);
    process.exit(1);
  }
}

// Execute deployment
main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
