## Info

- Name: CHEN, Hao  
- Student ID: 21093529  

## Problem 1 : Automated Smart-Contract Testing and Formal Verification

- I used **Hardhat** to run unit and integration tests and generate coverage reports.

- For static analysis, I applied **Slither** to detect potential vulnerabilities in the contracts.

### Q1: Decentralized Supply Chain Tracker with Token Incentives

#### Test cases

```ts
import { expect } from "chai";
import { ethers } from "hardhat";

describe("SupplyChainSystem", () => {
  let sct: any;
  let manu: any, dist: any, retail: any, other: any;

  beforeEach(async () => {
    [manu, dist, retail, other] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory("SupplyChainSystem");
    sct = await Factory.deploy();              // Deploy contract
    await sct.waitForDeployment();             // Wait until deployment is complete
  });

  it("should create a track and initialize roles and status", async () => {
    const tx = await sct.createTrack(manu.address, dist.address, retail.address);
    await expect(tx).to.emit(sct, "TrackCreated");

    const track = await sct.tracks(1);
    expect(track.manufacturer).to.eq(manu.address);
    expect(track.distributor).to.eq(dist.address);
    expect(track.retailer).to.eq(retail.address);

    const history = await sct.getHistory(1);
    expect(history.length).to.eq(1);
    expect(history[0]).to.eq(0); // Status.Created
  });

  it("should revert when nextTrackId overflows", async () => {
    // Manually set nextTrackId to max uint256 using hardhat_setStorageAt
    const slot = 9; // nextTrackId is the 9th state variable
    const maxUint = "0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff";
    await ethers.provider.send("hardhat_setStorageAt", [
      sct.target,
      ethers.toBeHex(slot, 32),
      maxUint,
    ]);

    // Attempting to create a new track should overflow and revert
    await expect(
      sct.createTrack(manu.address, dist.address, retail.address)
    ).to.be.revertedWith("TrackId overflow");
  });
  
  it("should enforce role-based state transitions", async () => {
    await sct.createTrack(manu.address, dist.address, retail.address);

    // Unauthorized user cannot move from Created to Packaged
    await expect(
      sct.connect(other).updateStatus(1, 1)
    ).to.be.revertedWith("Not authorized");

    // Manufacturer moves to Packaged
    await expect(sct.connect(manu).updateStatus(1, 1))
      .to.emit(sct, "StatusUpdated");

    // Distributor moves to Dispatched
    await expect(sct.connect(dist).updateStatus(1, 2))
      .to.emit(sct, "StatusUpdated");

    // Retailer moves to Delivered
    await expect(sct.connect(retail).updateStatus(1, 3))
      .to.emit(sct, "StatusUpdated");

    // Once Delivered, further updates should fail
    await expect(sct.connect(retail).updateStatus(1, 3))
      .to.be.revertedWith("Already delivered");
  });

  it("manufacturer invalid transition should fail", async () => {
    await sct.createTrack(manu.address, dist.address, retail.address);
    await expect(
      sct.connect(manu).updateStatus(1, 2)
    ).to.be.revertedWith("Invalid transition");
  });

  it("distributor invalid transition should fail", async () => {
    await sct.createTrack(manu.address, dist.address, retail.address);
    await sct.connect(manu).updateStatus(1, 1);
    await expect(
      sct.connect(dist).updateStatus(1, 3)
    ).to.be.revertedWith("Invalid transition");
  });

  it("retailer invalid transition should fail", async () => {
    await sct.createTrack(manu.address, dist.address, retail.address);
    await sct.connect(manu).updateStatus(1, 1);
    await sct.connect(dist).updateStatus(1, 2);
    await expect(
      sct.connect(retail).updateStatus(1, 1)
    ).to.be.revertedWith("Invalid transition");
  });
  
  it("should mint rewards and update balances", async () => {
    await sct.createTrack(manu.address, dist.address, retail.address);
    await sct.connect(manu).updateStatus(1, 1);

    const reward = await sct.getRewardBalance(manu.address);
    expect(reward).to.eq(ethers.parseEther("1"));

    const bal = await sct.balanceOf(manu.address);
    expect(bal).to.eq(ethers.parseEther("1"));
  });

  it("should return full history sequence", async () => {
    await sct.createTrack(manu.address, dist.address, retail.address);
    await sct.connect(manu).updateStatus(1, 1);
    await sct.connect(dist).updateStatus(1, 2);

    const history = await sct.getHistory(1);
    expect(history.map((x: number) => Number(x))).to.deep.eq([0, 1, 2]); 
  });

});
```

#### Test result

![output-q1-test.png](./output-q1-test.png)  

#### Failed-then-fixed

```solidity
/// @notice Create a new track
function createTrack(address manufacturer, address distributor, address retailer) external {
    require(nextTrackId < type(uint256).max, "TrackId overflow"); // Fix

    uint256 trackId = ++nextTrackId;
    tracks[trackId] = Track(trackId, manufacturer, distributor, retailer);

    trackRoles[trackId][manufacturer] = Role.Manufacturer;
    trackRoles[trackId][distributor] = Role.Distributor;
    trackRoles[trackId][retailer] = Role.Retailer;

    histories[trackId].push(Status.Created);

    emit TrackCreated(manufacturer, distributor, retailer, trackId);
}
```

#### Vulnerability Report Table

- Slither did not identify any critical issues in the contract. All reported findings were related to external dependency libraries (see ***output-q1-slither.txt*** for details).

#### Deployment

[0xc16986a694b7294506b8d365993a59Fc24Fd65A7](https://sepolia.etherscan.io/address/0xc16986a694b7294506b8d365993a59fc24fd65a7)

### Q2: Decentralized Energy Credit Trading Platform

#### Test cases

```ts
import { expect } from "chai";
import { ethers } from "hardhat";
import { parseEther } from "ethers";

describe("EnergyCreditMarket", function () {
  let market: any;
  let token: any;
  let admin: any;
  let producer: any;
  let buyer: any;

  beforeEach(async function () {
    [admin, producer, buyer] = await ethers.getSigners();
    const Market = await ethers.getContractFactory("EnergyCreditMarket");
    market = await Market.connect(admin).deploy(parseEther("0.01")); // 0.01 ETH per credit
    await market.waitForDeployment();

    const tokenAddr = await market.token();
    token = await ethers.getContractAt("EnergyCreditToken", tokenAddr);
  });

  it("Admin can register producer", async function () {
    await market.connect(admin).registerProducer(producer.address);
    expect(await market.isProducer(producer.address)).to.equal(true);
  });

  it("Producer can mint credits", async function () {
    await market.connect(admin).registerProducer(producer.address);
    await market.connect(producer).mintCredits(100);
    expect(await token.balanceOf(producer.address)).to.equal(100);
  });

  it("Buyer can purchase credits", async function () {
    const cost = parseEther("0.05"); // buying 5 credits
    await expect(
      market.connect(buyer).buyCredits(5, { value: cost })
    ).to.emit(market, "CreditsPurchased");
    expect(await token.balanceOf(buyer.address)).to.equal(5);
  });

  it("Buyer can redeem credits", async function () {
    const cost = parseEther("0.05");
    await market.connect(buyer).buyCredits(5, { value: cost });
    await expect(market.connect(buyer).redeemCredits(5)).to.emit(
      market,
      "CreditsRedeemed"
    );
    expect(await token.balanceOf(buyer.address)).to.equal(0);
  });

  it("Admin can update price", async function () {
    await expect(
      market.connect(admin).updatePrice(parseEther("0.02"))
    ).to.emit(market, "PriceUpdated").withArgs(parseEther("0.02"));
    expect(await market.pricePerCredit()).to.equal(parseEther("0.02"));
  });

  it("Refunds excess payment when buying credits", async function () {
    const cost = parseEther("0.05");
    const overpay = parseEther("0.1"); // buyer pays more than required
  
    const balanceBefore = await ethers.provider.getBalance(buyer.address);
  
    const tx = await market.connect(buyer).buyCredits(5, { value: overpay });
    const receipt = await tx.wait();
  
    const gasUsed = receipt.gasUsed * receipt.gasPrice; // bigint
    const balanceAfter = await ethers.provider.getBalance(buyer.address);
  
    const expectedBalance = balanceBefore - cost - gasUsed;
    expect(balanceAfter).to.be.closeTo(expectedBalance, parseEther("0.001"));
  });  

  it("Redeem credits should revert if balance insufficient", async function () {
    await expect(
      market.connect(buyer).redeemCredits(10)
    ).to.be.revertedWith("Insufficient credits");
  });
});
```

#### Test result

![output-q2-test.png](./output-q2-test.png)  

#### Failed-then-fixed

```solidity
/// @notice Redeem credits (burn them)
function redeemCredits(uint256 amount) external {
    require(token.balanceOf(msg.sender) >= amount, "Insufficient credits"); // Fix

    token.burn(msg.sender, amount);
    totalRedeemed += amount;
    emit CreditsRedeemed(msg.sender, amount);
}
```

#### Vulnerability Report Table

| Vulnerability	| Description | Severity | Fix |
|---|---|---|---|
| Reentrancy (reentrancy-benign) | Detection of the reentrancy bug. Only report reentrancy that acts as a double call (see reentrancy-eth, reentrancy-no-eth). | Low | Move event emission and state updates **before** external calls, ensuring atomic consistency. |
| Reentrancy (reentrancy-events) | Detects reentrancies that allow manipulation of the order or value of events. | Low | Move event emission and state updates **before** external calls, ensuring atomic consistency. |
| State variables that could be declared immutable | State variables that are not updated following deployment should be declared immutable to save gas. | Optimization | Add the immutable attribute to state variables that never change or are set only in the constructor. |

#### Deployment

[0x403416165FfFF93116b57E3419993EeFA2759a7f](https://sepolia.etherscan.io/address/0x403416165FfFF93116b57E3419993EeFA2759a7f)

### Q3: Decentralized Treasury Management

#### Test cases

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title HeavyReceiver
/// @notice A contract with a heavy receive() function that writes to storage.
///         This simulates a recipient that requires more than 2300 gas,
///         which will cause .transfer() to fail (DoS vulnerability).
contract HeavyReceiver {
    uint256 public x;

    receive() external payable {
        // Writing to storage consumes more than 2300 gas
        x++;
    }
}
```
```ts
import { expect } from "chai";
import { ethers } from "hardhat";
import { parseEther } from "ethers";

describe("TreasuryDAO", function () {
  let dao: any;
  let token: any;
  let admin: any;
  let voter1: any;
  let voter2: any;
  let recipient: any;

  beforeEach(async function () {
    [admin, voter1, voter2, recipient] = await ethers.getSigners();

    // Deploy governance token
    const Token = await ethers.getContractFactory("GovernanceToken");
    token = await Token.connect(admin).deploy();
    await token.waitForDeployment();

    // Deploy DAO with initial treasury funds
    const DAO = await ethers.getContractFactory("TreasuryDAO");
    dao = await DAO.connect(admin).deploy(await token.getAddress(), { value: parseEther("10") });
    await dao.waitForDeployment();
  });

  it("should allow proposer with voting power to create proposal", async function () {
    await token.connect(admin).transfer(voter1.address, parseEther("100"));
    await token.connect(voter1).delegate(voter1.address);

    await expect(
      dao.connect(voter1).proposeTransfer(recipient.address, parseEther("1"), "Fund project A")
    ).to.emit(dao, "ProposalCreated");
  });

  it("should revert if proposer has no voting power", async function () {
    const outsider = (await ethers.getSigners())[4];
    await expect(
      dao.connect(outsider).proposeTransfer(recipient.address, parseEther("1"), "Invalid proposal")
    ).to.be.revertedWith("No voting power");
  });

  it("should allow voting and execute transfer when majority yes", async function () {
    // Give voter1 majority voting power (> 50% of total supply)
    await token.connect(admin).transfer(voter1.address, parseEther("600000"));
    await token.connect(voter1).delegate(voter1.address);

    await dao.connect(voter1).proposeTransfer(recipient.address, parseEther("1"), "Fund project A");

    await expect(dao.connect(voter1).vote(1, true)).to.emit(dao, "TransferExecuted");

    const balance = await ethers.provider.getBalance(recipient.address);
    expect(balance).to.be.gte(parseEther("1"));
  });

  it("should reject proposal when majority no", async function () {
    await token.connect(admin).transfer(voter1.address, parseEther("600000"));
    await token.connect(voter1).delegate(voter1.address);

    await dao.connect(voter1).proposeTransfer(recipient.address, parseEther("1"), "Fund project B");

    await dao.connect(voter1).vote(1, false);

    const proposal = await dao.getProposal(1);
    expect(proposal.status).to.equal(2); // Rejected
  });

  it("should revert if voter votes twice", async function () {
    // Assign small voting power so proposal remains open after first vote
    await token.connect(admin).transfer(voter1.address, parseEther("100"));
    await token.connect(voter1).delegate(voter1.address);

    await dao.connect(voter1).proposeTransfer(recipient.address, parseEther("1"), "Fund project C");
    await dao.connect(voter1).vote(1, true);

    await expect(dao.connect(voter1).vote(1, true)).to.be.revertedWith("Already voted");
  });

  it("transfer DoS with heavy receiver", async function () {
    // Deploy HeavyReceiver contract
    const HeavyReceiver = await ethers.getContractFactory("HeavyReceiver");
    const heavy = await HeavyReceiver.deploy();
    await heavy.waitForDeployment();

    // Give voter1 majority voting power
    await token.connect(admin).transfer(voter1.address, parseEther("600000"));
    await token.connect(voter1).delegate(voter1.address);

    // Create proposal to send funds to HeavyReceiver
    await dao.connect(voter1).proposeTransfer(await heavy.getAddress(), parseEther("1"), "Pay heavy receiver");

    // Expect execution to fail in unpatched contract (transfer gas limit)
    // After fix (using call instead of transfer), this test will pass
    await expect(dao.connect(voter1).vote(1, true)).to.emit(dao, "TransferExecuted");

    // Verify HeavyReceiver received funds (only works after fix)
    const bal = await ethers.provider.getBalance(await heavy.getAddress());
    expect(bal).to.equal(parseEther("1"));
  });

  it("should revert if no voting power", async function () {
    const outsider = (await ethers.getSigners())[5];
    await token.connect(admin).transfer(voter1.address, parseEther("600000"));
    await token.connect(voter1).delegate(voter1.address);

    await dao.connect(voter1).proposeTransfer(recipient.address, parseEther("1"), "Fund project D");

    await expect(
      dao.connect(outsider).vote(1, true)
    ).to.be.revertedWith("No voting power at snapshot");
  });
});
```

#### Test result

![output-q3-test.png](./output-q3-test.png)  

#### Failed-then-fixed

```solidity
// Internal function to execute a transfer once approved
function _executeTransfer(uint256 proposalId) internal {
    Proposal storage prop = proposals[proposalId];
    require(prop.status == ProposalStatus.Voting, "Not executable");

    prop.status = ProposalStatus.Executed;
    // payable(prop.to).transfer(prop.amount);
    (bool ok, ) = payable(prop.to).call{ value: prop.amount }(""); // Fix
    require(ok, "Transfer failed"); // Fix

    emit TransferExecuted(proposalId, prop.to, prop.amount);
}
```

#### Vulnerability Report Table

| Vulnerability	| Description | Severity | Fix |
|---|---|---|---|
| Reentrancy (reentrancy-events) | Detects reentrancies that allow manipulation of the order or value of events. | Low | Move event emission and state updates **before** external calls, ensuring atomic consistency. |
| Low-level calls | The use of low-level calls is error-prone. Low-level calls do not check for code existence or call success. | Informational | Avoid low-level calls. Check the call success. If the call is meant for a contract, check for code existence. |
| State variables that could be declared immutable | State variables that are not updated following deployment should be declared immutable to save gas. | Optimization | Add the immutable attribute to state variables that never change or are set only in the constructor. |

#### Deployment

[0xFd2e0a95fF361a036BD355C943b1555c821eA4b9](https://sepolia.etherscan.io/address/0xFd2e0a95fF361a036BD355C943b1555c821eA4b9)  

[0x07E0D96F266264BF4035B3732e27b4dB2Fb6ECdE](https://sepolia.etherscan.io/address/0x07E0D96F266264BF4035B3732e27b4dB2Fb6ECdE)

### Q4: Multi-Signature Escrow System

#### Test cases

```ts
import { expect } from "chai";
import { ethers } from "hardhat";
import { parseEther } from "ethers";

describe("MultiSigEscrow", function () {
  let escrow: any;
  let buyer: any;
  let seller: any;
  let mediator: any;
  let outsider: any;

  beforeEach(async function () {
    [buyer, seller, mediator, outsider] = await ethers.getSigners();

    const Escrow = await ethers.getContractFactory("MultiSigEscrow");
    escrow = await Escrow.deploy(buyer.address, seller.address, mediator.address);
    await escrow.waitForDeployment();
  });

  it("should allow buyer to deposit funds", async function () {
    await expect(
      escrow.connect(buyer).deposit({ value: parseEther("1") })
    ).to.emit(escrow, "Deposited").withArgs(buyer.address, parseEther("1"));

    const amount = await escrow.depositAmount();
    expect(amount).to.equal(parseEther("1"));
  });

  it("should revert if non-buyer tries to deposit", async function () {
    await expect(
      escrow.connect(seller).deposit({ value: parseEther("1") })
    ).to.be.revertedWith("Only buyer can deposit");
  });

  it("should allow participants to approve release", async function () {
    await escrow.connect(buyer).deposit({ value: parseEther("1") });

    await expect(escrow.connect(buyer).approveRelease())
      .to.emit(escrow, "Approved")
      .withArgs(buyer.address, 1);

    await expect(escrow.connect(seller).approveRelease())
      .to.emit(escrow, "Approved")
      .withArgs(seller.address, 2);

    const status = await escrow.status();
    expect(status).to.equal(1); // Approved
  });

  it("should revert if participant approves twice", async function () {
    await escrow.connect(buyer).deposit({ value: parseEther("1") });
    await escrow.connect(buyer).approveRelease();

    await expect(escrow.connect(buyer).approveRelease()).to.be.revertedWith("Already approved");
  });

  it("should finalize release after 2 approvals", async function () {
    await escrow.connect(buyer).deposit({ value: parseEther("1") });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    await expect(escrow.connect(mediator).finalizeRelease())
      .to.emit(escrow, "Released")
      .withArgs(seller.address, parseEther("1"));

    const status = await escrow.status();
    expect(status).to.equal(2); // Released
  });

  it("should revert finalizeRelease if not enough approvals", async function () {
    await escrow.connect(buyer).deposit({ value: parseEther("1") });
    await escrow.connect(buyer).approveRelease();

    await expect(escrow.connect(mediator).finalizeRelease()).to.be.revertedWith("Not enough approvals");
  });

  it("should return correct escrow status string", async function () {
    expect(await escrow.getEscrowStatus()).to.equal("Pending");

    await escrow.connect(buyer).deposit({ value: parseEther("1") });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    expect(await escrow.getEscrowStatus()).to.equal("Approved");

    await escrow.connect(mediator).finalizeRelease();
    expect(await escrow.getEscrowStatus()).to.equal("Funds Released");
  });

  it("failed-then-fixed: outsider can finalize release", async function () {
    // Arrange: deposit and reach Approved state via two approvals
    await escrow.connect(buyer).deposit({ value: parseEther("1") });
    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    // Act & Assert:
    // Vulnerable behavior: outsider (not buyer/seller/mediator) can finalize successfully.
    await expect(
      escrow.connect(outsider).finalizeRelease()
    ).to.be.revertedWith("Not authorized");
  });
});

```

#### Test result

![output-q4-test.png](./output-q4-test.png)  

#### Failed-then-fixed

```solidity
/// @notice Releases funds to seller if at least 2 approvals are received
function finalizeRelease() external onlyParticipant { // Fix: onlyParticipant 
    require(status == EscrowStatus.Approved, "Not enough approvals");
    require(depositAmount > 0, "No funds");

    uint256 amount = depositAmount;
    depositAmount = 0;
    status = EscrowStatus.Released;

    payable(seller).transfer(amount);
    emit Released(seller, amount);
}
```

#### Vulnerability Report Table

| Vulnerability	| Description | Severity | Fix |
|---|---|---|---|
| Missing zero address validation | Detect missing zero address validation. | Low | Check that the address is not zero. |
| Reentrancy (reentrancy-unlimited-gas) | Detection of the reentrancy bug. Only report reentrancy that is based on transfer or send. | Informational | Move event emission and state updates **before** external calls, ensuring atomic consistency. |
| State variables that could be declared immutable | State variables that are not updated following deployment should be declared immutable to save gas. | Optimization | Add the immutable attribute to state variables that never change or are set only in the constructor. |

#### Deployment

[0x0509bB2ED47A7E835d60B3e04DC4dbc52F845a26](https://sepolia.etherscan.io/address/0x0509bB2ED47A7E835d60B3e04DC4dbc52F845a26)


## Problem 2 : NFT-Based Influencer Reputation Platform

### Deployment

- ReputationManager [0x6949ee24bb29Fc598db9d6609e56910cf7fDA0a4](https://sepolia.etherscan.io/address/0x6949ee24bb29Fc598db9d6609e56910cf7fDA0a4)

- InfluencerNFT [0xc5bA1190fC3481447df513EC60A9EAA0c1Fc0345](https://sepolia.etherscan.io/address/0xc5bA1190fC3481447df513EC60A9EAA0c1Fc0345)

- FanToken [0xEa91b0917b17A61e8F2939743Cc572572E8d6F80](https://sepolia.etherscan.io/address/0xEa91b0917b17A61e8F2939743Cc572572E8d6F80)

### Metadata JSON samples

```json
{
  "name": "DJ Aurora",
  "description": "Electronic music producer and live performer.",
  "image": "ipfs://QmExampleHashForAvatarImage",
  "attributes": [
    { "trait_type": "Category", "value": "Music" },
    { "trait_type": "Tier", "value": "Silver" },
    { "trait_type": "Score", "value": 1250 },
    { "trait_type": "Platform", "value": "Spotify" }
  ]
}
```

### Description

#### Business Logic Flow
1. Creator Registration
  - A registrar mints an InfluencerNFT for a creator, storing their profile metadata.
  - Each creator can only mint one NFT.

2. Fan Engagement
  - Fans acquire FanTokens (minted by authorized minters).
  - Fans call boost() to burn tokens and increase a creator’s score.
  - Each token burned adds one point to the creator’s score in ReputationManager.

3. Score Management
  - ReputationManager tracks scores per creator.
  - Only contracts or accounts with ORACLE_ROLE can call updateScore.
  - FanToken must be granted this role to interact with ReputationManager.

4. Tier Progression
  - ReputationManager computes tiers based on thresholds:
    - Bronze: default tier for scores below Silver threshold.
    - Silver: score ≥ silverThreshold.
    - Gold: score ≥ goldThreshold.
  - Thresholds must satisfy silverThreshold > 0 and silverThreshold ≤ goldThreshold.
  - When a creator crosses a threshold, a TierChanged event is emitted.


## Problem 3

See `problem3_21093529.ipynb`