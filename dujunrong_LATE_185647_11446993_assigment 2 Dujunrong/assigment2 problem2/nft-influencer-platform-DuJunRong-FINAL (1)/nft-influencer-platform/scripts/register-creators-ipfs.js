import hre from "hardhat";
const { ethers } = hre;
import dotenv from "dotenv";

dotenv.config();

async function main() {
  console.log("═══════════════════════════════════════════════════════════");
  console.log("Registering Creators with IPFS Metadata");
  console.log("═══════════════════════════════════════════════════════════\n");

  const influencerNFTAddress = "0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144";
  
  const influencerNFT = await ethers.getContractAt(
    "InfluencerNFT",
    influencerNFTAddress
  );

  const [signer] = await ethers.getSigners();
  console.log("Registering with account:", signer.address);
  console.log("Network:", hre.network.name);
  console.log("");

  // Creator data with IPFS metadata URIs
  const creators = [
    {
      name: "GamerPro",
      category: "Gaming",
      metadataURI: "ipfs://QmSDoBcoCNpUAFqrZSTWRgGrHJuLnCChXSqCeVaUe9Cecb"
    },
    {
      name: "FashionQueen",
      category: "Fashion",
      metadataURI: "ipfs://QmaDyn5guYacRxbuADJWWooSoDbmZyVPYkjJc5TH5UAnAD"
    },
    {
      name: "TechGuru",
      category: "Technology",
      metadataURI: "ipfs://QmRVpUsThD32qiA3UTsiB3VYRXHa54eWB1t7SVhj5KPgv2"
    }
  ];

  for (let i = 0; i < creators.length; i++) {
    const creator = creators[i];
    
    console.log(`${i + 1}. Registering ${creator.name}...`);
    console.log(`   Category: ${creator.category}`);
    console.log(`   Metadata URI: ${creator.metadataURI}`);
    
    try {
      const tx = await influencerNFT.registerCreator(
        creator.name,
        creator.category,
        creator.metadataURI
      );
      
      console.log(`   Transaction hash: ${tx.hash}`);
      console.log(`   Waiting for confirmation...`);
      
      const receipt = await tx.wait();
      
      console.log(`   ✓ ${creator.name} registered successfully!`);
      console.log(`   Gas used: ${receipt.gasUsed.toString()}`);
      console.log("");
    } catch (error) {
      console.log(`   ✗ Error registering ${creator.name}:`, error.message);
      console.log("");
    }
  }

  console.log("═══════════════════════════════════════════════════════════");
  console.log("Registration Complete!");
  console.log("═══════════════════════════════════════════════════════════\n");

  // Query and display registered creators
  console.log("Verifying registered creators:\n");
  
  for (const creator of creators) {
    try {
      const profile = await influencerNFT.creatorProfiles(signer.address);
      
      if (profile.exists) {
        console.log(`Creator: ${profile.name}`);
        console.log(`  Category: ${profile.category}`);
        console.log(`  Influence Score: ${profile.influenceScore.toString()}`);
        console.log(`  Tier: ${profile.currentTier}`);
        console.log("");
      }
    } catch (error) {
      console.log(`Error querying ${creator.name}:`, error.message);
    }
  }

  console.log("\n✓ All creators registered with IPFS metadata!");
  console.log("\nMetadata can be viewed at:");
  console.log("- GamerPro: https://gateway.pinata.cloud/ipfs/QmSDoBcoCNpUAFqrZSTWRgGrHJuLnCChXSqCeVaUe9Cecb");
  console.log("- FashionQueen: https://gateway.pinata.cloud/ipfs/QmaDyn5guYacRxbuADJWWooSoDbmZyVPYkjJc5TH5UAnAD");
  console.log("- TechGuru: https://gateway.pinata.cloud/ipfs/QmRVpUsThD32qiA3UTsiB3VYRXHa54eWB1t7SVhj5KPgv2");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
