// test/DAOTreasury.test.js
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DAOTreasury", function () {
    let DAOTreasury, daoTreasury;
    let VotingToken, votingToken;
    let owner, proposer, voter1, voter2, recipient;

    beforeEach(async function () {
        [owner, proposer, voter1, voter2, recipient] = await ethers.getSigners();

        // Deploy mock ERC20 voting token
        const Token = await ethers.getContractFactory("ERC20Mock");
        votingToken = await Token.deploy("VotingToken", "VTK", owner.address, ethers.parseEther("10000"));
        await votingToken.waitForDeployment();

        // Deploy DAO treasury
        DAOTreasury = await ethers.getContractFactory("DAOTreasury");
        daoTreasury = await DAOTreasury.deploy(votingToken.target);
        await daoTreasury.waitForDeployment();

        // Distribute tokens for voting
        await votingToken.transfer(proposer.address, ethers.parseEther("100")); // proposer: 100
        await votingToken.transfer(voter1.address, ethers.parseEther("300"));   // voter1: 300
        await votingToken.transfer(voter2.address, ethers.parseEther("200"));   // voter2: 200

        // Fund the treasury with ETH
        await owner.sendTransaction({
            to: daoTreasury.target,
            value: ethers.parseEther("10") // 10 ETH
        });
    });

    it("Should deploy correctly and set voting token", async function () {
        expect(await daoTreasury.votingToken()).to.equal(votingToken.target);
    });

    it("Should allow proposal creation with valid parameters", async function () {
        await votingToken.connect(proposer).approve(daoTreasury.target, ethers.MaxUint256);
        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("1"),
            "Fund community event"
        );
        const receipt = await tx.wait();
        const proposalId = receipt.logs[0].args.proposalId;

        const proposal = await daoTreasury.getProposal(proposalId);
        expect(proposal.to).to.equal(recipient.address);
        expect(proposal.amount).to.equal(ethers.parseEther("1"));
        expect(proposal.status).to.equal(0); // PENDING
    });

    it("Should reject proposal with zero recipient", async function () {
        await expect(
            daoTreasury.connect(proposer).proposeTransfer(
                ethers.ZeroAddress,
                ethers.parseEther("1"),
                "Invalid"
            )
        ).to.be.revertedWith("Recipient address cannot be zero");
    });

    it("Should reject proposal with zero amount", async function () {
        await expect(
            daoTreasury.connect(proposer).proposeTransfer(
                recipient.address,
                0,
                "Zero amount"
            )
        ).to.be.revertedWith("Proposal amount must be greater than zero");
    });

    // ┌──────────────────────────────────────────────────────┐
    // │ CRITICAL TEST: Reject non-token holder               │
    // │                                                      │
    // │ INITIAL VERSION (FLAWED):                            │
    // │   We mistakenly used `voter2` as "non-holder",       │
    // │   but voter2 had 200 tokens → test passed falsely.   │
    // │                                                      │
    // │ CORRECTED VERSION:                                   │
    // │   Use a fresh wallet with zero tokens.               │
    // │   This caused test to FAIL until we added the        │
    // │   `require(balance > 0)` check in the contract.      │
    // └──────────────────────────────────────────────────────┘
    it("Should reject proposal from non-token holder", async function () {
        // Create a truly isolated wallet with no tokens and no history
        const nonHolderWallet = ethers.Wallet.createRandom();
        const nonHolder = nonHolderWallet.connect(ethers.provider);

        // Fund it with ETH only (no voting tokens)
        await owner.sendTransaction({
            to: nonHolder.address,
            value: ethers.parseEther("1")
        });

        // Attempt to propose — should revert
        await expect(
            daoTreasury.connect(nonHolder).proposeTransfer(
                owner.address,
                ethers.parseEther("1"),
                "Proposal by non-holder"
            )
        ).to.be.revertedWith("Proposer must hold voting tokens");
    });

    it("Should fail to propose if treasury balance insufficient", async function () {
        // Treasury has 10 ETH; try to propose 20 ETH
        await expect(
            daoTreasury.connect(proposer).proposeTransfer(
                recipient.address,
                ethers.parseEther("20"),
                "Too much"
            )
        ).to.be.revertedWith("Treasury balance insufficient for proposal");
    });

    it("Should allow voting and track votes correctly", async function () {
        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("1"),
            "Test vote"
        );
        const proposalId = (await tx.wait()).logs[0].args.proposalId;

        await votingToken.connect(voter1).approve(daoTreasury.target, ethers.MaxUint256);
        await daoTreasury.connect(voter1).vote(proposalId, true); // 300 yes

        await votingToken.connect(voter2).approve(daoTreasury.target, ethers.MaxUint256);
        await daoTreasury.connect(voter2).vote(proposalId, false); // 200 no

        const proposal = await daoTreasury.getProposal(proposalId);
        expect(proposal.yesVotes).to.equal(ethers.parseEther("300"));
        expect(proposal.noVotes).to.equal(ethers.parseEther("200"));
    });

    it("Should prevent double voting", async function () {
        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("1"),
            "Double vote test"
        );
        const proposalId = (await tx.wait()).logs[0].args.proposalId;

        await daoTreasury.connect(voter1).vote(proposalId, true);
        await expect(
            daoTreasury.connect(voter1).vote(proposalId, false)
        ).to.be.revertedWith("You have already voted for this proposal");
    });

    it("Should execute transfer when proposal passes (>50% yes)", async function () {
        const initialBalance = await ethers.provider.getBalance(recipient.address);

        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("2"),
            "Execute passing proposal"
        );
        const proposalId = (await tx.wait()).logs[0].args.proposalId;

        // voter1 (300) alone gives 300/500 = 60% > 50%
        await daoTreasury.connect(voter1).vote(proposalId, true);

        await daoTreasury.executeTransfer(proposalId);

        const finalBalance = await ethers.provider.getBalance(recipient.address);
        expect(finalBalance - initialBalance).to.equal(ethers.parseEther("2"));
    });

    it("Should not execute if proposal fails (≤50% yes)", async function () {
        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("1"),
            "Failing proposal"
        );
        const proposalId = (await tx.wait()).logs[0].args.proposalId;

        // voter1: no (300), voter2: yes (200) → 200/500 = 40% < 50%
        await daoTreasury.connect(voter1).vote(proposalId, false);
        await daoTreasury.connect(voter2).vote(proposalId, true);

        await expect(daoTreasury.executeTransfer(proposalId))
            .to.be.revertedWith("Proposal did not pass the threshold");
    });

    it("Should accept ETH via receive()", async function () {
        const prevBalance = await ethers.provider.getBalance(daoTreasury.target);
        await owner.sendTransaction({
            to: daoTreasury.target,
            value: ethers.parseEther("1")
        });
        const newBalance = await ethers.provider.getBalance(daoTreasury.target);
        expect(newBalance).to.equal(prevBalance + ethers.parseEther("1"));
    });

    // ┌──────────────────────────────────────────────────────┐
    // │ NEW: Prevent re-execution of executed proposals      │
    // └──────────────────────────────────────────────────────┘
    it("Should prevent re-execution of an already executed proposal", async function () {
        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("1"),
            "Execute once"
        );
        const proposalId = (await tx.wait()).logs[0].args.proposalId;

        await daoTreasury.connect(voter1).vote(proposalId, true); // passes
        await daoTreasury.executeTransfer(proposalId);

        // Second execution must fail
        await expect(daoTreasury.executeTransfer(proposalId))
            .to.be.revertedWith("Proposal is not pending");
    });

    // ┌──────────────────────────────────────────────────────┐
    // │ NEW: Demonstrate current design allows vote weight   │
    // │ manipulation (voting then transferring tokens).      │
    // │ This is not a bug per se, but a known limitation.    │
    // └──────────────────────────────────────────────────────┘
    it("Demonstrates voting power is based on balance at vote time (not snapshot)", async function () {
        const tx = await daoTreasury.connect(proposer).proposeTransfer(
            recipient.address,
            ethers.parseEther("1"),
            "Vote then transfer"
        );
        const proposalId = (await tx.wait()).logs[0].args.proposalId;

        // Vote while holding 100 tokens
        await daoTreasury.connect(proposer).vote(proposalId, true);

        // Immediately transfer all tokens away
        await votingToken.connect(proposer).transfer(owner.address, ethers.parseEther("100"));

        // The vote should still count as 100
        const proposal = await daoTreasury.getProposal(proposalId);
        expect(proposal.yesVotes).to.equal(ethers.parseEther("100"));

        // Note: In a production DAO, this could be exploited via flash loans.
        // Future improvement: integrate OpenZeppelin's Votes for snapshots.
    });
});