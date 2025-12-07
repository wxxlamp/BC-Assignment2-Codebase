const {
  loadFixture,
} = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { expect } = require("chai");

describe("TreasuryDAO - Q3", function () {
  // fixture
  async function deployDaoFixture() {
    const [admin, member1, member2, nonMember, recipient] =
      await ethers.getSigners();

    const DAO = await ethers.getContractFactory("TreasuryDAO");
    const dao = await DAO.deploy();

    return { dao, admin, member1, member2, nonMember, recipient };
  }

  // fixture
  async function deployDaoWithFundsFixture() {
    const base = await deployDaoFixture();
    const { dao, admin } = base;

    const deposit = ethers.parseEther("10");
    await admin.sendTransaction({
      to: await dao.getAddress(),
      value: deposit,
    });

    return { ...base, deposit };
  }

  // ------------------------------------------------------------------------
  // Deployment
  // ------------------------------------------------------------------------
  describe("Deployment", function () {
    it("should set admin and initial voting power correctly", async function () {
      const { dao, admin } = await loadFixture(deployDaoFixture);

      expect(await dao.admin()).to.equal(admin.address);

      const adminPower = await dao.votingPower(admin.address);
      const totalPower = await dao.totalVotingPower();

      expect(adminPower).to.equal(100n);
      expect(totalPower).to.equal(100n);
    });
  });

  // ------------------------------------------------------------------------
  // setVotingPower
  // ------------------------------------------------------------------------
  describe("Voting power management", function () {
    it("should allow only admin to set voting power", async function () {
      const { dao, member1, nonMember } = await loadFixture(deployDaoFixture);

      await expect(
        dao.connect(nonMember).setVotingPower(member1.address, 50n)
      ).to.be.revertedWith("Not admin");

      await dao.setVotingPower(member1.address, 50n);
      expect(await dao.votingPower(member1.address)).to.equal(50n);
    });

    it("should reject zero address", async function () {
      const { dao } = await loadFixture(deployDaoFixture);

      await expect(
        dao.setVotingPower(ethers.ZeroAddress, 10n)
      ).to.be.revertedWith("Zero address not allowed");
    });

    it("should correctly update totalVotingPower when increasing", async function () {
      const { dao, member1 } = await loadFixture(deployDaoFixture);

      const beforeTotal = await dao.totalVotingPower(); // 100

      await dao.setVotingPower(member1.address, 30n);

      const afterTotal = await dao.totalVotingPower();
      const m1Power = await dao.votingPower(member1.address);

      expect(m1Power).to.equal(30n);
      expect(afterTotal).to.equal(beforeTotal + 30n);
    });

    it("should correctly update totalVotingPower when decreasing", async function () {
      const { dao, admin } = await loadFixture(deployDaoFixture);

      const beforeTotal = await dao.totalVotingPower(); // 100

      await dao.setVotingPower(admin.address, 40n);

      const afterTotal = await dao.totalVotingPower();
      const adminPower = await dao.votingPower(admin.address);

      expect(adminPower).to.equal(40n);
      expect(afterTotal).to.equal(beforeTotal - 60n);
    });
  });

  // ------------------------------------------------------------------------
  // proposeTransfer
  // ------------------------------------------------------------------------
  describe("Proposals", function () {
    it("should allow only members (power > 0) to propose transfer", async function () {
      const { dao, member1, nonMember, recipient } =
        await loadFixture(deployDaoFixture);

      await expect(
        dao
          .connect(nonMember)
          .proposeTransfer(recipient.address, 1n, "invalid")
      ).to.be.revertedWith("Not a member");

      await dao.setVotingPower(member1.address, 10n);

      await expect(
        dao
          .connect(member1)
          .proposeTransfer(recipient.address, 1n, "valid")
      ).to.emit(dao, "ProposalCreated");
    });

    it("should reject invalid recipient and zero amount", async function () {
      const { dao, admin } = await loadFixture(deployDaoFixture);

      await expect(
        dao
          .connect(admin)
          .proposeTransfer(ethers.ZeroAddress, 1n, "no recipient")
      ).to.be.revertedWith("Invalid recipient");

      await expect(
        dao
          .connect(admin)
          .proposeTransfer(
            "0x0000000000000000000000000000000000000001",
            0n,
            "zero"
          )
      ).to.be.revertedWith("Amount must be > 0");
    });

    it("should store proposal data correctly and increment proposalCount", async function () {
      const { dao, admin, recipient } = await loadFixture(deployDaoFixture);

      const beforeCount = await dao.proposalCount();

      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, 123n, "test proposal");

      const afterCount = await dao.proposalCount();
      expect(afterCount).to.equal(beforeCount + 1n);

      const proposalId = beforeCount;
      const [
        to,
        amount,
        description,
        yesVotes,
        noVotes,
        executed,
        createdAt,
      ] = await dao.getProposal(proposalId);

      expect(to).to.equal(recipient.address);
      expect(amount).to.equal(123n);
      expect(description).to.equal("test proposal");
      expect(yesVotes).to.equal(0n);
      expect(noVotes).to.equal(0n);
      expect(executed).to.equal(false);
      expect(createdAt).to.be.gt(0n);
    });

    it("should revert on invalid proposal id when reading proposal", async function () {
      const { dao } = await loadFixture(deployDaoFixture);

      await expect(dao.getProposal(0)).to.be.revertedWith(
        "Invalid proposal id"
      );
    });
  });

  // ------------------------------------------------------------------------
  // vote
  // ------------------------------------------------------------------------
  describe("Voting", function () {
    async function deployWithProposalFixture() {
      const base = await deployDaoFixture();
      const { dao, admin, member1 } = base;

      //  member1 50 voting power
      await dao.setVotingPower(member1.address, 50n);

      await dao
        .connect(admin)
        .proposeTransfer(
          "0x0000000000000000000000000000000000000011",
          100n,
          "P0"
        );

      return base;
    }

    it("should revert when voting on invalid proposal id", async function () {
      const { dao, admin } = await loadFixture(deployDaoFixture);

      await expect(dao.connect(admin).vote(0, true)).to.be.revertedWith(
        "Invalid proposal id"
      );
    });

    it("should reject vote if no voting power", async function () {
      const { dao, nonMember } = await loadFixture(deployWithProposalFixture);

      await expect(
        dao.connect(nonMember).vote(0, true)
      ).to.be.revertedWith("No voting power");
    });

    it("should reject double voting by same voter", async function () {
      const { dao, admin } = await loadFixture(deployWithProposalFixture);

      await dao.connect(admin).vote(0, true);

      await expect(dao.connect(admin).vote(0, true)).to.be.revertedWith(
        "Already voted"
      );
    });

    it("should not allow voting on executed proposal", async function () {
      const { dao, admin, member1, recipient } =
        await loadFixture(deployDaoWithFundsFixture);

      await dao.setVotingPower(member1.address, 50n);

      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, ethers.parseEther("1"), "P0");

      await dao.connect(admin).vote(0, true);

      await dao.connect(admin).executeTransfer(0);

      await expect(dao.connect(member1).vote(0, true)).to.be.revertedWith(
        "Proposal already executed"
      );
    });


    it("should add weights to yesVotes / noVotes correctly", async function () {
      const { dao, admin, member1, member2 } = await loadFixture(
        deployDaoFixture
      );

      //  voting power
      await dao.setVotingPower(member1.address, 60n); // admin 100, member1 60, member2 40
      await dao.setVotingPower(member2.address, 40n);

      // admin  id=0
      await dao
        .connect(admin)
        .proposeTransfer(
          "0x0000000000000000000000000000000000000011",
          1n,
          "P0"
        );

      // admin yes, member1 yes, member2 no
      await dao.connect(admin).vote(0, true);
      await dao.connect(member1).vote(0, true);
      await dao.connect(member2).vote(0, false);

      const [, , , yesVotes, noVotes] = await dao.getProposal(0);

      expect(yesVotes).to.equal(100n + 60n);
      expect(noVotes).to.equal(40n);
    });
  });

  // ------------------------------------------------------------------------
  // executeTransfer
  // ------------------------------------------------------------------------
  describe("Execute transfer", function () {
    it("should reject invalid proposal id", async function () {
      const { dao } = await loadFixture(deployDaoFixture);

      await expect(dao.executeTransfer(0)).to.be.revertedWith(
        "Invalid proposal id"
      );
    });

    it("should reject if already executed", async function () {
      const { dao, admin, recipient } =
        await loadFixture(deployDaoWithFundsFixture);

      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, 1n, "P0");

      await dao.connect(admin).vote(0, true);
      await dao.executeTransfer(0);

      await expect(dao.executeTransfer(0)).to.be.revertedWith(
        "Already executed"
      );
    });

    it("should reject if no total voting power", async function () {
      const { dao, admin, recipient } =
        await loadFixture(deployDaoWithFundsFixture);

      //  voting power
      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, 1n, "P0");

      // admin  yes
      await dao.connect(admin).vote(0, true);

      //  admin  voting power  → totalVotingPower = 0
      await dao.setVotingPower(admin.address, 0n);

      //  totalVotingPower == 0
      await expect(dao.executeTransfer(0)).to.be.revertedWith(
        "No voting power defined"
      );
    });


    it("should reject if yes votes not > 50% of total power", async function () {
      const { dao, admin, member1, recipient } =
        await loadFixture(deployDaoWithFundsFixture);

      // admin  40, member1 60， 100
      await dao.setVotingPower(admin.address, 40n);
      await dao.setVotingPower(member1.address, 60n);

      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, 1n, "P0");

      await dao.connect(admin).vote(0, true);

      await expect(dao.executeTransfer(0)).to.be.revertedWith(
        "Not enough yes votes"
      );
    });

    it("should reject if treasury balance is insufficient", async function () {
      const { dao, admin, recipient } = await loadFixture(deployDaoFixture);

      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, 100n, "P0");

      await dao.connect(admin).vote(0, true);

      await expect(dao.executeTransfer(0)).to.be.revertedWith(
        "Insufficient treasury"
      );
    });

    it("should transfer funds on successful majority approval and emit event", async function () {
      const { dao, admin, recipient, deposit } =
        await loadFixture(deployDaoWithFundsFixture);

      const amount = ethers.parseEther("3");

      //  id=0
      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, amount, "Fund recipient");

      await dao.connect(admin).vote(0, true);

      const beforeDaoBalance = await dao.getTreasuryBalance();
      const beforeRecipientBalance = await ethers.provider.getBalance(
        recipient.address
      );

      await expect(dao.executeTransfer(0))
        .to.emit(dao, "TransferExecuted")
        .withArgs(0, recipient.address, amount);

      const afterDaoBalance = await dao.getTreasuryBalance();
      const afterRecipientBalance = await ethers.provider.getBalance(
        recipient.address
      );

      expect(beforeDaoBalance).to.equal(deposit);
      expect(afterDaoBalance).to.equal(deposit - amount);
      expect(afterRecipientBalance).to.equal(beforeRecipientBalance + amount);
    });
  });

  // ------------------------------------------------------------------------
  // Funding & view helpers
  // ------------------------------------------------------------------------
  describe("Funding & views", function () {
    it("should accept ether and emit FundsReceived", async function () {
      const { dao, admin } = await loadFixture(deployDaoFixture);

      const value = ethers.parseEther("1");

      await expect(
        admin.sendTransaction({
          to: await dao.getAddress(),
          value,
        })
      )
        .to.emit(dao, "FundsReceived")
        .withArgs(admin.address, value);

      const balance = await dao.getTreasuryBalance();
      expect(balance).to.equal(value);
    });

    it("should still execute a proposal once majority has been reached even if admin later changes voting power (expected behavior)", async function () {
      const { dao, admin, member1, recipient, deposit } =
        await loadFixture(deployDaoWithFundsFixture);

      expect(await dao.totalVotingPower()).to.equal(100n);

      const amount = ethers.parseEther("1");

      await dao
        .connect(admin)
        .proposeTransfer(recipient.address, amount, "P0");

      await dao.connect(admin).vote(0, true);

      await dao.setVotingPower(member1.address, 200n);
      expect(await dao.totalVotingPower()).to.equal(300n);

      await expect(dao.executeTransfer(0))
        .to.emit(dao, "TransferExecuted")
        .withArgs(0, recipient.address, amount);
    });




    it("getTreasuryBalance should match address(this).balance", async function () {
      const { dao, admin } = await loadFixture(deployDaoFixture);

      const value = ethers.parseEther("0.5");
      await admin.sendTransaction({
        to: await dao.getAddress(),
        value,
      });

      const viewBalance = await dao.getTreasuryBalance();
      const rawBalance = await ethers.provider.getBalance(
        await dao.getAddress()
      );

      expect(viewBalance).to.equal(rawBalance);
    });
  });
});
