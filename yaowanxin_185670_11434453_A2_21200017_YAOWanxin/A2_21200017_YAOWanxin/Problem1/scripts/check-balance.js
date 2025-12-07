const hre = require("hardhat");

/**
 * Check deployer account balance and configuration
 */
async function main() {
  console.log("🔍 Checking Deployment Configuration");
  console.log("====================================\n");
  
  // Check network
  const network = hre.network.name;
  const chainId = hre.network.config.chainId;
  console.log(`📡 Network: ${network}`);
  console.log(`🔗 Chain ID: ${chainId}\n`);
  
  // Check RPC connection
  try {
    const blockNumber = await hre.ethers.provider.getBlockNumber();
    console.log(`✅ RPC Connection: OK`);
    console.log(`   Current Block: ${blockNumber}\n`);
  } catch (error) {
    console.error(`❌ RPC Connection: FAILED`);
    console.error(`   Error: ${error.message}\n`);
    process.exit(1);
  }
  
  // Check deployer account
  try {
    const [deployer] = await hre.ethers.getSigners();
    console.log(`👤 Deployer Address: ${deployer.address}`);
    
    // Check balance
    const balance = await hre.ethers.provider.getBalance(deployer.address);
    const balanceInEth = hre.ethers.formatEther(balance);
    
    console.log(`💰 Balance: ${balanceInEth} ETH`);
    
    // Estimate if balance is sufficient
    const estimatedGasNeeded = 0.2; // Rough estimate for 4 contracts
    
    if (parseFloat(balanceInEth) < estimatedGasNeeded) {
      console.log(`\n⚠️  WARNING: Balance may be insufficient!`);
      console.log(`   Recommended: At least ${estimatedGasNeeded} ETH`);
      console.log(`   Current: ${balanceInEth} ETH`);
      console.log(`\n   Get Sepolia ETH from a faucet:`);
      console.log(`   - https://sepoliafaucet.com`);
      console.log(`   - https://www.alchemy.com/faucets/ethereum-sepolia`);
      console.log(`   - https://faucet.quicknode.com/ethereum/sepolia\n`);
    } else {
      console.log(`✅ Balance is sufficient for deployment\n`);
    }
    
    // Check gas price
    const feeData = await hre.ethers.provider.getFeeData();
    console.log(`⛽ Current Gas Price: ${hre.ethers.formatUnits(feeData.gasPrice, "gwei")} Gwei`);
    
    if (feeData.maxFeePerGas) {
      console.log(`   Max Fee Per Gas: ${hre.ethers.formatUnits(feeData.maxFeePerGas, "gwei")} Gwei`);
    }
    
    console.log(`\n✅ Configuration check complete!`);
    console.log(`\nReady to deploy? Run:`);
    console.log(`npx hardhat run scripts/deploy.js --network ${network}`);
    
  } catch (error) {
    console.error(`\n❌ Configuration Check Failed!`);
    console.error(`Error: ${error.message}`);
    
    if (error.message.includes("private key")) {
      console.error(`\n💡 Tip: Make sure your .env file has a valid PRIVATE_KEY`);
    }
    
    process.exit(1);
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
