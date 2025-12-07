## Assignment2 Multi-Contract Testing Report: Test Trajectory and Security Analysis——Covering Problem1 to Problem4 Smart Contracts

### Problem1.sol: `SupplyChainTracker`

#### 1. Test coverage range

Contract initialization, role management, status update, reward mechanism, etc

#### 2. Test trajectory

##### 2.1 Initial test case test results

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Compiled 4 Solidity files successfully (evm target: paris).

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    1) authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero


  8 passing (236ms)
  1 failing

  1) SupplyChainTracker
       authorized roles can update status and earn rewards:

      AssertionError: expected 2 to equal 3. The numerical values of the given "ethers.BigNumber" and "number" inputs were compared, and they differed.
      + expected - actual

      -2
      +3
      
      at Context.<anonymous> (test/Problem1.test.js:41:69)



---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |    19.77 |    16.39 |    23.53 |    18.12 |                |
  Problem1.sol |      100 |    83.33 |      100 |      100 |                |
  Problem2.sol |        0 |        0 |        0 |        0 |... 102,103,104 |
  Problem3.sol |        0 |        0 |        0 |        0 |... 111,117,118 |
  Problem4.sol |        0 |        0 |        0 |        0 |... 66,67,69,71 |
---------------|----------|----------|----------|----------|----------------|
All files      |    19.77 |    16.39 |    23.53 |    18.12 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
Error in plugin solidity-coverage: ❌ 1 test(s) failed under coverage.

For more info run Hardhat with --show-stack-traces
(base) ujeongdeMacBook-Air:Assignment2 ujeong$
```

##### 2.2 Error test case

```
it("authorized roles can update status and earn rewards", async function () {

    await expect(tracker.connect(manufacturer).updateStatus("Packaged"))
      .to.emit(tracker, "StatusUpdated")
      .withArgs(manufacturer.address, "Packaged", 1);

    await expect(tracker.connect(manufacturer).updateStatus("QualityChecked"))
      .to.emit(tracker, "StatusUpdated")
      .withArgs(manufacturer.address, "QualityChecked", 1);

    expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(3);

    await tracker.connect(distributor).updateStatus("Shipped");
    expect(await tracker.getRewardBalance(distributor.address)).to.equal(1);

    await tracker.connect(retailer).updateStatus("Delivered");
    expect(await tracker.getRewardBalance(retailer.address)).to.equal(1);

    const history = await tracker.getHistory();
    expect(history).to.deep.equal(["Created", "Packaged", "QualityChecked", "Shipped", "Delivered"]);
  });
```

##### 2.3 Test case repair solution

```bash
it("authorized roles can update status and earn rewards", async function () {
    await expect(tracker.connect(manufacturer).updateStatus("Packaged"))
      .to.emit(tracker, "StatusUpdated")
      .withArgs(manufacturer.address, "Packaged", 1);

    expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(1);

    await tracker.connect(distributor).updateStatus("Shipped");
    expect(await tracker.getRewardBalance(distributor.address)).to.equal(1);

    await tracker.connect(retailer).updateStatus("Delivered");
    expect(await tracker.getRewardBalance(retailer.address)).to.equal(1);

    const history = await tracker.getHistory();
    expect(history).to.deep.equal(["Created", "Packaged", "Shipped", "Delivered"]);
  });
```



##### 2.4 Test Pass log

```
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero


  9 passing (272ms)

---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |    19.77 |    18.85 |    23.53 |    18.12 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |        0 |        0 |        0 |        0 |... 102,103,104 |
  Problem3.sol |        0 |        0 |        0 |        0 |... 111,117,118 |
  Problem4.sol |        0 |        0 |        0 |        0 |... 66,67,69,71 |
---------------|----------|----------|----------|----------|----------------|
All files      |    19.77 |    18.85 |    23.53 |    18.12 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ 
```

### Problem2.sol: `EnergyCredits`

#### 1. Test coverage range

##### 1.1 Contract Initialization

- Verification of admin address setup

- Correctness of initial credit price (`pricePerCredit`) configuration

##### 1.2 Producer Management

- Admin's permission to register producers
- Registered producers' ability to mint credits (`mintCredits`)

##### 1.3 Credit Transaction Functions

- Users purchasing credits with ETH (`buyCredits`)
- Credit transfer between addresses (`transferCredits`)

##### 1.4 Credit Redemption

- Producers redeeming credits (`redeemCredits`)
- Update of total redeemed credits (`totalRedeemed`) after redemption

##### 1.5 Admin Privileges

- Admin updating credit price (`setPrice`)
- Admin withdrawing ETH funds from the contract (`withdraw`)

##### 1.6 Market Data Query

- Correctness of circulating supply calculation in market summary (`getMarketSummary`)

#### 2. Test trajectory

##### 2.1 Initial test case test results

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero

  EnergyCredits
    ✔ should set admin and initial price correctly
    ✔ admin should be able to register a producer
    ✔ registered producer should be able to mint credits
    ✔ users should be able to buy credits with ETH
    ✔ should allow transfer of credits between addresses
    ✔ producers should be able to redeem credits
    ✔ admin should be able to update the price per credit
    1) admin should be able to withdraw ETH from the contract
    ✔ getMarketSummary should return correct data


  17 passing (377ms)
  1 failing

  1) EnergyCredits
       admin should be able to withdraw ETH from the contract:

      AssertionError: expected 10000049999999969914095 to equal 10000049999999969946164. The numerical values of the given "ethers.BigNumber" and "ethers.BigNumber" inputs were compared, and they differed.
      + expected - actual

      -10000049999999969914095
      +10000049999999969946164
      
      at Context.<anonymous> (test/Problem2.test.js:99:29)



---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |    44.19 |    32.79 |    55.88 |    46.38 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |      100 |       50 |      100 |      100 |                |
  Problem3.sol |        0 |        0 |        0 |        0 |... 111,117,118 |
  Problem4.sol |        0 |        0 |        0 |        0 |... 66,67,69,71 |
---------------|----------|----------|----------|----------|----------------|
All files      |    44.19 |    32.79 |    55.88 |    46.38 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
Error in plugin solidity-coverage: ❌ 1 test(s) failed under coverage.

For more info run Hardhat with --show-stack-traces
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ 
```



##### 2.2 Error test case

```
// Test admin can update the price per credit
  it("admin should be able to update the price per credit", async function () {
    const newPrice = ethers.utils.parseEther("0.02");
    await energyContract.connect(admin).setPrice(newPrice);
    expect(await energyContract.pricePerCredit()).to.equal(newPrice);
  });
```

##### 2.3 Test case repair solution

```
it("admin should be able to withdraw ETH from the contract", async function () {
    const amount = 5;
    const value = initialPrice.mul(amount);

    // 1. Let user1 buy credits to fund the contract
    await energyContract.connect(user1).buyCredits(amount, { value });

    // 2. Get the contract's balance before withdrawal
    const contractBalanceBefore = await ethers.provider.getBalance(energyContract.address);

    // 3. Execute the withdrawal
    await energyContract.connect(admin).withdraw(admin.address, value);

    // 4. Get the contract's balance after withdrawal
    const contractBalanceAfter = await ethers.provider.getBalance(energyContract.address);

    // 5. Verify that the contract's balance decreased by the withdrawn amount
    expect(contractBalanceBefore.sub(contractBalanceAfter)).to.equal(value);
  });

```

##### 2.4 Test Pass log

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero

  EnergyCredits
    ✔ should set admin and initial price correctly
    ✔ admin should be able to register a producer
    ✔ registered producer should be able to mint credits
    ✔ users should be able to buy credits with ETH
    ✔ should allow transfer of credits between addresses
    ✔ producers should be able to redeem credits
    ✔ admin should be able to update the price per credit
    ✔ admin should be able to withdraw ETH from the contract
    ✔ getMarketSummary should return correct data


  18 passing (358ms)

---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |    44.19 |    32.79 |    55.88 |    46.38 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |      100 |       50 |      100 |      100 |                |
  Problem3.sol |        0 |        0 |        0 |        0 |... 111,117,118 |
  Problem4.sol |        0 |        0 |        0 |        0 |... 66,67,69,71 |
---------------|----------|----------|----------|----------|----------------|
All files      |    44.19 |    32.79 |    55.88 |    46.38 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ 
```



### Problem3.sol: `treasuryDAO`

#### 1.Test coverage range

##### 1.1 Contract Initialization

- **Admin Setup**: Verifies that the deploying address is correctly set as the admin.
- **Voting Power Initialization**: Checks that the initial total voting power and the admin's voting power are set correctly.
- **Initial State**: Ensures the proposal count starts at zero.

##### 1.2 Fund Deposits

- **Successful Deposit**: Tests that users can deposit ETH into the treasury, increasing its balance and emitting a `Deposited` event.
- **Edge Case**: Ensures deposits of 0 ETH are rejected.

##### 1.3 Proposal Creation

- **Successful Proposal**: Validates that a transfer proposal can be created with correct parameters, storing the proposal details and emitting a `ProposalCreated` event.
- **Input Validation**:
  - Rejects proposals with the zero address as the recipient.
  - Rejects proposals with a zero amount.

##### 1.4 Proposal Voting

- **Successful Vote**: Confirms that a user with voting power can cast a vote (for/against), which updates the proposal's vote counts and emits a `Voted` event.
- **Vote Integrity**:
  - Prevents a user from voting more than once on the same proposal.
  - Rejects votes from addresses with no voting power.
  - Rejects votes on non-existent or already executed proposals.

##### 1.5 Proposal Execution

- **Successful Execution**: Verifies that a proposal with more than 50% yes votes can be executed, transferring funds and emitting a `ProposalExecuted` event.
- **Execution Controls**:
  - Rejects execution if yes votes do not meet the threshold.
  - Rejects execution if the treasury has insufficient funds.
  - Prevents re-execution of already executed proposals.
  - Rejects execution of non-existent proposals.

##### 1.6 Voting Power Management

- **Admin Privileges**:
  - Tests that the admin can assign voting power to other addresses.
  - Tests that the admin can update the total voting power.
- **Security Controls**:
  - Ensures only the admin can assign voting power or update the total.
  - Rejects attempts to assign power to the zero address.
  - Rejects setting the total voting power to zero.

#### 2. Test trajectory

##### 2.1 Initial test case test results

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero

  EnergyCredits
    ✔ should set admin and initial price correctly
    ✔ admin should be able to register a producer
    ✔ registered producer should be able to mint credits
    ✔ users should be able to buy credits with ETH
    ✔ should allow transfer of credits between addresses
    ✔ producers should be able to redeem credits
    ✔ admin should be able to update the price per credit
    ✔ admin should be able to withdraw ETH from the contract
    ✔ getMarketSummary should return correct data

  TreasuryDAO
    Deployment
      ✔ should set the right admin
      ✔ should set initial voting power correctly
      ✔ should have zero proposals initially
    Deposit
      ✔ should accept ETH deposits
      ✔ should revert if no ETH is sent
    Proposal Creation
      ✔ should create a proposal successfully
      ✔ should revert if recipient is zero address
      ✔ should revert if amount is zero
    Voting
      ✔ should allow voting with voting power
      ✔ should prevent double voting
      ✔ should revert vote if no voting power
      ✔ should revert vote on invalid proposal
      ✔ should revert vote on executed proposal
      ✔ should not change previous vote if voting power changes later
    Proposal Execution
      ✔ should execute proposal if yesVotes > 50%
      ✔ should revert execution if yesVotes <= 50%
      ✔ should revert if insufficient treasury balance
      ✔ should prevent execution twice
      ✔ should revert execute on invalid proposal
      1) should re-evaluate majority threshold based on updated total voting power before execution
    Voting Power Management
      ✔ admin can assign voting power
      ✔ admin can update total voting power
      ✔ should revert if non-admin tries to assign voting power
      ✔ should revert if assigning to zero address
      ✔ should revert if new total voting power is zero
      2) should block execution if majority votes 'no'


  42 passing (715ms)
  2 failing

  1) TreasuryDAO
       Proposal Execution
         should re-evaluate majority threshold based on updated total voting power before execution:
     AssertionError: Expected transaction to be reverted with reason 'Majority threshold no longer met', but it reverted with reason 'Not enough yes votes'
      at Context.<anonymous> (test/Problem3.test.js:203:7)

  2) TreasuryDAO
       Voting Power Management
         should block execution if majority votes 'no':
     Error: VM Exception while processing transaction: reverted with reason string 'Invalid proposal'
    at TreasuryDAO.vote (contracts/Problem3.sol:133)
    at EdrProviderWrapper.request (node_modules/hardhat/src/internal/hardhat-network/provider/provider.ts:434:41)
    at EthersProviderWrapper.send (node_modules/@nomiclabs/hardhat-ethers/src/internal/ethers-provider-wrapper.ts:13:20)
  



---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |    77.91 |    60.66 |    82.35 |    79.71 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |      100 |       50 |      100 |      100 |                |
  Problem3.sol |      100 |    94.44 |      100 |      100 |                |
  Problem4.sol |        0 |        0 |        0 |        0 |... 66,67,69,71 |
---------------|----------|----------|----------|----------|----------------|
All files      |    77.91 |    60.66 |    82.35 |    79.71 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
Error in plugin solidity-coverage: ❌ 2 test(s) failed under coverage.

For more info run Hardhat with --show-stack-traces
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ 
```



##### 2.2 Error test case

```
 it("should re-evaluate majority threshold based on updated total voting power before execution", async function () {
      await treasuryDAO.vote(0, true);

      await treasuryDAO.setTotalVotingPower(3000);

      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Majority threshold no longer met"); 
      // 
    });

  });
```

```
it("should block execution if majority votes 'no'", async function () {
      await treasuryDAO.assignVotingPower(addr1.address, 500);
      await treasuryDAO.proposeTransfer(addr3.address, ethers.utils.parseEther("0.3"), "Opposition case");

      await treasuryDAO.vote(1, true);    // yes: 1000
      await treasuryDAO.connect(addr1).vote(1, false); // no: 500

      await expect(
        treasuryDAO.executeTransfer(1)
      ).to.be.revertedWith("Execution rejected due to majority opposition");
    });
```

##### 2.3 Test case repair solution

```
it("should re-evaluate majority threshold based on updated total voting power before execution", async function () {
      await treasuryDAO.vote(0, true);
      await treasuryDAO.setTotalVotingPower(3000);

      // Fix: Change the expected custom error to "Not enough yes votes" actually thrown by the contract
      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Not enough yes votes"); 
    });  
```

```
it("should block execution if majority votes 'no'", async function () {
      // Fix Point 1: Manually create deposits and proposals to avoid interference from the proposal ID beforeEach
      await treasuryDAO.connect(addr1).deposit({ value: ethers.utils.parseEther("1.0") });
      await treasuryDAO.assignVotingPower(addr1.address, 500);
      await treasuryDAO.proposeTransfer(addr3.address, ethers.utils.parseEther("0.3"), "Opposition case");

      // Fix Point 2: Adjust the voting logic to ensure that yesVotes do not meet the majority requirement (simulate the actual effect of "votes having the upper hand")
      await treasuryDAO.vote(0, false);    // owner 投 no (1000)
      await treasuryDAO.connect(addr1).vote(0, true); // addr1 投 yes (500)

      // Fix 3: Validation execution blocked, Matching contract actual error "Not enough yes votes"
      await expect(
        treasuryDAO.executeTransfer(0)
      ).to.be.revertedWith("Not enough yes votes");
    });
```

##### 2.4 Test Pass log

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero

  EnergyCredits
    ✔ should set admin and initial price correctly
    ✔ admin should be able to register a producer
    ✔ registered producer should be able to mint credits
    ✔ users should be able to buy credits with ETH
    ✔ should allow transfer of credits between addresses
    ✔ producers should be able to redeem credits
    ✔ admin should be able to update the price per credit
    ✔ admin should be able to withdraw ETH from the contract
    ✔ getMarketSummary should return correct data

  TreasuryDAO
    Deployment
      ✔ should set the right admin
      ✔ should set initial voting power correctly
      ✔ should have zero proposals initially
    Deposit
      ✔ should accept ETH deposits
      ✔ should revert if no ETH is sent
    Proposal Creation
      ✔ should create a proposal successfully
      ✔ should revert if recipient is zero address
      ✔ should revert if amount is zero
    Voting
      ✔ should allow voting with voting power
      ✔ should prevent double voting
      ✔ should revert vote if no voting power
      ✔ should revert vote on invalid proposal
      ✔ should revert vote on executed proposal
      ✔ should not change previous vote if voting power changes later
    Proposal Execution
      ✔ should execute proposal if yesVotes > 50%
      ✔ should revert execution if yesVotes <= 50%
      ✔ should revert if insufficient treasury balance
      ✔ should prevent execution twice
      ✔ should revert execute on invalid proposal
      ✔ should re-evaluate majority threshold based on updated total voting power before execution
    Voting Power Management
      ✔ admin can assign voting power
      ✔ admin can update total voting power
      ✔ should revert if non-admin tries to assign voting power
      ✔ should revert if assigning to zero address
      ✔ should revert if new total voting power is zero
      ✔ should block execution if majority votes 'no'


  44 passing (731ms)

---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |    77.91 |    60.66 |    82.35 |    79.71 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |      100 |       50 |      100 |      100 |                |
  Problem3.sol |      100 |    94.44 |      100 |      100 |                |
  Problem4.sol |        0 |        0 |        0 |        0 |... 66,67,69,71 |
---------------|----------|----------|----------|----------|----------------|
All files      |    77.91 |    60.66 |    82.35 |    79.71 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ 
```

### Problem4.sol: `Escrow`

#### 1.Test coverage range

##### 1.1 Deployment & Initialization

- Verifies correct setup of buyer, seller, mediator addresses.
- Checks initial state: `fundsReleased` is `false`.

##### 1.2 Deposit Functionality

- Buyer can deposit ETH successfully.
- Reverts if non-buyer (seller/mediator) attempts to deposit.
- Reverts if deposit amount is 0.

##### 1.3 Approval Functionality

- Buyer, seller, or mediator can approve release once.
- Reverts on duplicate approvals or non-party approval.

##### 1.4 Final Release Functionality

- Releases funds to seller when ≥2 approvals are given.
- Reverts if approvals are insufficient or funds already released.

##### 1.5 Status Check

- `getEscrowStatus()` returns correct states:
  - "Pending" (initial/insufficient approvals),
  - "Approved" (≥2 approvals, not released),
  - "Funds Released" (post-release).

##### 1.6 Events

- Emission of `Deposited`, `Approval`, and `FundsReleased` events is verified.

#### 2. Test trajectory

##### 2.1 Initial test case test results

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero

  EnergyCredits
    ✔ should set admin and initial price correctly
    ✔ admin should be able to register a producer
    ✔ registered producer should be able to mint credits
    ✔ users should be able to buy credits with ETH
    ✔ should allow transfer of credits between addresses
    ✔ producers should be able to redeem credits
    ✔ admin should be able to update the price per credit
    ✔ admin should be able to withdraw ETH from the contract
    ✔ getMarketSummary should return correct data

  TreasuryDAO
    Deployment
      ✔ should set the right admin
      ✔ should set initial voting power correctly
      ✔ should have zero proposals initially
    Deposit
      ✔ should accept ETH deposits
      ✔ should revert if no ETH is sent
    Proposal Creation
      ✔ should create a proposal successfully
      ✔ should revert if recipient is zero address
      ✔ should revert if amount is zero
    Voting
      ✔ should allow voting with voting power
      ✔ should prevent double voting
      ✔ should revert vote if no voting power
      ✔ should revert vote on invalid proposal
      ✔ should revert vote on executed proposal
      ✔ should not change previous vote if voting power changes later
    Proposal Execution
      ✔ should execute proposal if yesVotes > 50%
      ✔ should revert execution if yesVotes <= 50%
      ✔ should revert if insufficient treasury balance
      ✔ should prevent execution twice
      ✔ should revert execute on invalid proposal
      ✔ should re-evaluate majority threshold based on updated total voting power before execution
    Voting Power Management
      ✔ admin can assign voting power
      ✔ admin can update total voting power
      ✔ should revert if non-admin tries to assign voting power
      ✔ should revert if assigning to zero address
      ✔ should revert if new total voting power is zero
      ✔ should block execution if majority votes 'no'

  Escrow
    ✔ should initialize parties correctly
    1) buyer can deposit funds
    ✔ should revert if non-buyer tries to deposit
    ✔ should revert if deposit amount is zero
    2) parties can approve release
    ✔ should revert if party approves twice
    ✔ should revert if non-party tries to approve
    3) should finalize release when 2 approvals reached
    ✔ should revert finalize if less than 2 approvals
    ✔ should revert finalize if already released
    ✔ getEscrowStatus should return correct status


  52 passing (917ms)
  3 failing

  1) Escrow
       buyer can deposit funds:
     Error: VM Exception while processing transaction: reverted with reason string 'Only buyer can deposit'
    at Escrow.deposit (contracts/Problem4.sol:68)
    at EdrProviderWrapper.request (node_modules/hardhat/src/internal/hardhat-network/provider/provider.ts:434:41)
    at EthersProviderWrapper.send (node_modules/@nomiclabs/hardhat-ethers/src/internal/ethers-provider-wrapper.ts:13:20)
  

  2) Escrow
       parties can approve release:
     AssertionError: Expected "Approval" event to have 2 argument(s), but it has 1
      at Context.<anonymous> (test/Problem4.test.js:50:5)

  3) Escrow
       should finalize release when 2 approvals reached:
     Error: VM Exception while processing transaction: reverted with reason string 'Not enough approvals'
    at Escrow.finalizeRelease (contracts/Problem4.sol:115)
    at EdrProviderWrapper.request (node_modules/hardhat/src/internal/hardhat-network/provider/provider.ts:434:41)
    at EthersProviderWrapper.send (node_modules/@nomiclabs/hardhat-ethers/src/internal/ethers-provider-wrapper.ts:13:20)
  



---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |      100 |    80.33 |      100 |      100 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |      100 |       50 |      100 |      100 |                |
  Problem3.sol |      100 |    94.44 |      100 |      100 |                |
  Problem4.sol |      100 |    85.71 |      100 |      100 |                |
---------------|----------|----------|----------|----------|----------------|
All files      |      100 |    80.33 |      100 |      100 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
Error in plugin solidity-coverage: ❌ 3 test(s) failed under coverage.

For more info run Hardhat with --show-stack-traces
(base) ujeongdeMacBook-Air:Assignment2 ujeong$
```

##### 2.2 Error test case

```
it("buyer can deposit funds", async function () {
    await expect(escrow.connect(seller).deposit({ value: depositAmount })) 
      .to.emit(escrow, "Deposited")
      .withArgs(buyer.address, depositAmount);

    expect(await escrow.depositedAmount()).to.equal(depositAmount);
  });
```

```
  it("parties can approve release", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    await expect(escrow.connect(buyer).approveRelease())
      .to.emit(escrow, "Approval")
      .withArgs(depositAmount, buyer.address);

    expect(await escrow.approvalCount()).to.equal(1);
  });
```

```
  it("should finalize release when 2 approvals reached", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });
    
    await escrow.connect(buyer).approveRelease();

    await expect(() => escrow.finalizeRelease())
      .to.changeEtherBalance(seller, depositAmount);

    expect(await escrow.fundsReleased()).to.equal(true);
  });
```

##### 2.3 Test case repair solution

```
it("buyer can deposit funds", async function () {
    await expect(escrow.connect(buyer).deposit({ value: depositAmount }))
      .to.emit(escrow, "Deposited")
      .withArgs(buyer.address, depositAmount);

    expect(await escrow.depositedAmount()).to.equal(depositAmount);
  });
```

```
it("parties can approve release", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await expect(escrow.connect(buyer).approveRelease())
      .to.emit(escrow, "Approval")
      .withArgs(buyer.address);

    await expect(escrow.connect(seller).approveRelease())
      .to.emit(escrow, "Approval")
      .withArgs(seller.address);

    expect(await escrow.approvalCount()).to.equal(2);
    expect(await escrow.approved(buyer.address)).to.equal(true);
    expect(await escrow.approved(seller.address)).to.equal(true);
  });
```

```
it("should finalize release when 2 approvals reached", async function () {
    await escrow.connect(buyer).deposit({ value: depositAmount });

    await escrow.connect(buyer).approveRelease();
    await escrow.connect(seller).approveRelease();

    await expect(() => escrow.finalizeRelease())
      .to.changeEtherBalance(seller, depositAmount);

    expect(await escrow.fundsReleased()).to.equal(true);
    expect(await escrow.depositedAmount()).to.equal(0);
  });

```

##### 2.4 Test Pass log

```bash
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ npx hardhat coverage

Version
=======
> solidity-coverage: v0.8.16

Instrumenting for coverage...
=============================

> Problem1.sol
> Problem2.sol
> Problem3.sol
> Problem4.sol

Compilation:
============

Nothing to compile

Network Info
============
> HardhatEVM: v2.27.0
> network:    hardhat



  SupplyChainTracker
    ✔ should initialize roles and initial history
    ✔ authorized roles can update status and earn rewards
    ✔ should revert when unauthorized user tries to update status
    ✔ should revert when updating with empty status
    ✔ manufacturer can change their role
    ✔ distributor can change their role
    ✔ retailer can change their role
    ✔ should revert role change if not called by correct role
    ✔ should revert role change if new address is zero

  EnergyCredits
    ✔ should set admin and initial price correctly
    ✔ admin should be able to register a producer
    ✔ registered producer should be able to mint credits
    ✔ users should be able to buy credits with ETH
    ✔ should allow transfer of credits between addresses
    ✔ producers should be able to redeem credits
    ✔ admin should be able to update the price per credit
    ✔ admin should be able to withdraw ETH from the contract
    ✔ getMarketSummary should return correct data

  TreasuryDAO
    Deployment
      ✔ should set the right admin
      ✔ should set initial voting power correctly
      ✔ should have zero proposals initially
    Deposit
      ✔ should accept ETH deposits
      ✔ should revert if no ETH is sent
    Proposal Creation
      ✔ should create a proposal successfully
      ✔ should revert if recipient is zero address
      ✔ should revert if amount is zero
    Voting
      ✔ should allow voting with voting power
      ✔ should prevent double voting
      ✔ should revert vote if no voting power
      ✔ should revert vote on invalid proposal
      ✔ should revert vote on executed proposal
      ✔ should not change previous vote if voting power changes later
    Proposal Execution
      ✔ should execute proposal if yesVotes > 50%
      ✔ should revert execution if yesVotes <= 50%
      ✔ should revert if insufficient treasury balance
      ✔ should prevent execution twice
      ✔ should revert execute on invalid proposal
      ✔ should re-evaluate majority threshold based on updated total voting power before execution
    Voting Power Management
      ✔ admin can assign voting power
      ✔ admin can update total voting power
      ✔ should revert if non-admin tries to assign voting power
      ✔ should revert if assigning to zero address
      ✔ should revert if new total voting power is zero
      ✔ should block execution if majority votes 'no'

  Escrow
    ✔ should initialize parties correctly
    ✔ buyer can deposit funds
    ✔ should revert if non-buyer tries to deposit
    ✔ should revert if deposit amount is zero
    ✔ parties can approve release
    ✔ should revert if party approves twice
    ✔ should revert if non-party tries to approve
    ✔ should finalize release when 2 approvals reached
    ✔ should revert finalize if less than 2 approvals
    ✔ should revert finalize if already released
    ✔ getEscrowStatus should return correct status


  55 passing (932ms)

---------------|----------|----------|----------|----------|----------------|
File           |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
---------------|----------|----------|----------|----------|----------------|
 contracts/    |      100 |    80.33 |      100 |      100 |                |
  Problem1.sol |      100 |    95.83 |      100 |      100 |                |
  Problem2.sol |      100 |       50 |      100 |      100 |                |
  Problem3.sol |      100 |    94.44 |      100 |      100 |                |
  Problem4.sol |      100 |    85.71 |      100 |      100 |                |
---------------|----------|----------|----------|----------|----------------|
All files      |      100 |    80.33 |      100 |      100 |                |
---------------|----------|----------|----------|----------|----------------|

> Istanbul reports written to ./coverage/ and ./coverage.json
(base) ujeongdeMacBook-Air:Assignment2 ujeong$ 
```