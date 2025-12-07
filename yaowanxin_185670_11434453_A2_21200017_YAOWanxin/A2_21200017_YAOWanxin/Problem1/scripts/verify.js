const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

/**
 * Etherscan Verification Script
 * Verifies deployed smart contracts on Etherscan using hardhat-verify plugin
 */

/**
 * Verify a single contract on Etherscan
 */
async function verifyContract(contractName, address, constructorArgs) {
  console.log(`\n🔍 Verifying ${contractName} at ${address}...`);
  
  try {
    await hre.run("verify:verify", {
      address: address,
      constructorArguments: constructorArgs,
    });
    
    console.log(`✅ ${contractName} verified successfully!`);
    
    // Generate Etherscan URL
    const network = hre.network.name;
    let etherscanUrl;
    
    if (network === "sepolia") {
      etherscanUrl = `https://sepolia.etherscan.io/address/${address}#code`;
    } else if (network === "mainnet") {
      etherscanUrl = `https://etherscan.io/address/${address}#code`;
    } else {
      etherscanUrl = `https://${network}.etherscan.io/address/${address}#code`;
    }
    
    return {
      contractName,
      address,
      verified: true,
      etherscanUrl,
      error: null
    };
    
  } catch (error) {
    // Check if already verified
    if (error.message.includes("Already Verified")) {
      console.log(`ℹ️  ${contractName} is already verified on Etherscan`);
      
      const network = hre.network.name;
      let etherscanUrl;
      
      if (network === "sepolia") {
        etherscanUrl = `https://sepolia.etherscan.io/address/${address}#code`;
      } else if (network === "mainnet") {
        etherscanUrl = `https://etherscan.io/address/${address}#code`;
      } else {
        etherscanUrl = `https://${network}.etherscan.io/address/${address}#code`;
      }
      
      return {
        contractName,
        address,
        verified: true,
        etherscanUrl,
        error: "Already verified"
      };
    }
    
    console.error(`❌ Verification failed for ${contractName}:`, error.message);
    
    return {
      contractName,
      address,
      verified: false,
      etherscanUrl: null,
      error: error.message
    };
  }
}

/**
 * Load deployment information from JSON file
 */
function loadDeploymentInfo(deploymentFile) {
  try {
    const filepath = path.join(__dirname, "..", deploymentFile);
    
    if (!fs.existsSync(filepath)) {
      throw new Error(`Deployment file not found: ${filepath}`);
    }
    
    const data = fs.readFileSync(filepath, "utf8");
    return JSON.parse(data);
    
  } catch (error) {
    throw new Error(`Failed to load deployment info: ${error.message}`);
  }
}

/**
 * Find the most recent deployment file for the current network
 */
function findLatestDeploymentFile(networkName) {
  const reportsDir = path.join(__dirname, "..", "reports");
  
  if (!fs.existsSync(reportsDir)) {
    throw new Error("Reports directory not found");
  }
  
  const files = fs.readdirSync(reportsDir);
  const deploymentFiles = files.filter(f => 
    f.startsWith(`deployment-${networkName}-`) && f.endsWith(".json")
  );
  
  if (deploymentFiles.length === 0) {
    throw new Error(`No deployment files found for network: ${networkName}`);
  }
  
  // Sort by timestamp (filename contains timestamp)
  deploymentFiles.sort().reverse();
  
  return path.join("reports", deploymentFiles[0]);
}

/**
 * Save verification results to markdown file
 */
function saveVerificationResults(results, networkName) {
  const reportsDir = path.join(__dirname, "..", "reports");
  
  if (!fs.existsSync(reportsDir)) {
    fs.mkdirSync(reportsDir, { recursive: true });
  }
  
  let markdown = `# Etherscan Verification Results\n\n`;
  markdown += `**Network:** ${networkName}\n`;
  markdown += `**Verification Date:** ${new Date().toISOString()}\n\n`;
  markdown += `## Verified Contracts\n\n`;
  
  const verified = results.filter(r => r.verified);
  const failed = results.filter(r => !r.verified);
  
  if (verified.length > 0) {
    markdown += `| Contract Name | Address | Etherscan URL | Status |\n`;
    markdown += `|---------------|---------|---------------|--------|\n`;
    
    verified.forEach(r => {
      const status = r.error === "Already verified" ? "Already Verified" : "Newly Verified";
      markdown += `| ${r.contractName} | \`${r.address}\` | [View on Etherscan](${r.etherscanUrl}) | ✅ ${status} |\n`;
    });
  }
  
  if (failed.length > 0) {
    markdown += `\n## Failed Verifications\n\n`;
    markdown += `| Contract Name | Address | Error |\n`;
    markdown += `|---------------|---------|-------|\n`;
    
    failed.forEach(r => {
      markdown += `| ${r.contractName} | \`${r.address}\` | ${r.error} |\n`;
    });
  }
  
  markdown += `\n## Summary\n\n`;
  markdown += `- **Total Contracts:** ${results.length}\n`;
  markdown += `- **Successfully Verified:** ${verified.length}\n`;
  markdown += `- **Failed:** ${failed.length}\n`;
  
  if (verified.length > 0) {
    markdown += `\n## Quick Links\n\n`;
    verified.forEach(r => {
      markdown += `- [${r.contractName}](${r.etherscanUrl})\n`;
    });
  }
  
  const filepath = path.join(reportsDir, "etherscan-verification.md");
  fs.writeFileSync(filepath, markdown);
  
  console.log(`\n💾 Verification results saved to: ${filepath}`);
  
  return filepath;
}

/**
 * Main verification function
 */
async function main() {
  console.log("🚀 Starting Etherscan Verification");
  console.log("===================================\n");
  
  // Get network information
  const network = hre.network.name;
  console.log(`📡 Network: ${network}`);
  
  // Check if we're on a supported network
  if (network === "hardhat" || network === "localhost") {
    console.error("❌ Etherscan verification is not supported on local networks");
    console.log("ℹ️  Please deploy to a public testnet (e.g., Sepolia) first");
    process.exit(1);
  }
  
  // Check for Etherscan API key
  if (!process.env.ETHERSCAN_API_KEY) {
    console.error("❌ ETHERSCAN_API_KEY not found in environment variables");
    console.log("ℹ️  Please add ETHERSCAN_API_KEY to your .env file");
    process.exit(1);
  }
  
  try {
    // Load deployment information
    let deploymentFile;
    
    // Check if deployment file was provided as argument
    if (process.argv.length > 2) {
      deploymentFile = process.argv[2];
      console.log(`📄 Using specified deployment file: ${deploymentFile}`);
    } else {
      // Find the latest deployment file for this network
      deploymentFile = findLatestDeploymentFile(network);
      console.log(`📄 Using latest deployment file: ${deploymentFile}`);
    }
    
    const deploymentInfo = loadDeploymentInfo(deploymentFile);
    
    console.log(`\n📋 Loaded deployment information:`);
    console.log(`   Network: ${deploymentInfo.network}`);
    console.log(`   Chain ID: ${deploymentInfo.chainId}`);
    console.log(`   Deployer: ${deploymentInfo.deployer}`);
    console.log(`   Contracts: ${deploymentInfo.contracts.length}`);
    
    // Verify each contract
    const verificationResults = [];
    
    for (const contract of deploymentInfo.contracts) {
      // Convert constructor args back to proper types
      const constructorArgs = contract.constructorArgs.map(arg => {
        // If it's a numeric string that looks like a BigInt, convert it
        if (typeof arg === 'string' && /^\d+$/.test(arg) && arg.length > 15) {
          return BigInt(arg);
        }
        return arg;
      });
      
      const result = await verifyContract(
        contract.name,
        contract.address,
        constructorArgs
      );
      
      verificationResults.push(result);
      
      // Add delay between verifications to avoid rate limiting
      if (deploymentInfo.contracts.indexOf(contract) < deploymentInfo.contracts.length - 1) {
        console.log("⏳ Waiting 5 seconds before next verification...");
        await new Promise(resolve => setTimeout(resolve, 5000));
      }
    }
    
    // Save results
    saveVerificationResults(verificationResults, network);
    
    // Print summary
    console.log("\n\n📊 Verification Summary");
    console.log("=======================");
    
    const verified = verificationResults.filter(r => r.verified);
    const failed = verificationResults.filter(r => !r.verified);
    
    console.log(`Total Contracts: ${verificationResults.length}`);
    console.log(`Successfully Verified: ${verified.length}`);
    console.log(`Failed: ${failed.length}`);
    
    if (verified.length > 0) {
      console.log("\n✅ Verified Contracts:");
      verified.forEach(r => {
        console.log(`   • ${r.contractName}: ${r.etherscanUrl}`);
      });
    }
    
    if (failed.length > 0) {
      console.log("\n❌ Failed Verifications:");
      failed.forEach(r => {
        console.log(`   • ${r.contractName}: ${r.error}`);
      });
    }
    
    if (failed.length > 0) {
      console.log("\n⚠️  Some verifications failed. Please check the errors above.");
      process.exit(1);
    }
    
    console.log("\n🎉 All contracts verified successfully!");
    
  } catch (error) {
    console.error("\n\n❌ Verification Failed!");
    console.error("=======================");
    console.error(error.message);
    process.exit(1);
  }
}

// Execute verification
main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
