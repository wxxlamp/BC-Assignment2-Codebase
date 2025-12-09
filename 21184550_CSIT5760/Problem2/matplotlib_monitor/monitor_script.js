require("dotenv").config();
const { ethers } = require("ethers");
const fs = require("fs");
const csvWriter = require("csv-write-stream");

const RPC_URL = process.env.SEPOLIA_RPC_URL;
const provider = new ethers.JsonRpcProvider(RPC_URL);

const REPBOARD_ADDRESS = "0xD635f9574e32ADE035c47b579dD2CC0c98765a0c";

const ABI = [
  "event InfluenceChanged(address indexed creator, uint256 newScore, string newTier)"
];

const repBoard = new ethers.Contract(REPBOARD_ADDRESS, ABI, provider);

const csvPath = "influence_logs.csv";
const writer = csvWriter({ headers: ["timestamp", "creator", "score", "tier"] });

const fileExists = fs.existsSync(csvPath);
writer.pipe(fs.createWriteStream(csvPath, { flags: fileExists ? "a" : "w" }));

console.log("Listening for InfluenceChanged events on Sepolia...");
console.log("Contract:", REPBOARD_ADDRESS);
console.log("Writing logs to:", csvPath);
console.log("Press Ctrl+C to stop.\n");

repBoard.on("InfluenceChanged", (creator, newScore, newTier, event) => {
  const ts = new Date().toISOString();
  const scoreStr = newScore.toString();

  console.log(`[${ts}] creator=${creator} score=${scoreStr} tier=${newTier}`);

  writer.write({
    timestamp: ts,
    creator: creator,
    score: scoreStr,
    tier: newTier
  });
});
