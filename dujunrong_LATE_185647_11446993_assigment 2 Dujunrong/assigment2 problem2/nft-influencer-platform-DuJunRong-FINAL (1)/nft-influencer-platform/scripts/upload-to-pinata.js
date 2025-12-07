import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import FormData from 'form-data';
import fetch from 'node-fetch';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Pinata API credentials
const PINATA_API_KEY = '7375fe3a12c7ce050a7e';
const PINATA_SECRET_KEY = '3314495c48ce60c864ca3fb3030dac4ced254226d04ff32a9fddd5f08d20f3f5';

async function uploadFileToPinata(filePath, fileName) {
  const url = 'https://api.pinata.cloud/pinning/pinFileToIPFS';
  
  const formData = new FormData();
  formData.append('file', fs.createReadStream(filePath));
  
  const metadata = JSON.stringify({
    name: fileName,
  });
  formData.append('pinataMetadata', metadata);

  const options = JSON.stringify({
    cidVersion: 0,
  });
  formData.append('pinataOptions', options);

  try {
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'pinata_api_key': PINATA_API_KEY,
        'pinata_secret_api_key': PINATA_SECRET_KEY,
        ...formData.getHeaders()
      },
      body: formData
    });

    const data = await response.json();
    return data;
  } catch (error) {
    console.error('Error uploading to Pinata:', error);
    throw error;
  }
}

async function uploadJSONToPinata(jsonData, fileName) {
  const url = 'https://api.pinata.cloud/pinning/pinJSONToIPFS';
  
  const data = {
    pinataContent: jsonData,
    pinataMetadata: {
      name: fileName
    },
    pinataOptions: {
      cidVersion: 0
    }
  };

  try {
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'pinata_api_key': PINATA_API_KEY,
        'pinata_secret_api_key': PINATA_SECRET_KEY
      },
      body: JSON.stringify(data)
    });

    const result = await response.json();
    return result;
  } catch (error) {
    console.error('Error uploading JSON to Pinata:', error);
    throw error;
  }
}

async function main() {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('Uploading NFT Assets to IPFS via Pinata');
  console.log('═══════════════════════════════════════════════════════════\n');

  const metadataDir = path.join(__dirname, '..', 'metadata');
  const results = {};

  // Step 1: Upload avatar images
  console.log('Step 1: Uploading avatar images to IPFS...\n');
  
  const images = [
    { name: 'GamerPro', file: 'gamerpro-avatar.png' },
    { name: 'FashionQueen', file: 'fashionqueen-avatar.png' },
    { name: 'TechGuru', file: 'techguru-avatar.png' }
  ];

  for (const img of images) {
    console.log(`📤 Uploading ${img.name} avatar...`);
    const imagePath = path.join(metadataDir, img.file);
    
    try {
      const result = await uploadFileToPinata(imagePath, img.file);
      const ipfsHash = result.IpfsHash;
      
      results[img.name] = { 
        imageCid: ipfsHash,
        imageIpfsUri: `ipfs://${ipfsHash}`,
        imageGatewayUrl: `https://gateway.pinata.cloud/ipfs/${ipfsHash}`
      };
      
      console.log(`✅ ${img.name} uploaded successfully!`);
      console.log(`   CID: ${ipfsHash}`);
      console.log(`   IPFS URI: ipfs://${ipfsHash}`);
      console.log(`   Gateway URL: https://gateway.pinata.cloud/ipfs/${ipfsHash}`);
      console.log('');
    } catch (error) {
      console.error(`❌ Failed to upload ${img.name}:`, error.message);
      process.exit(1);
    }
  }

  // Step 2: Create and upload metadata JSON files
  console.log('\nStep 2: Creating and uploading metadata JSON files...\n');

  const metadataFiles = [
    {
      name: 'GamerPro',
      data: {
        name: "GamerPro - Influencer Profile",
        description: "Official influencer profile NFT for GamerPro, a leading gaming content creator specializing in competitive esports and game reviews.",
        image: results.GamerPro.imageIpfsUri,
        external_url: "https://platform.example.com/creator/gamerpro",
        attributes: [
          { trait_type: "Creator Name", value: "GamerPro" },
          { trait_type: "Category", value: "Gaming" },
          { trait_type: "Influence Tier", value: "Gold" },
          { trait_type: "Influence Score", value: 6000, display_type: "number" },
          { trait_type: "Registration Date", value: "2024-12-01", display_type: "date" },
          { trait_type: "Verified", value: "Yes" }
        ],
        properties: {
          category: "Gaming",
          tier: "Gold",
          score: 6000,
          social_links: {
            twitter: "https://twitter.com/gamerpro",
            youtube: "https://youtube.com/@gamerpro",
            twitch: "https://twitch.tv/gamerpro"
          }
        }
      }
    },
    {
      name: 'FashionQueen',
      data: {
        name: "FashionQueen - Influencer Profile",
        description: "Official influencer profile NFT for FashionQueen, a trendsetting fashion and lifestyle content creator with a focus on sustainable fashion.",
        image: results.FashionQueen.imageIpfsUri,
        external_url: "https://platform.example.com/creator/fashionqueen",
        attributes: [
          { trait_type: "Creator Name", value: "FashionQueen" },
          { trait_type: "Category", value: "Fashion" },
          { trait_type: "Influence Tier", value: "Platinum" },
          { trait_type: "Influence Score", value: 9940, display_type: "number" },
          { trait_type: "Registration Date", value: "2024-12-01", display_type: "date" },
          { trait_type: "Verified", value: "Yes" }
        ],
        properties: {
          category: "Fashion",
          tier: "Platinum",
          score: 9940,
          social_links: {
            instagram: "https://instagram.com/fashionqueen",
            tiktok: "https://tiktok.com/@fashionqueen",
            pinterest: "https://pinterest.com/fashionqueen"
          }
        }
      }
    },
    {
      name: 'TechGuru',
      data: {
        name: "TechGuru - Influencer Profile",
        description: "Official influencer profile NFT for TechGuru, an expert technology reviewer and educator covering AI, blockchain, and emerging tech.",
        image: results.TechGuru.imageIpfsUri,
        external_url: "https://platform.example.com/creator/techguru",
        attributes: [
          { trait_type: "Creator Name", value: "TechGuru" },
          { trait_type: "Category", value: "Technology" },
          { trait_type: "Influence Tier", value: "Silver" },
          { trait_type: "Influence Score", value: 2370, display_type: "number" },
          { trait_type: "Registration Date", value: "2024-12-01", display_type: "date" },
          { trait_type: "Verified", value: "Yes" }
        ],
        properties: {
          category: "Technology",
          tier: "Silver",
          score: 2370,
          social_links: {
            twitter: "https://twitter.com/techguru",
            youtube: "https://youtube.com/@techguru",
            medium: "https://medium.com/@techguru"
          }
        }
      }
    }
  ];

  for (const meta of metadataFiles) {
    console.log(`📤 Uploading ${meta.name} metadata...`);
    
    try {
      const result = await uploadJSONToPinata(meta.data, `${meta.name.toLowerCase()}-metadata.json`);
      const ipfsHash = result.IpfsHash;
      
      results[meta.name].metadataCid = ipfsHash;
      results[meta.name].metadataIpfsUri = `ipfs://${ipfsHash}`;
      results[meta.name].metadataGatewayUrl = `https://gateway.pinata.cloud/ipfs/${ipfsHash}`;
      
      console.log(`✅ ${meta.name} metadata uploaded successfully!`);
      console.log(`   CID: ${ipfsHash}`);
      console.log(`   IPFS URI: ipfs://${ipfsHash}`);
      console.log(`   Gateway URL: https://gateway.pinata.cloud/ipfs/${ipfsHash}`);
      console.log('');
      
      // Save metadata to file
      const outputPath = path.join(metadataDir, `${meta.name.toLowerCase()}-metadata-ipfs.json`);
      fs.writeFileSync(outputPath, JSON.stringify(meta.data, null, 2));
    } catch (error) {
      console.error(`❌ Failed to upload ${meta.name} metadata:`, error.message);
      process.exit(1);
    }
  }

  // Save all results
  const resultsPath = path.join(__dirname, '..', 'pinata-ipfs-results.json');
  fs.writeFileSync(resultsPath, JSON.stringify(results, null, 2));

  console.log('\n═══════════════════════════════════════════════════════════');
  console.log('✅ All files successfully uploaded to IPFS via Pinata!');
  console.log('═══════════════════════════════════════════════════════════\n');

  console.log('📋 IPFS URIs for Smart Contract Registration:\n');
  console.log(`GamerPro:      ipfs://${results.GamerPro.metadataCid}`);
  console.log(`FashionQueen:  ipfs://${results.FashionQueen.metadataCid}`);
  console.log(`TechGuru:      ipfs://${results.TechGuru.metadataCid}`);

  console.log('\n🌐 Verify via Pinata Gateway:\n');
  console.log(`GamerPro:      ${results.GamerPro.metadataGatewayUrl}`);
  console.log(`FashionQueen:  ${results.FashionQueen.metadataGatewayUrl}`);
  console.log(`TechGuru:      ${results.TechGuru.metadataGatewayUrl}`);

  console.log('\n🌐 Verify via Public IPFS Gateway:\n');
  console.log(`GamerPro:      https://ipfs.io/ipfs/${results.GamerPro.metadataCid}`);
  console.log(`FashionQueen:  https://ipfs.io/ipfs/${results.FashionQueen.metadataCid}`);
  console.log(`TechGuru:      https://ipfs.io/ipfs/${results.TechGuru.metadataCid}`);

  console.log('\n✅ Results saved to pinata-ipfs-results.json\n');
}

main().catch(console.error);
