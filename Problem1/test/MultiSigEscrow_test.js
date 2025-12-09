const { expect } = require("chai");

describe("MultiSigEscrow", function () {
  it("should release funds after buyer and seller approval", async function () {
    const [buyer, seller, mediator] = await ethers.getSigners();

    // Deploy contract
    const Escrow = await ethers.getContractFactory("MultiSigEscrow");
    const escrow = await Escrow.deploy(buyer.address, seller.address, mediator.address);
    await escrow.waitForDeployment();

    // 1️⃣ Buyer deposits 1 ETH into the escrow
    await escrow.connect(buyer).deposit({ value: ethers.parseEther("1") });
    expect(await ethers.provider.getBalance(escrow.target)).to.equal(ethers.parseEther("1"));

    // 2️⃣ Buyer and Seller each approve release
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    // 3️⃣ Mediator finalizes release after two approvals
    const before = await ethers.provider.getBalance(seller.address);
    await escrow.connect(mediator).finalizeRelease();
    const after = await ethers.provider.getBalance(seller.address);

    // 4️⃣ Seller balance should increase after release
    expect(after).to.be.gt(before);

    // 5️⃣ Verify escrow status is now "Funds Released"
    const status = await escrow.getEscrowStatus();
    expect(status).to.equal("Funds Released");
  });
});
