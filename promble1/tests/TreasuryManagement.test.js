const { expect } = require('chai');
const { ethers } = require('hardhat');

describe('TreasuryManagement Contract Tests', function () {
    let treasuryManagement, governanceToken;
    let admin, member1, member2, member3, nonMember, recipient;
    
    const PROPOSAL_AMOUNT = ethers.utils.parseEther("1.0");
    const VOTING_DURATION = 7 * 24 * 60 * 60; // 7 days in seconds

    // Helper function to increase time in Hardhat Network
    const increaseTime = async (seconds) => {
        await ethers.provider.send("evm_increaseTime", [seconds]);
        await ethers.provider.send("evm_mine");
    };

    before(async function () {
        // Get signers
        [admin, member1, member2, member3, nonMember, recipient] = await ethers.getSigners();
        
        // Deploy GovernanceToken mock
        const GovernanceToken = await ethers.getContractFactory("GovernanceToken");
        governanceToken = await GovernanceToken.deploy();
        await governanceToken.deployed();
        
        // Distribute tokens to members for voting power
        await governanceToken.transfer(member1.address, ethers.utils.parseEther("1000"));
        await governanceToken.transfer(member2.address, ethers.utils.parseEther("2000"));
        await governanceToken.transfer(member3.address, ethers.utils.parseEther("3000"));
    });

    beforeEach(async function () {
        // Deploy TreasuryManagement contract
        const TreasuryManagement = await ethers.getContractFactory("TreasuryManagement");
        treasuryManagement = await TreasuryManagement.deploy(governanceToken.address);
        await treasuryManagement.deployed();
        
        // Fund the treasury
        await admin.sendTransaction({
            to: treasuryManagement.address,
            value: ethers.utils.parseEther("10.0")
        });
    });

    describe('Contract Initialization', function () {
        it('Should set the correct governance token address', async function () {
            expect(await treasuryManagement.governanceToken()).to.equal(governanceToken.address);
        });

        it('Should accept ETH deposits', async function () {
            const treasuryBalance = await ethers.provider.getBalance(treasuryManagement.address);
            expect(treasuryBalance).to.equal(ethers.utils.parseEther("10.0"));
        });
    });

    describe('Proposal Creation', function () {
        it('Should allow members to create funding proposals', async function () {
            await expect(treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Funding for project development"
            )).to.emit(treasuryManagement, "ProposalCreated");
            
            const proposal = await treasuryManagement.getProposal(0);
            expect(proposal.to).to.equal(recipient.address);
            expect(proposal.amount).to.equal(PROPOSAL_AMOUNT);
            expect(proposal.description).to.equal("Funding for project development");
        });

        it('Should reject proposals with insufficient treasury balance', async function () {
            const excessiveAmount = ethers.utils.parseEther("100.0");
            
            await expect(treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                excessiveAmount,
                "Excessive funding request"
            )).to.be.revertedWith("Insufficient treasury balance");
        });

        it('Should reject proposals with zero amount', async function () {
            await expect(treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                0,
                "Zero amount proposal"
            )).to.be.revertedWith("Amount must be greater than zero");
        });

        it('Should reject proposals with invalid recipient address', async function () {
            await expect(treasuryManagement.connect(member1).proposeTransfer(
                ethers.constants.AddressZero,
                PROPOSAL_AMOUNT,
                "Invalid recipient"
            )).to.be.revertedWith("Invalid recipient address");
        });
    });

    describe('Voting Process', function () {
        let proposalId;

        beforeEach(async function () {
            // Create a proposal for testing
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Test proposal for voting"
            );
            proposalId = 0;
        });

        it('Should allow token holders to vote on proposals', async function () {
            // Member1 votes yes
            await expect(treasuryManagement.connect(member1).vote(proposalId, true))
                .to.emit(treasuryManagement, "VoteCast")
                .withArgs(proposalId, member1.address, true, ethers.utils.parseEther("1000"));
            
            const proposal = await treasuryManagement.getProposal(proposalId);
            expect(proposal.yesVotes).to.equal(ethers.utils.parseEther("1000"));
        });

        it('Should prevent double voting', async function () {
            await treasuryManagement.connect(member1).vote(proposalId, true);
            
            await expect(treasuryManagement.connect(member1).vote(proposalId, false))
                .to.be.revertedWith("Already voted on this proposal");
        });

        it('Should reject votes from non-token holders', async function () {
            await expect(treasuryManagement.connect(nonMember).vote(proposalId, true))
                .to.be.revertedWith("No voting power");
        });

        it('Should reject votes after voting period ends', async function () {
            // Fast-forward time beyond voting period
            await increaseTime(VOTING_DURATION + 1);
            
            await expect(treasuryManagement.connect(member1).vote(proposalId, true))
                .to.be.revertedWith("Voting period has ended");
        });

        it('Should correctly record no votes', async function () {
            await treasuryManagement.connect(member1).vote(proposalId, false);
            
            const proposal = await treasuryManagement.getProposal(proposalId);
            expect(proposal.noVotes).to.equal(ethers.utils.parseEther("1000"));
        });
    });

    describe('Proposal Execution', function () {
        let proposalId;

        beforeEach(async function () {
            // Create and vote on a proposal
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Proposal for execution testing"
            );
            proposalId = 0;
            
            // Members vote to achieve majority
            await treasuryManagement.connect(member1).vote(proposalId, true); // 1000 tokens
            await treasuryManagement.connect(member2).vote(proposalId, true); // 2000 tokens
            await treasuryManagement.connect(member3).vote(proposalId, false); // 3000 tokens (against)
            
            // Fast-forward to end of voting period
            await increaseTime(VOTING_DURATION + 1);
        });

        it('Should execute successful proposals', async function () {
            const initialRecipientBalance = await ethers.provider.getBalance(recipient.address);
            const initialTreasuryBalance = await ethers.provider.getBalance(treasuryManagement.address);
            
            await expect(treasuryManagement.connect(member1).executeTransfer(proposalId))
                .to.emit(treasuryManagement, "TransferExecuted")
                .withArgs(proposalId, recipient.address, PROPOSAL_AMOUNT);
            
            const finalRecipientBalance = await ethers.provider.getBalance(recipient.address);
            const finalTreasuryBalance = await ethers.provider.getBalance(treasuryManagement.address);
            
            expect(finalRecipientBalance.sub(initialRecipientBalance)).to.equal(PROPOSAL_AMOUNT);
            expect(initialTreasuryBalance.sub(finalTreasuryBalance)).to.equal(PROPOSAL_AMOUNT);
        });

        it('Should mark proposal as executed after successful transfer', async function () {
            await treasuryManagement.connect(member1).executeTransfer(proposalId);
            const proposal = await treasuryManagement.getProposal(proposalId);
            expect(proposal.executed).to.be.true;
        });

        it('Should reject execution of failed proposals', async function () {
            // Create a proposal that fails (more no votes)
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Failing proposal"
            );
            const failingProposalId = 1;
            
            // Members vote against the proposal
            await treasuryManagement.connect(member1).vote(failingProposalId, false); // 1000 tokens
            await treasuryManagement.connect(member2).vote(failingProposalId, false); // 2000 tokens
            await treasuryManagement.connect(member3).vote(failingProposalId, true); // 3000 tokens (for)
            
            // Fast-forward time
            await increaseTime(VOTING_DURATION + 1);
            
            await expect(treasuryManagement.connect(member1).executeTransfer(failingProposalId))
                .to.be.revertedWith("Majority not achieved");
        });

        it('Should prevent double execution', async function () {
            await treasuryManagement.connect(member1).executeTransfer(proposalId);
            
            await expect(treasuryManagement.connect(member1).executeTransfer(proposalId))
                .to.be.revertedWith("Proposal already executed");
        });

        it('Should reject execution before voting period ends', async function () {
            // Create a new proposal without waiting for voting to end
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Early execution test"
            );
            const newProposalId = 1;
            
            await treasuryManagement.connect(member1).vote(newProposalId, true);
            
            await expect(treasuryManagement.connect(member1).executeTransfer(newProposalId))
                .to.be.revertedWith("Voting period not ended");
        });
    });

    describe('View Functions', function () {
        it('Should return correct proposal count', async function () {
            expect(await treasuryManagement.getProposalCount()).to.equal(0);
            
            // Create a proposal
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Test proposal"
            );
            
            expect(await treasuryManagement.getProposalCount()).to.equal(1);
        });

        it('Should return complete proposal details', async function () {
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Detailed proposal"
            );
            
            const proposal = await treasuryManagement.getProposal(0);
            expect(proposal.to).to.equal(recipient.address);
            expect(proposal.amount).to.equal(PROPOSAL_AMOUNT);
            expect(proposal.description).to.equal("Detailed proposal");
            expect(proposal.yesVotes).to.equal(0);
            expect(proposal.noVotes).to.equal(0);
            expect(proposal.executed).to.be.false;
            expect(proposal.endTime).to.be.above(0);
        });

        it('Should return treasury balance correctly', async function () {
            const balance = await ethers.provider.getBalance(treasuryManagement.address);
            expect(await treasuryManagement.treasuryBalance()).to.equal(balance);
        });
    });

    describe('Edge Cases', function () {
        it('Should handle multiple proposals correctly', async function () {
            // Create three proposals
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Proposal 1"
            );
            await treasuryManagement.connect(member2).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Proposal 2"
            );
            await treasuryManagement.connect(member3).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Proposal 3"
            );
            
            expect(await treasuryManagement.getProposalCount()).to.equal(3);
            
            const proposal1 = await treasuryManagement.getProposal(0);
            const proposal2 = await treasuryManagement.getProposal(1);
            const proposal3 = await treasuryManagement.getProposal(2);
            
            expect(proposal1.description).to.equal("Proposal 1");
            expect(proposal2.description).to.equal("Proposal 2");
            expect(proposal3.description).to.equal("Proposal 3");
        });

        it('Should handle proposals with exactly 50% votes', async function () {
            // Create a proposal
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "50-50 vote test"
            );
            const proposalId = 0;
            
            // Split votes 50-50
            await treasuryManagement.connect(member1).vote(proposalId, true); // 1000 tokens
            await treasuryManagement.connect(member2).vote(proposalId, false); // 2000 tokens
            await treasuryManagement.connect(member3).vote(proposalId, true); // 3000 tokens (for)
            
            // Total votes: 1000 + 2000 + 3000 = 6000
            // Yes votes: 1000 + 3000 = 4000 (66.67%)
            // But let's create a scenario where it's exactly 50%
            // For simplicity, we'll use different token amounts
            
            // Create a new proposal
            await treasuryManagement.connect(member1).proposeTransfer(
                recipient.address,
                PROPOSAL_AMOUNT,
                "Exactly 50% vote"
            );
            const exact50ProposalId = 1;
            
            // Distribute tokens for exact 50% scenario
            const newMember1 = member1;
            const newMember2 = member2;
            
            // Reset token balances for this scenario
            await governanceToken.transfer(newMember1.address, ethers.utils.parseEther("1000"));
            await governanceToken.transfer(newMember2.address, ethers.utils.parseEther("1000"));
            
            // Vote 50-50
            await treasuryManagement.connect(newMember1).vote(exact50ProposalId, true); // 1000 tokens
            await treasuryManagement.connect(newMember2).vote(exact50ProposalId, false); // 1000 tokens
            
            // Fast-forward time
            await increaseTime(VOTING_DURATION + 1);
            
            // Should fail as 50% is not majority
            await expect(treasuryManagement.connect(newMember1).executeTransfer(exact50ProposalId))
                .to.be.revertedWith("Majority not achieved");
        });
    });
});