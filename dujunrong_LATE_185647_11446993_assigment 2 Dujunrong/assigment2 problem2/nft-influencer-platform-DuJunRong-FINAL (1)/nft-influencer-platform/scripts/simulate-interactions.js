import hre from "hardhat";
const { ethers } = hre;
import fs from 'fs';

async function main() {
  console.log("Starting interaction simulation...\n");

  // Load deployment info
  const deploymentInfo = JSON.parse(fs.readFileSync('./deployment-info.json', 'utf8'));
  
  const influencerNFTAddress = deploymentInfo.contracts.InfluencerNFT;
  const reputationManagerAddress = deploymentInfo.contracts.ReputationManager;
  const fanTokenAddress = deploymentInfo.contracts.FanToken;

  // Get contracts
  const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
  const influencerNFT = InfluencerNFT.attach(influencerNFTAddress);
  
  const ReputationManager = await ethers.getContractFactory("ReputationManager");
  const reputationManager = ReputationManager.attach(reputationManagerAddress);
  
  const FanToken = await ethers.getContractFactory("FanToken");
  const fanToken = FanToken.attach(fanTokenAddress);

  // Get signers
  const [deployer, creator1, creator2, creator3, fan1, fan2, fan3] = await ethers.getSigners();

  console.log("Accounts:");
  console.log("Deployer:", deployer.address);
  console.log("Creator1:", creator1.address);
  console.log("Creator2:", creator2.address);
  console.log("Creator3:", creator3.address);
  console.log("Fan1:", fan1.address);
  console.log("Fan2:", fan2.address);
  console.log("Fan3:", fan3.address, "\n");

  // CSV log for visualization
  let csvLog = "timestamp,creator,creatorName,action,points,totalScore,tier\n";

  // Helper function to log interactions
  async function logInteraction(creator, creatorName, action, points) {
    try {
      const profile = await influencerNFT.getCreatorProfile(creator);
      const timestamp = Date.now();
      csvLog += `${timestamp},${creator},${creatorName},${action},${points},${profile.influenceScore},${profile.tier}\n`;
    } catch (error) {
      console.log(`Warning: Could not log interaction for ${creatorName}`);
    }
  }

  // Register creators
  console.log("═══ PHASE 1: Creator Registration ═══\n");
  
  console.log("Registering Creator1 (Gaming)...");
  let tx = await influencerNFT.connect(creator1).registerCreator(
    "GamerPro",
    "Gaming",
    "ipfs://QmExample1/metadata.json"
  );
  await tx.wait();
  await logInteraction(creator1.address, "GamerPro", "registration", 0);
  console.log("✓ GamerPro registered\n");

  console.log("Registering Creator2 (Fashion)...");
  tx = await influencerNFT.connect(creator2).registerCreator(
    "FashionQueen",
    "Fashion",
    "ipfs://QmExample2/metadata.json"
  );
  await tx.wait();
  await logInteraction(creator2.address, "FashionQueen", "registration", 0);
  console.log("✓ FashionQueen registered\n");

  console.log("Registering Creator3 (Tech)...");
  tx = await influencerNFT.connect(creator3).registerCreator(
    "TechGuru",
    "Technology",
    "ipfs://QmExample3/metadata.json"
  );
  await tx.wait();
  await logInteraction(creator3.address, "TechGuru", "registration", 0);
  console.log("✓ TechGuru registered\n");

  // Simulate interactions - Week 1
  console.log("═══ PHASE 2: Week 1 Interactions ═══\n");
  
  // GamerPro gets some likes and shares
  console.log("Week 1: GamerPro gaining traction...");
  for (let i = 0; i < 50; i++) {
    tx = await reputationManager.connect(fan1).likeContent(creator1.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 100)); // Small delay
  }
  await logInteraction(creator1.address, "GamerPro", "likes", 50);
  
  for (let i = 0; i < 10; i++) {
    tx = await reputationManager.connect(fan2).shareContent(creator1.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  await logInteraction(creator1.address, "GamerPro", "shares", 50);
  console.log("✓ GamerPro: 50 likes + 10 shares = 100 points\n");

  // FashionQueen gets comments
  console.log("Week 1: FashionQueen engaging audience...");
  for (let i = 0; i < 30; i++) {
    tx = await reputationManager.connect(fan1).commentOnContent(creator2.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  await logInteraction(creator2.address, "FashionQueen", "comments", 90);
  console.log("✓ FashionQueen: 30 comments = 90 points\n");

  // Week 2 - More intense activity
  console.log("═══ PHASE 3: Week 2 - Growing Popularity ═══\n");
  
  console.log("Week 2: All creators gaining momentum...");
  
  // GamerPro continues growth
  for (let i = 0; i < 100; i++) {
    tx = await reputationManager.connect(fan3).likeContent(creator1.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 50));
  }
  await logInteraction(creator1.address, "GamerPro", "likes", 100);
  
  // Donation to GamerPro
  tx = await reputationManager.connect(fan1).donateToCreator(creator1.address, {
    value: ethers.parseEther("0.01")
  });
  await tx.wait();
  await logInteraction(creator1.address, "GamerPro", "donation", 100000000000000);
  console.log("✓ GamerPro: 100 likes + 0.01 ETH donation\n");

  // FashionQueen viral moment
  for (let i = 0; i < 200; i++) {
    tx = await reputationManager.connect(fan2).likeContent(creator2.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 50));
  }
  await logInteraction(creator2.address, "FashionQueen", "likes", 200);
  
  for (let i = 0; i < 50; i++) {
    tx = await reputationManager.connect(fan3).shareContent(creator2.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 50));
  }
  await logInteraction(creator2.address, "FashionQueen", "shares", 250);
  console.log("✓ FashionQueen: 200 likes + 50 shares = 450 points (VIRAL!)\n");

  // TechGuru steady growth
  for (let i = 0; i < 80; i++) {
    tx = await reputationManager.connect(fan1).likeContent(creator3.address);
    await tx.wait();
    await new Promise(resolve => setTimeout(resolve, 50));
  }
  await logInteraction(creator3.address, "TechGuru", "likes", 80);
  console.log("✓ TechGuru: 80 likes = 80 points\n");

  // Week 3 - FAN Token boost
  console.log("═══ PHASE 4: Week 3 - FAN Token Boosts ═══\n");
  
  // Distribute FAN tokens to fans
  console.log("Distributing FAN tokens to fans...");
  tx = await fanToken.transfer(fan1.address, ethers.parseEther("1000"));
  await tx.wait();
  tx = await fanToken.transfer(fan2.address, ethers.parseEther("1000"));
  await tx.wait();
  tx = await fanToken.transfer(fan3.address, ethers.parseEther("1000"));
  await tx.wait();
  console.log("✓ Each fan received 1000 FAN tokens\n");

  // Fans boost their favorite creators
  console.log("Fans boosting creators with FAN tokens...");
  
  tx = await fanToken.connect(fan1).approve(reputationManagerAddress, ethers.parseEther("500"));
  await tx.wait();
  tx = await reputationManager.connect(fan1).boostWithTokens(creator1.address, ethers.parseEther("500"));
  await tx.wait();
  await logInteraction(creator1.address, "GamerPro", "token_boost", 1000);
  console.log("✓ Fan1 boosted GamerPro with 500 FAN tokens = 1000 points\n");

  tx = await fanToken.connect(fan2).approve(reputationManagerAddress, ethers.parseEther("800"));
  await tx.wait();
  tx = await reputationManager.connect(fan2).boostWithTokens(creator2.address, ethers.parseEther("800"));
  await tx.wait();
  await logInteraction(creator2.address, "FashionQueen", "token_boost", 1600);
  console.log("✓ Fan2 boosted FashionQueen with 800 FAN tokens = 1600 points\n");

  // Final status
  console.log("═══ FINAL CREATOR STANDINGS ═══\n");
  
  const creators = [
    { address: creator1.address, name: "GamerPro" },
    { address: creator2.address, name: "FashionQueen" },
    { address: creator3.address, name: "TechGuru" }
  ];

  for (const creator of creators) {
    const profile = await influencerNFT.getCreatorProfile(creator.address);
    const stats = await reputationManager.getCreatorStats(creator.address);
    
    console.log(`${creator.name}:`);
    console.log(`  Address: ${creator.address}`);
    console.log(`  Influence Score: ${profile.influenceScore}`);
    console.log(`  Tier: ${profile.tier}`);
    console.log(`  Category: ${profile.category}`);
    console.log(`  Stats:`);
    console.log(`    - Likes: ${stats.likes}`);
    console.log(`    - Shares: ${stats.shares}`);
    console.log(`    - Comments: ${stats.comments}`);
    console.log(`    - Donations: ${ethers.formatEther(stats.donations)} ETH`);
    console.log("");
  }

  // Save CSV log
  fs.writeFileSync('./data/influence-growth.csv', csvLog);
  console.log("Influence growth data saved to data/influence-growth.csv");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
