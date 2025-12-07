const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Integration sanity", function () {
  it("SupplyChain + Escrow basic flow doesn't conflict", async () => {
    const [m, d, r, buyer, seller, mediator] = await ethers.getSigners();

    const SCT = await ethers.getContractFactory("SupplyChainTracker");
    const sct = await SCT.deploy(m.address, d.address, r.address);
    await sct.waitForDeployment();

    const Escrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await Escrow.deploy(buyer.address, seller.address, mediator.address);
    await escrow.waitForDeployment();

    await sct.connect(m).updateStatus("Created");
    await escrow.connect(buyer).deposit({ value: 1000 });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(mediator).approveRelease();
    await escrow.finalizeRelease();

    expect((await sct.getHistory()).length).to.equal(1);
    expect(await escrow.released()).to.equal(true);
  });
});
