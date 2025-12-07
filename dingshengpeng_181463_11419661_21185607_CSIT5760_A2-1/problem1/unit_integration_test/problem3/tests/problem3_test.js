/* eslint-disable no-undef */
const { expect } = require("chai");
const { ethers } = require("hardhat");


//======================Token test================================//
describe("Governance_Token", function () {
  let governanceToken;
  let owner, user1, user2, user3;

  beforeEach(async function () {
    [owner, user1, user2, user3] = await ethers.getSigners();
    
    const Governance_Token = await ethers.getContractFactory("Governance_Token");
    governanceToken = await Governance_Token.deploy(1000); // 1000 tokens
    await governanceToken.deployed();
  });

  it("should deploy with correct initial values", async function () {
    expect(await governanceToken.owner()).to.equal(owner.address);
    expect(await governanceToken.totalSupply()).to.equal(1000);
    expect(await governanceToken.balanceOf(owner.address)).to.equal(1000);
  });

  it("should transfer tokens between users", async function () {
    const transferAmount = 100;
    
    await governanceToken.transfer(user1.address, transferAmount);
    
    expect(await governanceToken.balanceOf(owner.address)).to.equal(900);
    expect(await governanceToken.balanceOf(user1.address)).to.equal(100);
  });

  it("should approve and transferFrom correctly", async function () {
    const approveAmount = 50;
    
    await governanceToken.approve(user1.address, approveAmount);
    expect(await governanceToken.allowance(owner.address, user1.address)).to.equal(approveAmount);
    
    const governanceTokenAsUser1 = governanceToken.connect(user1);
    await governanceTokenAsUser1.transferFrom(owner.address, user2.address, approveAmount);
    
    expect(await governanceToken.balanceOf(owner.address)).to.equal(950);
    expect(await governanceToken.balanceOf(user2.address)).to.equal(50);
    expect(await governanceToken.allowance(owner.address, user1.address)).to.equal(0);
  });

  it("should mint new tokens by owner", async function () {
    const mintAmount = 500;
    
    await governanceToken.mint(user1.address, mintAmount);
    
    expect(await governanceToken.totalSupply()).to.equal(1500);
    expect(await governanceToken.balanceOf(user1.address)).to.equal(500);
  });

  it("should burn tokens by owner", async function () {
    const burnAmount = 100;
    
    await governanceToken.burn(burnAmount);
    
    expect(await governanceToken.totalSupply()).to.equal(900);
    expect(await governanceToken.balanceOf(owner.address)).to.equal(900);
  });

  it("should prevent non-owner from minting", async function () {
    const governanceTokenAsUser1 = governanceToken.connect(user1);
    
    await expect(governanceTokenAsUser1.mint(user1.address, 100))
      .to.be.revertedWith("only owner can call this func");
  });

  it("should prevent non-owner from burning", async function () {
    const governanceTokenAsUser1 = governanceToken.connect(user1);
    
    await expect(governanceTokenAsUser1.burn(100))
      .to.be.revertedWith("only owner can call this func");
  });

  it("should prevent transfer to zero address", async function () {
    await expect(governanceToken.transfer(ethers.constants.AddressZero, 100))
      .to.be.revertedWith("Transfer to zero address");
  });

  it("should prevent transfer with insufficient balance", async function () {
    const governanceTokenAsUser1 = governanceToken.connect(user1);
    
    await expect(governanceTokenAsUser1.transfer(user2.address, 100))
      .to.be.revertedWith("Insufficient balance");
  });
});

//=================Treasury UNIT TEST=========================//
describe("Treasury", function () {
  let treasury;
  let owner, user1, user2, user3, recipient;

  beforeEach(async function () {
    [owner, user1, user2, user3, recipient] = await ethers.getSigners();
    
    const Treasury = await ethers.getContractFactory("Treasury");
    const initialFund = ethers.utils.parseEther("0.01"); // 0.01 ETH
    const initialTokenSupply = 1000; // 1000 tokens
    
    treasury = await Treasury.deploy(initialTokenSupply, { value: initialFund });
    await treasury.deployed();
  });

  it("should deploy with correct initial values", async function () {
    expect(await treasury.owner()).to.equal(owner.address);
    expect(await treasury.totalSupply()).to.equal(1000);
    expect(await treasury.getSharedFund()).to.equal(ethers.utils.parseEther("0.01"));
    expect(await treasury.proposal_count()).to.equal(0);
  });

  it("should create transfer proposal", async function () {
    const transferAmount = ethers.utils.parseEther("0.001");
    const description = "Test proposal for funding";
    
    const proposalTx = await treasury.proposeTransfer(recipient.address, transferAmount, description);
    await proposalTx.wait();
    
    expect(await treasury.proposal_count()).to.equal(1);
    
    const [proposalId, to, amount, propDescription, done, forVotes, againstVotes] = await treasury.getProposal(1);
    
    expect(proposalId).to.equal(1);
    expect(to).to.equal(recipient.address);
    expect(amount).to.equal(transferAmount);
    expect(propDescription).to.equal(description);
    expect(done).to.be.false;
    expect(forVotes).to.equal(0);
    expect(againstVotes).to.equal(0);
  });

  it("should handle voting process", async function () {
    const transferAmount = ethers.utils.parseEther("0.001");
    await treasury.proposeTransfer(recipient.address, transferAmount, "Test proposal");
    
    await treasury.transfer(user1.address, 100);
    await treasury.transfer(user2.address, 100);
    
    const treasuryAsUser1 = treasury.connect(user1);
    const treasuryAsUser2 = treasury.connect(user2);
    
    await treasuryAsUser1.vote(1, true);
    await treasuryAsUser2.vote(1, false);
    
    const [_, __, ___, ____, _____, forVotes, againstVotes] = await treasury.getProposal(1);
    
    expect(forVotes).to.equal(100);
    expect(againstVotes).to.equal(100);
  });

  it("should execute transfer when threshold is met", async function () {
    const transferAmount = ethers.utils.parseEther("0.002");
    await treasury.proposeTransfer(recipient.address, transferAmount, "Funding proposal");
    
    const votingTokens = 600; // 60% of total supply
    await treasury.transfer(user1.address, votingTokens);
    
    const treasuryAsUser1 = treasury.connect(user1);
    const recipientBalanceBefore = await ethers.provider.getBalance(recipient.address);
    
    await treasuryAsUser1.vote(1, true);
    
    const recipientBalanceAfter = await ethers.provider.getBalance(recipient.address);
    const treasuryBalanceAfter = await treasury.getSharedFund();
    
    expect(recipientBalanceAfter.sub(recipientBalanceBefore)).to.equal(transferAmount);
    expect(treasuryBalanceAfter).to.equal(ethers.utils.parseEther("0.008"));
    
    const [_, __, ___, ____, done] = await treasury.getProposal(1);
    expect(done).to.be.true;
  });

  it("should handle delegate voting", async function () {
    await treasury.proposeTransfer(recipient.address, ethers.utils.parseEther("0.001"), "Delegate test");
    
    await treasury.transfer(user1.address, 100);
    await treasury.transfer(user2.address, 50);
    
    const treasuryAsUser1 = treasury.connect(user1);
    await treasuryAsUser1.delegateOthers(1, user2.address);
    
    const treasuryAsUser2 = treasury.connect(user2);
    await treasuryAsUser2.voteForOthers(1, user1.address, true);
    
    const [_, __, ___, ____, _____, forVotes] = await treasury.getProposal(1);
    expect(forVotes).to.equal(100);
  });

  it("should change owner", async function () {
    await treasury.changeOwner(user1.address);
    expect(await treasury.owner()).to.equal(user1.address);
  });

  it("should add shared funds", async function () {
    const additionalFunds = ethers.utils.parseEther("0.005");
    const treasuryBalanceBefore = await treasury.getSharedFund();
    
    await treasury.addSharedFund({ value: additionalFunds });
    
    const treasuryBalanceAfter = await treasury.getSharedFund();
    expect(treasuryBalanceAfter.sub(treasuryBalanceBefore)).to.equal(additionalFunds);
  });

  it("should prevent non-owner from changing owner", async function () {
    const treasuryAsUser1 = treasury.connect(user1);
    
    await expect(treasuryAsUser1.changeOwner(user2.address))
      .to.be.revertedWith("only owner can call this func");
  });

  it("should prevent creating proposal with zero amount", async function () {
    await expect(treasury.proposeTransfer(recipient.address, 0, "Zero amount"))
      .to.be.revertedWith("Amount must be positive");
  });

  it("should prevent creating proposal with insufficient funds", async function () {
    const excessiveAmount = ethers.utils.parseEther("0.02");
    
    await expect(treasury.proposeTransfer(recipient.address, excessiveAmount, "Too much"))
      .to.be.revertedWith("Insufficient treasury balance");
  });

  it("should prevent voting without tokens", async function () {
    await treasury.proposeTransfer(recipient.address, ethers.utils.parseEther("0.001"), "Test");
    
    const treasuryAsUser1 = treasury.connect(user1);
    
    await expect(treasuryAsUser1.vote(1, true))
      .to.be.revertedWith("No voting power");
  });

  it("should prevent double voting", async function () {
    await treasury.proposeTransfer(recipient.address, ethers.utils.parseEther("0.001"), "Test");
    await treasury.transfer(user1.address, 100);
    
    const treasuryAsUser1 = treasury.connect(user1);
    await treasuryAsUser1.vote(1, true);
    
    await expect(treasuryAsUser1.vote(1, false))
      .to.be.revertedWith("already voted");
  });

  it("should handle multiple proposals", async function () {
    await treasury.proposeTransfer(recipient.address, ethers.utils.parseEther("0.001"), "Proposal 1");
    await treasury.proposeTransfer(user1.address, ethers.utils.parseEther("0.001"), "Proposal 2");
    await treasury.proposeTransfer(user2.address, ethers.utils.parseEther("0.001"), "Proposal 3");
    
    expect(await treasury.proposal_count()).to.equal(3);
    
    const proposal1 = await treasury.getProposal(1);
    const proposal2 = await treasury.getProposal(2);
    const proposal3 = await treasury.getProposal(3);
    
    expect(proposal1[0]).to.equal(1);
    expect(proposal2[0]).to.equal(2);
    expect(proposal3[0]).to.equal(3);
  });

  it("should not execute transfer without majority", async function () {
    const transferAmount = ethers.utils.parseEther("0.001");
    await treasury.proposeTransfer(recipient.address, transferAmount, "Test proposal");
    
    await treasury.transfer(user1.address, 400); // 40% - below threshold
    
    const treasuryAsUser1 = treasury.connect(user1);
    await treasuryAsUser1.vote(1, true);
    
    const [_, __, ___, ____, done] = await treasury.getProposal(1);
    expect(done).to.be.false;
    
    const treasuryBalance = await treasury.getSharedFund();
    expect(treasuryBalance).to.equal(ethers.utils.parseEther("0.01"));
  });

  it("should not execute transfer with majority against", async function () {
    const transferAmount = ethers.utils.parseEther("0.001");
    await treasury.proposeTransfer(recipient.address, transferAmount, "Test proposal");
    
    const votingTokens = 600;
    await treasury.transfer(user1.address, votingTokens);
    
    const treasuryAsUser1 = treasury.connect(user1);
    await treasuryAsUser1.vote(1, false);
    
    const [_, __, ___, ____, done] = await treasury.getProposal(1);
    expect(done).to.be.false;
  });

  it("should handle complex delegation scenarios", async function () {
    await treasury.proposeTransfer(recipient.address, ethers.utils.parseEther("0.001"), "Complex delegation");
    
    await treasury.transfer(user1.address, 200);
    await treasury.transfer(user2.address, 200);
    await treasury.transfer(user3.address, 100);
    
    const treasuryAsUser1 = treasury.connect(user1);
    await treasuryAsUser1.delegateOthers(1, user2.address);
    
    const treasuryAsUser2 = treasury.connect(user2);
    await treasuryAsUser2.vote(1, true);
    await treasuryAsUser2.voteForOthers(1, user1.address, true);
    
    const treasuryAsUser3 = treasury.connect(user3);
    await treasuryAsUser3.vote(1, false);
    
    const [_, __, ___, ____, _____, forVotes, againstVotes] = await treasury.getProposal(1);
    
    expect(forVotes).to.equal(400);
    expect(againstVotes).to.equal(100);
  });
});


//========================Treasury INTEGRATION TESTs=====================//
describe("Treasury - Integration Tests", function () {
  let treasury;
  let owner, user1, user2, user3, recipient;

  beforeEach(async function () {
    [owner, user1, user2, user3, recipient] = await ethers.getSigners();
    
    const Treasury = await ethers.getContractFactory("Treasury");
    const initialFund = ethers.utils.parseEther("0.05"); // 0.05 ETH
    const initialTokenSupply = 1000; // 1000 tokens
    
    treasury = await Treasury.deploy(initialTokenSupply, { value: initialFund });
    await treasury.deployed();
  });

  it("should handle complete governance test", async function () {
    console.log("=== Complete Governance test===");
    
    console.log("1. Distribute governance tokens");
    await treasury.transfer(user1.address, 300);
    await treasury.transfer(user2.address, 200);
    await treasury.transfer(user3.address, 100);
    
    console.log("User 1 tokens:", (await treasury.balanceOf(user1.address)).toString());
    console.log("User 2 tokens:", (await treasury.balanceOf(user2.address)).toString());
    console.log("User 3 tokens:", (await treasury.balanceOf(user3.address)).toString());
    
    console.log("Create funding proposal");
    const proposalAmount = ethers.utils.parseEther("0.02");
    await treasury.proposeTransfer(recipient.address, proposalAmount, "Community funding for development");
    
    console.log("Proposal created with ID: 1");
    
    console.log("vote process");
    const treasuryAsUser1 = treasury.connect(user1);
    const treasuryAsUser2 = treasury.connect(user2);
    const treasuryAsUser3 = treasury.connect(user3);
    
    await treasuryAsUser1.vote(1, true);
    console.log("User 1 voted: FOR");
    
    await treasuryAsUser2.delegateOthers(1, user3.address);
    console.log("User 2 delegated voting to User 3");
    
    await treasuryAsUser3.vote(1, true);
    await treasuryAsUser3.voteForOthers(1, user2.address, true);
    console.log("User 3 voted: FOR (for themselves and User 2)");
    
    console.log("Check voting results");
    const [_, to, amount, description, done, forVotes, againstVotes] = await treasury.getProposal(1);
    
    console.log("Proposal:", description);
    console.log("Recipient:", to);
    console.log("Amount:", ethers.utils.formatEther(amount), "ETH");
    console.log("For votes:", forVotes.toString());
    console.log("Against votes:", againstVotes.toString());
    console.log("Executed:", done);
    
    console.log("Verify execution");
    const recipientBalance = await ethers.provider.getBalance(recipient.address);
    const treasuryBalance = await treasury.getSharedFund();
    
    console.log("Recipient balance:", ethers.utils.formatEther(recipientBalance), "ETH");
    console.log("treasury balance:", ethers.utils.formatEther(treasuryBalance), "ETH");
    
    expect(done).to.be.true;
    expect(treasuryBalance).to.equal(ethers.utils.parseEther("0.03"));
    
    console.log("========================== Test Completed =================");
  });

  it("should handle multiple proposal", async function () {
    console.log("===================== Multiple Proposal==================");
    
    await treasury.transfer(user1.address, 400);
    await treasury.transfer(user2.address, 300);
    
    console.log("Creat multiple proposals");
    await treasury.proposeTransfer(user1.address, ethers.utils.parseEther("0.005"), "Small grant");
    await treasury.proposeTransfer(user2.address, ethers.utils.parseEther("0.005"), "Medium grant");
    await treasury.proposeTransfer(user3.address, ethers.utils.parseEther("0.005"), "Large grant");
    
    console.log("Create 3 proposals");
    
    const treasuryAsUser1 = treasury.connect(user1);
    const treasuryAsUser2 = treasury.connect(user2);
    
    await treasuryAsUser1.vote(1, true);
    await treasuryAsUser1.vote(2, false);
    await treasuryAsUser1.vote(3, true);
    
    await treasuryAsUser2.vote(1, false);
    await treasuryAsUser2.vote(2, true);
    await treasuryAsUser2.vote(3, false);
    
    console.log("Completed voting on all proposals");
    
    const proposal1 = await treasury.getProposal(1);
    const proposal2 = await treasury.getProposal(2);
    const proposal3 = await treasury.getProposal(3);
    
    console.log("Proposal1 For:", proposal1[5].toString(), "Against:", proposal1[6].toString());
    console.log("Proposal2 For:", proposal2[5].toString(), "Against:", proposal2[6].toString());
    console.log("Proposal3 For:", proposal3[5].toString(), "Against:", proposal3[6].toString());
    
    expect(proposal1[4]).to.be.true;
    expect(proposal2[4]).to.be.false;
    expect(proposal3[4]).to.be.true;
    
    console.log("================ Test Completed ===============");
  });

  it("should handle treasury fund management", async function () {
    console.log("=================== Treasury Fund Management ===================");
    
    const initialBalance = await treasury.getSharedFund();
    console.log("Initial treasury balance:", ethers.utils.formatEther(initialBalance), "ETH");
    
    const additionalFunds = ethers.utils.parseEther("0.01");
    await treasury.addSharedFund({ value: additionalFunds });
    
    const balanceAfterAddition = await treasury.getSharedFund();
    console.log("Balance after adding funds:", ethers.utils.formatEther(balanceAfterAddition), "ETH");
    
    expect(balanceAfterAddition.sub(initialBalance)).to.equal(additionalFunds);
    
    await treasury.transfer(user1.address, 600);
    const spendAmount = ethers.utils.parseEther("0.015");
    await treasury.proposeTransfer(recipient.address, spendAmount, "Infrastructure upgrade");
    
    const treasuryAsUser1 = treasury.connect(user1);
    await treasuryAsUser1.vote(1, true);
    
    const finalBalance = await treasury.getSharedFund();
    console.log("Final treasury balance:", ethers.utils.formatEther(finalBalance), "ETH");
    
    expect(finalBalance).to.equal(initialBalance.add(additionalFunds).sub(spendAmount));
    
    console.log("=================== Test Completed ====================");
  });
});