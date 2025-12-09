const hre = require("hardhat");
require("dotenv").config();

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  const balance = await hre.ethers.provider.getBalance(deployer.address);
  
  console.log("Wallet Address:", deployer.address);
  console.log("Balance:", hre.ethers.formatEther(balance), "ETH");
  
  if (balance < hre.ethers.parseEther("0.01")) {
    console.log("\n⚠️  WARNING: Balance is very low!");
    console.log("You may need more Sepolia ETH from faucets.");
  } else {
    console.log("\n✅ Balance is sufficient for deployment");
  }
}

main().catch(console.error);
