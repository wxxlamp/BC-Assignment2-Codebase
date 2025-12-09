const { ethers, run } = require("hardhat");
const fs = require("fs");

async function main() {
    const [deployer] = await ethers.getSigners();
    console.log("Deploying contracts with account:", deployer.address);
    const balance = await ethers.provider.getBalance(deployer.address);
    console.log("Account balance:", ethers.utils.formatEther(balance), "SepETH\n");

    // === Deploy FanToken ===
    console.log("Deploying FanToken...");
    const FanToken = await ethers.getContractFactory("FanToken");
    const fanToken = await FanToken.deploy();
    await fanToken.deployed();
    const fanAddr = fanToken.address;
    console.log("FanToken deployed to:", fanAddr, "\n");

    // === Deploy InfluencerNFT ===
    console.log("Deploying InfluencerNFT...");
    const InfluencerNFT = await ethers.getContractFactory("InfluencerNFT");
    const nft = await InfluencerNFT.deploy();
    await nft.deployed();
    const nftAddr = nft.address;
    console.log("InfluencerNFT deployed to:", nftAddr, "\n");

    // === Deploy ReputationManager ===
    console.log("Deploying ReputationManager...");
    const ReputationManager = await ethers.getContractFactory("ReputationManager");
    const manager = await ReputationManager.deploy(nftAddr);
    await manager.deployed();
    const managerAddr = manager.address;
    console.log("ReputationManager deployed to:", managerAddr, "\n");

    console.log("All contracts deployed successfully!");
    console.log("Waiting 60 seconds before verification...");
    await new Promise((r) => setTimeout(r, 60000));

    console.log("\nStarting Etherscan verification...\n");

    async function verifyContract(name, address, args) {
        try {
            await run("verify:verify", { address, constructorArguments: args });
            console.log(`${name} verified!`);
        } catch (e) {
            console.log(`${name} verify skipped:`, e.message);
        }
    }

    // === Verify Contracts ===
    await verifyContract("FanToken", fanAddr, []);
    await verifyContract("InfluencerNFT", nftAddr, []);
    await verifyContract("ReputationManager", managerAddr, [nftAddr]);

    // === Write output to file ===
    const output = `
=== Problem2: Deployed Contract Addresses (Sepolia) ===

FanToken:           https://sepolia.etherscan.io/address/${fanAddr}#code
InfluencerNFT:      https://sepolia.etherscan.io/address/${nftAddr}#code
ReputationManager:  https://sepolia.etherscan.io/address/${managerAddr}#code

--------------------------------------------
Deployer: ${deployer.address}
Network: Sepolia
Generated at: ${new Date().toLocaleString()}
--------------------------------------------
`;

    fs.writeFileSync("etherscan_urls_problem2.txt", output.trim() + "\n", "utf-8");
    console.log("Saved etherscan_urls_problem2.txt\n");
    console.log(output);
}

// === Run script ===
main().catch((err) => {
    console.error(err);
    process.exitCode = 1;
});
