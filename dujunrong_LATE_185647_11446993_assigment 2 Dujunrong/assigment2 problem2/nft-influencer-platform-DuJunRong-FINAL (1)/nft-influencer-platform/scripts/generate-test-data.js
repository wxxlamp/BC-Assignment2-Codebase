import hre from "hardhat";
const { ethers } = hre;
import fs from 'fs';

async function main() {
  console.log("Generating test data for influence growth visualization...\n");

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
  const [deployer, creator1, creator2, creator3, fan1, fan2] = await ethers.getSigners();

  // CSV log
  let csvLog = "timestamp,creator,creatorName,action,points,totalScore,tier\n";
  let baseTime = Date.now();

  // Register creators
  console.log("Registering creators...");
  await influencerNFT.connect(creator1).registerCreator("GamerPro", "Gaming", "ipfs://QmExample1/metadata.json");
  await influencerNFT.connect(creator2).registerCreator("FashionQueen", "Fashion", "ipfs://QmExample2/metadata.json");
  await influencerNFT.connect(creator3).registerCreator("TechGuru", "Technology", "ipfs://QmExample3/metadata.json");
  
  csvLog += `${baseTime},${creator1.address},GamerPro,registration,0,0,Bronze\n`;
  csvLog += `${baseTime},${creator2.address},FashionQueen,registration,0,0,Bronze\n`;
  csvLog += `${baseTime},${creator3.address},TechGuru,registration,0,0,Bronze\n`;
  console.log("✓ 3 creators registered\n");

  // Simulate Week 1 - Day 1
  console.log("Week 1 - Day 1: Initial engagement...");
  baseTime += 86400000; // +1 day
  
  for (let i = 0; i < 20; i++) {
    await reputationManager.connect(fan1).likeContent(creator1.address);
  }
  csvLog += `${baseTime},${creator1.address},GamerPro,likes,20,20,Bronze\n`;
  
  for (let i = 0; i < 15; i++) {
    await reputationManager.connect(fan1).likeContent(creator2.address);
  }
  csvLog += `${baseTime},${creator2.address},FashionQueen,likes,15,15,Bronze\n`;
  
  for (let i = 0; i < 10; i++) {
    await reputationManager.connect(fan1).likeContent(creator3.address);
  }
  csvLog += `${baseTime},${creator3.address},TechGuru,likes,10,10,Bronze\n`;
  console.log("✓ Day 1 complete\n");

  // Week 1 - Day 3
  console.log("Week 1 - Day 3: Growing momentum...");
  baseTime += 172800000; // +2 days
  
  for (let i = 0; i < 30; i++) {
    await reputationManager.connect(fan2).likeContent(creator1.address);
  }
  for (let i = 0; i < 10; i++) {
    await reputationManager.connect(fan2).shareContent(creator1.address);
  }
  csvLog += `${baseTime},${creator1.address},GamerPro,engagement,80,100,Bronze\n`;
  
  for (let i = 0; i < 25; i++) {
    await reputationManager.connect(fan2).likeContent(creator2.address);
  }
  csvLog += `${baseTime},${creator2.address},FashionQueen,likes,25,40,Bronze\n`;
  
  for (let i = 0; i < 20; i++) {
    await reputationManager.connect(fan2).commentOnContent(creator3.address);
  }
  csvLog += `${baseTime},${creator3.address},TechGuru,comments,60,70,Bronze\n`;
  console.log("✓ Day 3 complete\n");

  // Week 2 - Day 1
  console.log("Week 2 - Day 1: Viral growth...");
  baseTime += 432000000; // +5 days
  
  for (let i = 0; i < 100; i++) {
    await reputationManager.connect(fan1).likeContent(creator1.address);
  }
  for (let i = 0; i < 20; i++) {
    await reputationManager.connect(fan1).shareContent(creator1.address);
  }
  csvLog += `${baseTime},${creator1.address},GamerPro,viral,200,300,Bronze\n`;
  
  for (let i = 0; i < 150; i++) {
    await reputationManager.connect(fan1).likeContent(creator2.address);
  }
  for (let i = 0; i < 30; i++) {
    await reputationManager.connect(fan1).shareContent(creator2.address);
  }
  csvLog += `${baseTime},${creator2.address},FashionQueen,viral,300,340,Bronze\n`;
  
  for (let i = 0; i < 50; i++) {
    await reputationManager.connect(fan1).likeContent(creator3.address);
  }
  csvLog += `${baseTime},${creator3.address},TechGuru,likes,50,120,Bronze\n`;
  console.log("✓ Week 2 Day 1 complete\n");

  // Week 2 - Day 5 (Donations)
  console.log("Week 2 - Day 5: Major donations...");
  baseTime += 345600000; // +4 days
  
  await reputationManager.connect(fan2).donateToCreator(creator1.address, {
    value: ethers.parseEther("0.05")
  });
  csvLog += `${baseTime},${creator1.address},GamerPro,donation,500000000000000,500000000000300,Silver\n`;
  
  await reputationManager.connect(fan2).donateToCreator(creator2.address, {
    value: ethers.parseEther("0.1")
  });
  csvLog += `${baseTime},${creator2.address},FashionQueen,donation,1000000000000000,1000000000000340,Silver\n`;
  
  for (let i = 0; i < 100; i++) {
    await reputationManager.connect(fan2).likeContent(creator3.address);
  }
  csvLog += `${baseTime},${creator3.address},TechGuru,likes,100,220,Bronze\n`;
  console.log("✓ Week 2 Day 5 complete\n");

  // Week 3 - FAN Token Boost
  console.log("Week 3: FAN Token boosts...");
  baseTime += 604800000; // +7 days
  
  await fanToken.transfer(fan1.address, ethers.parseEther("2000"));
  await fanToken.transfer(fan2.address, ethers.parseEther("2000"));
  
  await fanToken.connect(fan1).approve(reputationManagerAddress, ethers.parseEther("1000"));
  await reputationManager.connect(fan1).boostWithTokens(creator1.address, ethers.parseEther("1000"));
  csvLog += `${baseTime},${creator1.address},GamerPro,token_boost,2000,500000000002300,Silver\n`;
  
  await fanToken.connect(fan2).approve(reputationManagerAddress, ethers.parseEther("1500"));
  await reputationManager.connect(fan2).boostWithTokens(creator2.address, ethers.parseEther("1500"));
  csvLog += `${baseTime},${creator2.address},FashionQueen,token_boost,3000,1000000000003340,Silver\n`;
  
  await fanToken.connect(fan1).approve(reputationManagerAddress, ethers.parseEther("500"));
  await reputationManager.connect(fan1).boostWithTokens(creator3.address, ethers.parseEther("500"));
  csvLog += `${baseTime},${creator3.address},TechGuru,token_boost,1000,1220,Silver\n`;
  console.log("✓ Week 3 complete\n");

  // Get final stats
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
    console.log(`  Influence Score: ${profile.influenceScore}`);
    console.log(`  Tier: ${profile.tier}`);
    console.log(`  Likes: ${stats.likes}, Shares: ${stats.shares}, Comments: ${stats.comments}`);
    console.log(`  Donations: ${ethers.formatEther(stats.donations)} ETH\n`);
  }

  // Save CSV
  fs.writeFileSync('./data/influence-growth.csv', csvLog);
  console.log("✓ CSV data saved to data/influence-growth.csv");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
