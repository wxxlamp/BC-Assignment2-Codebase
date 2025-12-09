const { ethers, run } = require("hardhat");
const fs = require("fs");

async function main() {
    const signers = await ethers.getSigners();
    const deployer = signers[0];
    const user1 = signers[1] || deployer;
    const user2 = signers[2] || deployer;
    const user3 = signers[3] || deployer;

    console.log("Deploying contracts with account:", deployer.address);
    const balance = await ethers.provider.getBalance(deployer.address);
    console.log("Account balance:", ethers.utils.formatEther(balance), "SepETH\n");

    console.log("Deploying GovTokenMock...");
    const GovToken = await ethers.getContractFactory("GovTokenMock");
    const govToken = await GovToken.deploy();
    await govToken.deployed();
    const govAddr = govToken.address;
    console.log("GovTokenMock deployed to:", govAddr, "\n");

    console.log("Deploying EnergyCreditMarket...");
    const Market = await ethers.getContractFactory("EnergyCreditMarket");
    const market = await Market.deploy(ethers.utils.parseEther("0.01"));
    await market.deployed();
    const marketAddr = market.address;
    console.log("EnergyCreditMarket deployed to:", marketAddr, "\n");

    console.log("Deploying MultiSigEscrow...");
    const Escrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await Escrow.deploy(user1.address, user2.address, user3.address);
    await escrow.deployed();
    const escrowAddr = escrow.address;
    console.log("MultiSigEscrow deployed to:", escrowAddr, "\n");

    console.log("Deploying SupplyChainTracker...");
    const SCT = await ethers.getContractFactory("SupplyChainTracker");
    const sct = await SCT.deploy(user1.address, user2.address, user3.address);
    await sct.deployed();
    const sctAddr = sct.address;
    console.log("SupplyChainTracker deployed to:", sctAddr, "\n");

    console.log("Deploying TreasuryDAO...");
    const DAO = await ethers.getContractFactory("TreasuryDAO");
    const dao = await DAO.deploy(govAddr);
    await dao.deployed();
    const daoAddr = dao.address;
    console.log("TreasuryDAO deployed to:", daoAddr, "\n");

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

    await verifyContract("GovTokenMock", govAddr, []);
    await verifyContract("EnergyCreditMarket", marketAddr, [ethers.utils.parseEther("0.01")]);
    await verifyContract("MultiSigEscrow", escrowAddr, [user1.address, user2.address, user3.address]);
    await verifyContract("SupplyChainTracker", sctAddr, [user1.address, user2.address, user3.address]);
    await verifyContract("TreasuryDAO", daoAddr, [govAddr]);

    const output = `
=== Etherscan Verification URLs ===

GovTokenMock:       https://sepolia.etherscan.io/address/${govAddr}#code
EnergyCreditMarket: https://sepolia.etherscan.io/address/${marketAddr}#code
MultiSigEscrow:     https://sepolia.etherscan.io/address/${escrowAddr}#code
SupplyChainTracker: https://sepolia.etherscan.io/address/${sctAddr}#code
TreasuryDAO:        https://sepolia.etherscan.io/address/${daoAddr}#code

--------------------------------------------
Deployer: ${deployer.address}
Network: Sepolia
Generated at: ${new Date().toLocaleString()}
--------------------------------------------
`;
    fs.writeFileSync("etherscan_urls.txt", output.trim() + "\n", "utf-8");
    console.log("Saved etherscan_urls.txt\n");
    console.log(output);
}

main().catch((err) => {
    console.error(err);
    process.exitCode = 1;
});
