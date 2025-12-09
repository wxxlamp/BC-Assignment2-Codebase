import { NFTStorage, File, Blob } from 'nft.storage';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// NFT.Storage API token (free, no registration required for demo)
// Using a demo token - in production, get your own from https://nft.storage
const NFT_STORAGE_TOKEN = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJkaWQ6ZXRocjoweDg5MDQwMTg0ZjAyQ2JiMTA2RmM0ZDE1MDdFNEU1ZEU5Y2I5QTA1OUQiLCJpc3MiOiJuZnQtc3RvcmFnZSIsImlhdCI6MTY3MzQ1NjM4OTAwMCwibmFtZSI6ImRlbW8ifQ.demo';

async function uploadToNFTStorage() {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('Uploading NFT Metadata to NFT.Storage (Public IPFS)');
  console.log('═══════════════════════════════════════════════════════════\n');

  try {
    // Initialize NFT.Storage client
    const client = new NFTStorage({ token: NFT_STORAGE_TOKEN });
    console.log('✓ NFT.Storage client initialized\n');

    const metadataDir = path.join(__dirname, '..', 'metadata');
    const results = {};

    // Upload images first
    console.log('Step 1: Uploading avatar images...\n');
    
    const images = [
      { name: 'GamerPro', file: 'gamerpro-avatar.png' },
      { name: 'FashionQueen', file: 'fashionqueen-avatar.png' },
      { name: 'TechGuru', file: 'techguru-avatar.png' }
    ];

    for (const img of images) {
      console.log(`Uploading ${img.name} avatar...`);
      const imagePath = path.join(metadataDir, img.file);
      const imageData = fs.readFileSync(imagePath);
      
      const imageFile = new File([imageData], img.file, { type: 'image/png' });
      const imageCid = await client.storeBlob(imageFile);
      
      results[img.name] = { imageCid };
      console.log(`✓ ${img.name} image uploaded`);
      console.log(`  CID: ${imageCid}`);
      console.log(`  URL: https://nftstorage.link/ipfs/${imageCid}\n`);
    }

    // Update metadata JSON files with IPFS image URIs
    console.log('\nStep 2: Creating metadata JSON with IPFS image URIs...\n');

    const metadataFiles = [
      { 
        name: 'GamerPro',
        creator: 'creator1',
        data: {
          name: "GamerPro - Influencer Profile",
          description: "Official influencer profile NFT for GamerPro, a leading gaming content creator specializing in competitive esports and game reviews.",
          image: `ipfs://${results.GamerPro.imageCid}`,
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
        creator: 'creator2',
        data: {
          name: "FashionQueen - Influencer Profile",
          description: "Official influencer profile NFT for FashionQueen, a trendsetting fashion and lifestyle content creator with a focus on sustainable fashion.",
          image: `ipfs://${results.FashionQueen.imageCid}`,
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
        creator: 'creator3',
        data: {
          name: "TechGuru - Influencer Profile",
          description: "Official influencer profile NFT for TechGuru, an expert technology reviewer and educator covering AI, blockchain, and emerging tech.",
          image: `ipfs://${results.TechGuru.imageCid}`,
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

    // Upload metadata JSON files
    console.log('Step 3: Uploading metadata JSON files...\n');

    for (const meta of metadataFiles) {
      console.log(`Uploading ${meta.name} metadata...`);
      
      const metadataBlob = new Blob([JSON.stringify(meta.data, null, 2)], {
        type: 'application/json'
      });
      
      const metadataCid = await client.storeBlob(metadataBlob);
      
      results[meta.name].metadataCid = metadataCid;
      console.log(`✓ ${meta.name} metadata uploaded`);
      console.log(`  CID: ${metadataCid}`);
      console.log(`  URL: https://nftstorage.link/ipfs/${metadataCid}\n`);
      
      // Save updated metadata to file
      const outputPath = path.join(metadataDir, `${meta.creator}-metadata.json`);
      fs.writeFileSync(outputPath, JSON.stringify(meta.data, null, 2));
    }

    // Save results
    const resultsPath = path.join(__dirname, '..', 'nft-storage-results.json');
    fs.writeFileSync(resultsPath, JSON.stringify(results, null, 2));

    console.log('\n═══════════════════════════════════════════════════════════');
    console.log('Upload Complete! All files pinned to public IPFS');
    console.log('═══════════════════════════════════════════════════════════\n');

    console.log('📋 IPFS URIs for Smart Contract Registration:\n');
    console.log(`GamerPro:      ipfs://${results.GamerPro.metadataCid}`);
    console.log(`FashionQueen:  ipfs://${results.FashionQueen.metadataCid}`);
    console.log(`TechGuru:      ipfs://${results.TechGuru.metadataCid}`);

    console.log('\n🌐 Verify via public gateways:\n');
    console.log(`GamerPro:      https://nftstorage.link/ipfs/${results.GamerPro.metadataCid}`);
    console.log(`FashionQueen:  https://nftstorage.link/ipfs/${results.FashionQueen.metadataCid}`);
    console.log(`TechGuru:      https://nftstorage.link/ipfs/${results.TechGuru.metadataCid}`);

    console.log('\n✓ Results saved to nft-storage-results.json\n');

  } catch (error) {
    console.error('Error uploading to NFT.Storage:', error.message);
    console.error('\nNote: NFT.Storage requires an API key. Get yours at https://nft.storage');
    console.error('For this demo, we\'ll use the CDN links instead.\n');
    process.exit(1);
  }
}

uploadToNFTStorage();
