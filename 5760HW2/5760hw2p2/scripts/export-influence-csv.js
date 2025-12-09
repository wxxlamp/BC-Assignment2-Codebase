const fs = require("fs");
const path = require("path");
const hre = require("hardhat");

// ====== 改成你自己的 ReputationManager 地址 ======
const REP_ADDR = "0x7a23835aF4a379f15bf7Ef97008D18da7EF24a81";

// 输出 CSV 文件
const OUT_CSV = path.join(__dirname, "..", "influence_logs.csv");

async function main() {
  const rep = await hre.ethers.getContractAt("ReputationManager", REP_ADDR);

  // 事件过滤器：InfluenceUpdated(creator, newScore, tier, action)
  const filter = rep.filters.InfluenceUpdated();

  // 从第 0 块开始拉；如果链上数据太多，可以调成部署块号
  const events = await rep.queryFilter(filter, 0, "latest");

  if (events.length === 0) {
    console.log("No InfluenceUpdated events found.");
    return;
  }

  // CSV header
  let csv = "blockNumber,txHash,creator,newScore,tier,action\n";

  for (const ev of events) {
    const { blockNumber, transactionHash, args } = ev;
    const creator = args.creator;
    const newScore = args.newScore.toString();
    const tierEnum = args.tier; // 0/1/2
    const action = args.action;

    // enum -> string
    let tier = "Bronze";
    if (tierEnum === 1n) tier = "Silver";
    if (tierEnum === 2n) tier = "Gold";

    csv += `${blockNumber},${transactionHash},${creator},${newScore},${tier},${action}\n`;
  }

  fs.writeFileSync(OUT_CSV, csv, "utf-8");
  console.log(`CSV written to: ${OUT_CSV}`);
  console.log(`Total events: ${events.length}`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
