const { expect } = require("chai");

describe("TreasuryDAO", function () {
  it("should allow voting and execute transfer when approved", async function () {
    const [admin, voter1, voter2, recipient] = await ethers.getSigners();

    // --- Deploy a mock governance token with simple balanceOf / totalSupply ---
    const Token = await ethers.getContractFactory("GovTokenMock");
    const token = await Token.deploy();
    await token.waitForDeployment();

    // --- Deploy TreasuryDAO linked to the mock token ---
    const DAO = await ethers.getContractFactory("TreasuryDAO");
    const dao = await DAO.deploy(token.target);
    await dao.waitForDeployment();

    // --- Fund DAO contract with Ether so it can execute proposals ---
    await admin.sendTransaction({ to: dao.target, value: ethers.parseEther("5") });

    // --- Create a proposal ---
    await dao.connect(admin).proposeTransfer(recipient.address, ethers.parseEther("1"), "Test transfer");
    expect(await dao.getProposalCount()).to.equal(1);

    // --- Give governance tokens to voters ---
    await token.transfer(voter1.address, 50);
    await token.transfer(voter2.address, 50);

    // --- Both voters vote in favor ---
    await dao.connect(voter1).vote(0, true);
    await dao.connect(voter2).vote(0, true);
    // --- Execute proposal (yesVotes > 50% of total voting power) ---
    const before = await ethers.provider.getBalance(recipient.address);
    await dao.connect(admin).executeTransfer(0);
    const after = await ethers.provider.getBalance(recipient.address);

    // --- Assert that the recipient’s balance increased ---
    expect(after).to.be.gt(before);
  });
});
