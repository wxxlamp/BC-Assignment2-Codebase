/* eslint-disable no-undef */
const { expect } = require("chai");
const { ethers } = require("hardhat");

//=====================UNIT TEST========================//
describe("EscrowSystem", function () {
  let escrowSystem;
  let owner, buyer, seller, mediator, other;

  beforeEach(async function () {
    [owner, buyer, seller, mediator, other] = await ethers.getSigners();
    
    //deploy contract
    const EscrowSystem = await ethers.getContractFactory("EscrowSystem");
    escrowSystem = await EscrowSystem.deploy();
    await escrowSystem.deployed();
  });

  it("should deploy with correct initial values", async function () {
    //check initial status
    expect(await escrowSystem.owner()).to.equal(owner.address);
    expect(await escrowSystem.escrows_count()).to.equal(0);
  });

  it("should create escrow by owner", async function () {
    //create escrow by owner
    const createTx = await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    await createTx.wait();
    //
    //check info
    expect(await escrowSystem.escrows_count()).to.equal(1);
    
    const escrowInfo = await escrowSystem.getEscrowInfo(1);
    expect(escrowInfo[0]).to.equal(buyer.address);
    expect(escrowInfo[1]).to.equal(seller.address);
    expect(escrowInfo[2]).to.equal(mediator.address);
    expect(escrowInfo[3]).to.equal(0);
    expect(escrowInfo[4]).to.equal(0); // pending status
  });

  it("should prevent non-owner from creating escrow", async function () {
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    //buyer creation should be reverted
    await expect(escrowSystemAsBuyer.createEscrow(buyer.address, seller.address, mediator.address))
      .to.be.reverted;
  });

  it("should prevent creating escrow with invalid addresses", async function () {
    //use invalid address(0) to create escrow
    await expect(escrowSystem.createEscrow(ethers.constants.AddressZero, seller.address, mediator.address))
      .to.be.revertedWith("Invalid address");
    
    await expect(escrowSystem.createEscrow(buyer.address, ethers.constants.AddressZero, mediator.address))
      .to.be.revertedWith("Invalid address");
    
    await expect(escrowSystem.createEscrow(buyer.address, seller.address, ethers.constants.AddressZero))
      .to.be.revertedWith("Invalid address");
  });

  it("should prevent creating escrow with duplicate addresses", async function () {

    //use dup addresses as the buyer and seller address 
    await expect(escrowSystem.createEscrow(buyer.address, buyer.address, mediator.address))
      .to.be.revertedWith("Duplicate addresses");
    //similar
    await expect(escrowSystem.createEscrow(buyer.address, seller.address, buyer.address))
      .to.be.revertedWith("Duplicate addresses");
  });

  it("should allow buyer to cancel escrow in pending state", async function () {
    //create
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    //buyer cancel pending escrow
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    await escrowSystemAsBuyer.cancelEscrow(1);
    //check cancelled status
    const status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(4); 
  });

  it("should prevent non-buyer from cancelling escrow", async function () {
    //create
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    //seller cannot cancel escrow
    const escrowSystemAsSeller = escrowSystem.connect(seller);
    await expect(escrowSystemAsSeller.cancelEscrow(1))
      .to.be.revertedWith("Only buyer can cancel");
  });

  it("should prevent cancelling non-pending escrow", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    // Deposit funds first
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    await escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.001") });
    
    // cancel should Fail
    await expect(escrowSystemAsBuyer.cancelEscrow(1))
      .to.be.revertedWith("Escrow not in pending state");
  });

  it("should allow buyer to deposit funds", async function () {

    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const depositAmount = ethers.utils.parseEther("0.001");
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    //buyer deposit
    await escrowSystemAsBuyer.deposit(1, { value: depositAmount });
    //check state
    const escrowInfo = await escrowSystem.getEscrowInfo(1);
    expect(escrowInfo[3]).to.equal(depositAmount);
    expect(escrowInfo[4]).to.equal(1); // deposited status
  });

  it("should allow buyer to add more funds in deposited state", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    const firstDeposit = ethers.utils.parseEther("0.001");
    const secondDeposit = ethers.utils.parseEther("0.002");
    //buyer dup deposit
    await escrowSystemAsBuyer.deposit(1, { value: firstDeposit });
    await escrowSystemAsBuyer.deposit(1, { value: secondDeposit });
    
    const escrowInfo = await escrowSystem.getEscrowInfo(1);
    expect(escrowInfo[3]).to.equal(firstDeposit.add(secondDeposit));
  });

  it("should prevent non-buyer from depositing", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    //seller cannot deposit
    const escrowSystemAsSeller = escrowSystem.connect(seller);
    await expect(escrowSystemAsSeller.deposit(1, { value: ethers.utils.parseEther("0.001") }))
      .to.be.revertedWith("Only buyer can deposit");
  });

  it("should prevent depositing in wrong state", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    
    // Cancel escrow first
    await escrowSystemAsBuyer.cancelEscrow(1);
    
    //try to deposit should fail
    await expect(escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.001") }))
      .to.be.revertedWith("Escrow not in pending or deposited state");
  });

  it("should prevent depositing zero amount", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    //cannot depoist 0
    await expect(escrowSystemAsBuyer.deposit(1, { value: 0 }))
      .to.be.revertedWith("No funds sent");
  });

  it("should handle approval and fund release with buyer and seller approval", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const depositAmount = ethers.utils.parseEther("0.01");
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    const escrowSystemAsSeller = escrowSystem.connect(seller);
    
    //deposit funds
    await escrowSystemAsBuyer.deposit(1, { value: depositAmount });
    
    //check seller balance before release
    const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
    
    //buyer approves
    await escrowSystemAsBuyer.approveRelease(1);
    
    //seller approves
    await escrowSystemAsSeller.approveRelease(1);
    
    //check seller balance after release
    const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
    
    //verify funds were transferred (accounting for gas costs)
    expect(sellerBalanceAfter.sub(sellerBalanceBefore)).to.be.closeTo(depositAmount, ethers.utils.parseEther("0.001"));
    
    //verify escrow status
    const status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(3); 
    
    // verify 
    const escrowInfo = await escrowSystem.getEscrowInfo(1);
    expect(escrowInfo[3]).to.equal(0);
  });

  it("should handle approval and fund release with buyer and mediator approval", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const depositAmount = ethers.utils.parseEther("0.01");
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    const escrowSystemAsMediator = escrowSystem.connect(mediator);
    
    //deposit funds
    await escrowSystemAsBuyer.deposit(1, { value: depositAmount });
    
    //check seller balance before release
    const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
    
    //buyer approves
    await escrowSystemAsBuyer.approveRelease(1);
    
    //mediator approves (should trigger release)
    await escrowSystemAsMediator.approveRelease(1);
    
    //check seller balance after release
    const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
    
    //verify funds were transferred
    expect(sellerBalanceAfter.sub(sellerBalanceBefore)).to.be.closeTo(depositAmount, ethers.utils.parseEther("0.001"));
    
    //verify escrow status
    const status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(3); // funds_released status
  });

  it("should handle approval and fund release with seller and mediator approval", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const depositAmount = ethers.utils.parseEther("0.01");
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    const escrowSystemAsSeller = escrowSystem.connect(seller);
    const escrowSystemAsMediator = escrowSystem.connect(mediator);
    
    //deposit
    await escrowSystemAsBuyer.deposit(1, { value: depositAmount });
    
    //check seller balance before release
    const sellerBalanceBefore = await ethers.provider.getBalance(seller.address);
    
    //seller approves
    await escrowSystemAsSeller.approveRelease(1);
    
    //mediator approves -- release
    await escrowSystemAsMediator.approveRelease(1);
    
    //check seller balance after release
    const sellerBalanceAfter = await ethers.provider.getBalance(seller.address);
    
    //verify funds were transferred
    expect(sellerBalanceAfter.sub(sellerBalanceBefore)).to.be.closeTo(depositAmount, ethers.utils.parseEther("0.001"));
    
    //verify escrow status to be released
    const status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(3); 
  });

  it("should prevent non-participants from approving", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    //buyer deposit funds
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    await escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.001") });
    //not participants should fail
    const escrowSystemAsOther = escrowSystem.connect(other);
    await expect(escrowSystemAsOther.approveRelease(1))
      .to.be.revertedWith("Not a valid participant");
  });

  it("should prevent approving in wrong state", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    
    //approve without deposit (should fail)
    await expect(escrowSystemAsBuyer.approveRelease(1))
      .to.be.revertedWith("Escrow not in deposited state");
  });

  it("should prevent double approval by same participant", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    await escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.001") });
    
    //first approval should work
    await escrowSystemAsBuyer.approveRelease(1);
    
    //second approval should fail
    await expect(escrowSystemAsBuyer.approveRelease(1))
      .to.be.revertedWith("Already approved or invalid sender");
  });

  it("should handle multiple escrows", async function () {
    //create 1st escrow
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    //create 2nd escrow with different participants
    await escrowSystem.createEscrow(owner.address, other.address, mediator.address);
    
    expect(await escrowSystem.escrows_count()).to.equal(2);
    
    //check first escrow
    const escrow1 = await escrowSystem.getEscrowInfo(1);
    expect(escrow1[0]).to.equal(buyer.address);
    expect(escrow1[1]).to.equal(seller.address);
    
    //check second escrow
    const escrow2 = await escrowSystem.getEscrowInfo(2);
    expect(escrow2[0]).to.equal(owner.address);
    expect(escrow2[1]).to.equal(other.address);
  });

  it("should get correct escrow status", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    //initial status should be pending
    let status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(0); 
    
    //buyer deposit funds
    const escrowSystemAsBuyer = escrowSystem.connect(buyer);
    await escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.001") });
    
    //status should be deposited
    status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(1); 
    
    //approve and release
    await escrowSystemAsBuyer.approveRelease(1);
    const escrowSystemAsSeller = escrowSystem.connect(seller);
    await escrowSystemAsSeller.approveRelease(1);
    
    //status should be funds_released
    status = await escrowSystem.getEscrowStatus(1);
    expect(status).to.equal(3); 
  });

  it("should get complete escrow information", async function () {
    await escrowSystem.createEscrow(buyer.address, seller.address, mediator.address);
    
    const escrowInfo = await escrowSystem.getEscrowInfo(1);
    
    expect(escrowInfo[0]).to.equal(buyer.address); // buyer
    expect(escrowInfo[1]).to.equal(seller.address); // seller
    expect(escrowInfo[2]).to.equal(mediator.address); // mediator
    expect(escrowInfo[3]).to.equal(0); // deposit
    expect(escrowInfo[4]).to.equal(0); // status should be pending
    expect(escrowInfo[5]).to.be.false; // buyerApproved
    expect(escrowInfo[6]).to.be.false; // sellerApproved
    expect(escrowInfo[7]).to.be.false; // mediatorApproved
  });
});

describe("EscrowSystem - Integration Tests", function () {
  let escrowSystem;
  let owner, buyer1, buyer2, seller1, seller2, mediator1, mediator2;

  beforeEach(async function () {
    [owner, buyer1, buyer2, seller1, seller2, mediator1, mediator2] = await ethers.getSigners();
    
    const EscrowSystem = await ethers.getContractFactory("EscrowSystem");
    escrowSystem = await EscrowSystem.deploy();
    await escrowSystem.deployed();
  });

  it("should handle complete escrow lifecycle", async function () {
    console.log("=== Complete Escrow Lifecycle ===");
    
    //create escrow
    console.log("Creating escrow");
    await escrowSystem.createEscrow(buyer1.address, seller1.address, mediator1.address);
    console.log("Escrow created with ID: 1");
    
    //deposit funds
    console.log("deposite funds");
    const depositAmount = ethers.utils.parseEther("0.05");
    const escrowSystemAsBuyer = escrowSystem.connect(buyer1);
    await escrowSystemAsBuyer.deposit(1, { value: depositAmount });
    
    const escrowInfoAfterDeposit = await escrowSystem.getEscrowInfo(1);
    console.log("Deposited amount:", ethers.utils.formatEther(escrowInfoAfterDeposit[3]), "ETH");
    console.log("Status after deposit:", escrowInfoAfterDeposit[4].toString());
    
    //Approval process
    console.log("Approval process");
    const escrowSystemAsSeller = escrowSystem.connect(seller1);
    const escrowSystemAsMediator = escrowSystem.connect(mediator1);
    
    //check seller balance before release
    const sellerBalanceBefore = await ethers.provider.getBalance(seller1.address);
    console.log("Seller balance before release:", ethers.utils.formatEther(sellerBalanceBefore), "ETH");
    
    //buyer approves
    await escrowSystemAsBuyer.approveRelease(1);
    console.log("Buyer approved release");
    
    // Seller approves (triggers release)
    await escrowSystemAsSeller.approveRelease(1);
    console.log("seller approved release - funds should be released");
    
    //Verify results
    console.log("verifying results...");
    const sellerBalanceAfter = await ethers.provider.getBalance(seller1.address);
    console.log("Seller balance after release:", ethers.utils.formatEther(sellerBalanceAfter), "ETH");
    
    const finalEscrowInfo = await escrowSystem.getEscrowInfo(1);
    console.log("Final escrow status:", finalEscrowInfo[4].toString());
    console.log("Remaining deposit:", ethers.utils.formatEther(finalEscrowInfo[3]), "ETH");
    
    // Verify funds were transferred
    expect(sellerBalanceAfter.sub(sellerBalanceBefore)).to.be.closeTo(depositAmount, ethers.utils.parseEther("0.001"));
    
    // Verify escrow status is funds_released
    expect(finalEscrowInfo[4]).to.equal(3);
    
    console.log("============test Completed ===============");
  });

  it("should handle multiple parallel escrows", async function () {
    console.log("=== Multiple Parallel Escrows ===");
    
    // create multiple escrows
    console.log("Creating multiple escrows...");
    await escrowSystem.createEscrow(buyer1.address, seller1.address, mediator1.address);
    await escrowSystem.createEscrow(buyer2.address, seller2.address, mediator2.address);
    await escrowSystem.createEscrow(buyer1.address, seller2.address, mediator1.address);
    
    console.log(" Created 3 escrows");
    
    // Deposit to all escrows
    const escrowSystemAsBuyer1 = escrowSystem.connect(buyer1);
    const escrowSystemAsBuyer2 = escrowSystem.connect(buyer2);
    
    await escrowSystemAsBuyer1.deposit(1, { value: ethers.utils.parseEther("0.01") });
    await escrowSystemAsBuyer2.deposit(2, { value: ethers.utils.parseEther("0.02") });
    await escrowSystemAsBuyer1.deposit(3, { value: ethers.utils.parseEther("0.03") });
    
    console.log("Deposited funds to all escrows");
    
    // check all escrow statuses
    const status1 = await escrowSystem.getEscrowStatus(1);
    const status2 = await escrowSystem.getEscrowStatus(2);
    const status3 = await escrowSystem.getEscrowStatus(3);
    
    console.log("Escrow 1 status:", status1.toString());
    console.log("Escrow 2 status:", status2.toString());
    console.log("Escrow 3 status:", status3.toString());
    
    //should be in deposited state
    expect(status1).to.equal(1);
    expect(status2).to.equal(1);
    expect(status3).to.equal(1);
    
    // release funds from escrow 1
    console.log("Releasing funds from escrow 1...");
    const escrowSystemAsSeller1 = escrowSystem.connect(seller1);
    await escrowSystemAsBuyer1.approveRelease(1);
    await escrowSystemAsSeller1.approveRelease(1);
    
    const finalStatus1 = await escrowSystem.getEscrowStatus(1);
    console.log("   Escrow 1 final status:", finalStatus1.toString());
    
    expect(finalStatus1).to.equal(3); 
    
    console.log("=== Test Completed ===");
  });

  it("should handle cancellation scenario", async function () {
    console.log("=== Escrow Cancellation Scenario ===");
    
    // create escrow
    await escrowSystem.createEscrow(buyer1.address, seller1.address, mediator1.address);
    console.log("Created escrow with ID: 1");
    
    //check initial status
    const initialStatus = await escrowSystem.getEscrowStatus(1);
    console.log("Initial status:", initialStatus.toString());
    
    // cancel escrow
    const escrowSystemAsBuyer = escrowSystem.connect(buyer1);
    await escrowSystemAsBuyer.cancelEscrow(1);
    console.log("Escrow cancelled by buyer");
    
    // check status
    const finalStatus = await escrowSystem.getEscrowStatus(1);
    console.log("Final status:", finalStatus.toString());
    
    expect(finalStatus).to.equal(4); // cancelled
    
    // deposit after cancellation should fail
    console.log("Try to deposit after cancellation");
    await expect(escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.001") }))
      .to.be.reverted;
    console.log("Deposit correctly failed after cancellation");
    
    console.log("=============== Test Completed ============");
  });

  it("should handle partial approval scenario", async function () {
    console.log("============== Partial Approval Scenario ==============");
    
    // Create escrow and deposit
    await escrowSystem.createEscrow(buyer1.address, seller1.address, mediator1.address);
    const escrowSystemAsBuyer = escrowSystem.connect(buyer1);
    await escrowSystemAsBuyer.deposit(1, { value: ethers.utils.parseEther("0.01") });
    
    console.log("Escrow created and funded");
    
    // only one approval (not enough for release)
    await escrowSystemAsBuyer.approveRelease(1);
    console.log("Buyer approved (1/3 approvals)");
    
    // check status - should still be deposited, not approved
    const statusAfterOneApproval = await escrowSystem.getEscrowStatus(1);
    console.log("Status after one approval:", statusAfterOneApproval.toString());
    
    expect(statusAfterOneApproval).to.equal(1); // deposited, not approved
    
    // get approval status
    const escrowInfo = await escrowSystem.getEscrowInfo(1);
    console.log("Buyer approved:", escrowInfo[5]);
    console.log("Seller approved:", escrowInfo[6]);
    console.log("Mediator approved:", escrowInfo[7]);
    
    // add second approval --should trigger release
    const escrowSystemAsSeller = escrowSystem.connect(seller1);
    await escrowSystemAsSeller.approveRelease(1);
    console.log("Seller approved (2/3 approvals - should trigger release)");
    
    const finalStatus = await escrowSystem.getEscrowStatus(1);
    console.log("Final status:", finalStatus.toString());
    
    expect(finalStatus).to.equal(3); // funds_released
    
    console.log("=== Test Completed ===");
  });
});