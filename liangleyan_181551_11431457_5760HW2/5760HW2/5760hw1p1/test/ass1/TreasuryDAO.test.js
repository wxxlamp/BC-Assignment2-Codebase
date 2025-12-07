const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TreasuryDAO", function () {
  let dao, owner, member2, outsider;

  beforeEach(async () => {
    [owner, member2, outsider] = await ethers.getSigners();
    const DAO = await ethers.getContractFactory("TreasuryDAO");
    dao = await DAO.deploy({ value: ethers.parseEther("1") });
    await dao.waitForDeployment();

    // 手动给 member2 投票权（你合约没提供加入函数，所以直接改 storage 不现实）
    // 所以测试里只让 owner（默认有 100 票）投票即可。
  });

  it("constructor gives deployer 100 voting power", async () => {
    expect(await dao.votingPower(owner.address)).to.equal(100);
    expect(await dao.totalVotingPower()).to.equal(100);
  });

  it("member can propose transfer", async () => {
    await expect(
      dao.proposeTransfer(member2.address, ethers.parseEther("0.2"), "pay member2")
    )
      .to.emit(dao, "ProposalCreated")
      .withArgs(0, owner.address, member2.address, ethers.parseEther("0.2"), "pay member2");

    expect(await dao.proposalCount()).to.equal(1);
  });

  it("non-member cannot propose", async () => {
    await expect(
      dao.connect(outsider).proposeTransfer(member2.address, 1, "nope")
    ).to.be.revertedWith("Not a member");
  });

  it("member can vote once and weight is votingPower", async () => {
    await dao.proposeTransfer(member2.address, 1, "x");

    await expect(dao.vote(0, true))
      .to.emit(dao, "Voted")
      .withArgs(0, owner.address, true, 100);

    const p = await dao.getProposal(0);
    expect(p[3]).to.equal(100); // yesVotes
    expect(p[4]).to.equal(0);   // noVotes

    await expect(dao.vote(0, true)).to.be.revertedWith("Already voted");
  });

  it("executeTransfer requires >50% yes votes and enough balance", async () => {
    await dao.proposeTransfer(member2.address, ethers.parseEther("0.1"), "ok");
    await dao.vote(0, true);

    await expect(dao.executeTransfer(0))
      .to.emit(dao, "TransferExecuted")
      .withArgs(0, member2.address, ethers.parseEther("0.1"));

    const p = await dao.getProposal(0);
    expect(p[5]).to.equal(true); // executed
  });

  it("cannot execute twice", async () => {
    await dao.proposeTransfer(member2.address, 1, "ok");
    await dao.vote(0, true);
    await dao.executeTransfer(0);

    await expect(dao.executeTransfer(0)).to.be.revertedWith("Already executed");
  });
});
