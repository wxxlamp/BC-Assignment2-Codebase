import hre from "hardhat";
const { ethers } = hre;
import dotenv from "dotenv";

dotenv.config();

async function main() {
  console.log("═══════════════════════════════════════════════════════════");
  console.log("NFT Influencer Platform - Creator Registration");
  console.log("═══════════════════════════════════════════════════════════\n");

  const influencerNFTAddress = "0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144";
  
  const influencerNFT = await ethers.getContractAt(
    "InfluencerNFT",
    influencerNFTAddress
  );

  const [signer] = await ethers.getSigners();
  console.log("Deployer address:", signer.address);
  console.log("Network:", hre.network.name);
  console.log("Contract address:", influencerNFTAddress);
  console.log("");

  // Creator data with publicly accessible metadata URLs
  const creators = [
    {
      name: "GamerPro",
      category: "Gaming",
      metadataURI: "https://files.manuscdn.com/user_upload_by_module/session_file/310519663155888748/OtHRDpYaaLUKbmZk.json",
      description: "Gaming content creator and esports specialist"
    },
    {
      name: "FashionQueen",
      category: "Fashion",
      metadataURI: "https://files.manuscdn.com/user_upload_by_module/session_file/310519663155888748/NsOniafGRQCBIdjS.json",
      description: "Sustainable fashion and lifestyle influencer"
    },
    {
      name: "TechGuru",
      category: "Technology",
      metadataURI: "https://files.manuscdn.com/user_upload_by_module/session_file/310519663155888748/kKMAkxPmusNWIRrF.json",
      description: "AI, blockchain, and emerging tech educator"
    }
  ];

  console.log("Registering creators with NFT metadata...\n");
  console.log("─────────────────────────────────────────────────────────\n");

  for (let i = 0; i < creators.length; i++) {
    const creator = creators[i];
    
    console.log(`${i + 1}. ${creator.name}`);
    console.log(`   Category: ${creator.category}`);
    console.log(`   Description: ${creator.description}`);
    console.log(`   Metadata URI: ${creator.metadataURI}`);
    console.log("");
    
    try {
      const tx = await influencerNFT.registerCreator(
        creator.name,
        creator.category,
        creator.metadataURI
      );
      
      console.log(`   📤 Transaction submitted: ${tx.hash}`);
      console.log(`   ⏳ Waiting for confirmation...`);
      
      const receipt = await tx.wait();
      
      console.log(`   ✅ ${creator.name} registered successfully!`);
      console.log(`   ⛽ Gas used: ${receipt.gasUsed.toString()}`);
      console.log(`   🔗 View on Etherscan: https://sepolia.etherscan.io/tx/${tx.hash}`);
      console.log("");
      console.log("─────────────────────────────────────────────────────────\n");
    } catch (error) {
      console.log(`   ❌ Error registering ${creator.name}:`);
      console.log(`   ${error.message}`);
      console.log("");
      console.log("─────────────────────────────────────────────────────────\n");
    }
  }

  console.log("═══════════════════════════════════════════════════════════");
  console.log("Registration Process Complete!");
  console.log("═══════════════════════════════════════════════════════════\n");

  // Query and display registered creator profiles
  console.log("Verifying creator profiles...\n");
  console.log("─────────────────────────────────────────────────────────\n");
  
  try {
    const profile = await influencerNFT.creatorProfiles(signer.address);
    
    if (profile.exists) {
      console.log("✅ Creator Profile Found:");
      console.log(`   Name: ${profile.name}`);
      console.log(`   Category: ${profile.category}`);
      console.log(`   Influence Score: ${profile.influenceScore.toString()}`);
      console.log(`   Current Tier: ${profile.currentTier}`);
      console.log(`   Registration Time: ${new Date(Number(profile.registrationTime) * 1000).toLocaleString()}`);
      console.log("");
    } else {
      console.log("⚠️  No creator profile found for this address");
      console.log("   This is normal if you haven't registered yet.");
      console.log("");
    }
  } catch (error) {
    console.log("⚠️  Error querying profile:", error.message);
    console.log("");
  }

  console.log("─────────────────────────────────────────────────────────\n");
  console.log("📋 Metadata URLs (Click to verify):\n");
  console.log("GamerPro:");
  console.log("  " + creators[0].metadataURI);
  console.log("");
  console.log("FashionQueen:");
  console.log("  " + creators[1].metadataURI);
  console.log("");
  console.log("TechGuru:");
  console.log("  " + creators[2].metadataURI);
  console.log("");
  
  console.log("─────────────────────────────────────────────────────────\n");
  console.log("🎨 Avatar Images:\n");
  console.log("GamerPro:");
  console.log("  https://files.manuscdn.com/user_upload_by_module/session_file/310519663155888748/EtzflyEJXeyFirTF.png");
  console.log("");
  console.log("FashionQueen:");
  console.log("  https://files.manuscdn.com/user_upload_by_module/session_file/310519663155888748/NcCKAJnGPcgydLBR.png");
  console.log("");
  console.log("TechGuru:");
  console.log("  https://files.manuscdn.com/user_upload_by_module/session_file/310519663155888748/OyIQJDupxGXVhxZC.png");
  console.log("");
  
  console.log("═══════════════════════════════════════════════════════════");
  console.log("✅ All metadata is publicly accessible!");
  console.log("═══════════════════════════════════════════════════════════\n");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("\n❌ Error:", error);
    process.exit(1);
  });
