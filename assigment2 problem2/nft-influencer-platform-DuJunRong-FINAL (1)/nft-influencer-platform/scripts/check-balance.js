import hre from "hardhat";
const { ethers } = hre;
import dotenv from "dotenv";

dotenv.config();

async function main() {
  const address = "0x293B38d10A34eE4CDf1933DEe4F648525aBCa45E";
  
  console.log("Checking Sepolia balance for:", address);
  
  try {
    const balance = await ethers.provider.getBalance(address);
    const balanceInEth = ethers.formatEther(balance);
    
    console.log("Balance:", balanceInEth, "ETH");
    
    if (parseFloat(balanceInEth) < 0.05) {
      console.log("\n⚠️  Insufficient balance for deployment!");
      console.log("Need at least 0.05 ETH for deployment.");
      process.exit(1);
    } else {
      console.log("\n✅ Sufficient balance for deployment!");
    }
  } catch (error) {
    console.error("Error checking balance:", error.message);
    process.exit(1);
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
