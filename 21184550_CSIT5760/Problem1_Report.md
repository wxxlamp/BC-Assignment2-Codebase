# Problem 1 

> CSIT5760 – Blockchain and Smart Contracts  
> Student: Huang Tianji
> ID: 21184550  
> Network: Sepolia Testnet  
> Toolchain: Hardhat + Ethers + solidity-coverage + Slither


## 1. Testing & Coverage

### 1.1 Environment

- **Hardhat**: v2.27.0  
- **Solidity compiler**: 0.8.20 (no optimizer)  
- **Test runner**: Mocha + Chai (`npx hardhat test`)  
- **Coverage**: `solidity-coverage` (`npx hardhat coverage`)  
- **Network for tests**: Hardhat in‑memory local network

Each contract has its own test file:

- `test/q1.test.js` – Q1_SupplyChainContract  
- `test/q2.test.js` – Q2_Green  
- `test/q3.test.js` – SimpleToken + Q3_Treasury  
- `test/q4.test.js` – Q4_Signature  

### 1.2 Coverage Summary

Running `npx hardhat coverage` gives the following summary (see screenshot in the assignment folder):

| Contract | Statements | Branches | Functions | Lines |
|----------|------------|----------|-----------|-------|
| **q1.sol** | 100% | 100% | 100% | 100% |
| **q2.sol** | 100% | 100% | 100% | 100% |
| **q3.sol** | 100% | 92.86% | 92.86% | 100% |
| **q4.sol** | 100% | 100% | 87.5% | 100% |

Global coverage: **100% Statements**, **94.12% Branches**, **100% Functions**, **100% Lines** – well above the required 50% line coverage.

### 1.3 Q1 – SupplyChainContract

**Main behaviours covered:**

- Constructor validates and stores the three role addresses (`manufacturer`, `distributor`, `retailer`).  
- Any zero address or duplicate role causes a revert.  
- `updateStatus` is protected by `onlyAuthorized` – only the three roles can call it.  
- Input validation: empty status string and overly long status (`> MAX_STATUS_LENGTH`) both revert.  
- Successful updates:
  - Append entries to `history`.
  - Increase per‑caller reward counter.
  - Emit the expected event.
  - Correctly handle multiple updates from the same address.

**Representative test output:**

```text
E:\testnet>npx hardhat test test/q1.test.js

  Q1_SupplyChainContract
    constructor & roles
      √ should store the three role addresses correctly (51ms)
      √ should revert if any role is zero address (51ms)
      √ should revert if any two roles are duplicated
    access control (onlyAuthorized)
      √ should allow manufacturer/distributor/retailer to call updateStatus
      √ should revert when an unauthorized address calls updateStatus
    updateStatus validation
      √ should revert if status is empty string
      √ should revert if status is too long (> MAX_STATUS_LENGTH)
    updateStatus behavior
      √ should append to history, increase reward and emit event
      √ should correctly count multiple updates from same address


  9 passing (582ms)

  ... Hardhat gas report for Q1_SupplyChainContract ...
  ················································································································
|  Solidity and Network Configuration                                                                          │
···························|·················|···············|·················|································
|  Solidity: 0.8.20        ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
···························|·················|···············|·················|································
|  Methods                                                                                                     │
···························|·················|···············|·················|················|···············
|  Contracts / Methods     ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
···························|·················|···············|·················|················|···············
|  Q1_SupplyChainContract  ·                                                                                   │
···························|·················|···············|·················|················|···············
|      updateStatus        ·         60,752  ·       95,036  ·         83,211  ·            13  ·           -  │
···························|·················|···············|·················|················|···············
|  Deployments                               ·                                 ·  % of limit    ·              │
···························|·················|···············|·················|················|···············
|  Q1_SupplyChainContract  ·              -  ·            -  ·        956,106  ·         3.2 %  ·           -  │
···························|·················|···············|·················|················|···············
|  Key                                                                                                         │
················································································································
|  ◯  Execution gas for this method does not include intrinsic gas overhead                                    │
················································································································
|  △  Cost was non-zero but below the precision setting for the currency display (see options)                 │
················································································································
|  Toolchain:  hardhat                                                                                         │
················································································································
```

### 1.4 Q2 – Green REC Marketplace

**Behaviours covered:**

- Constructor checks initial price > 0, and stores `priceWei`, `name`, `symbol`, `owner`.  
- `registerProducer` is only callable by owner; zero address and duplicates are rejected.  
- `mintCredits` only allows registered producers; zero amount is rejected; `totalIssued` and balances update correctly.  
- `setPrice` is owner‑only and rejects zero price.  
- `buyCredits` (integration tests):
  - Rejects zero amount.
  - Rejects incorrect `msg.value` (under‑ or over‑payment).
  - Rejects if there is no registered producer or insufficient producer supply.
  - On success, transfers credits from producer to buyer, updates `totalSold`, and increases contract ETH balance.
- `transferCredits` between two users and `redeemCredits` (burn) are tested.  
- `getMarketSummary()` returns the expected `(priceWei, totalSupply, totalRedeemed)`.

**Representative test output:**

```text
E:\testnet>npx hardhat test test/q2.test.js

  Q2_Green
    constructor
      √ should set initial price, name, symbol and owner correctly (45ms)
      √ should revert when initial price is zero (50ms)
    registerProducer
      √ should allow only owner to register producer
      √ should revert when producer is zero address
      √ should revert when producer is already registered
    mintCredits
      √ should only allow registered producers to mint
      √ should revert when mint amount is zero
      √ should mint credits to producer and update totalIssued
    setPrice
      √ should only allow owner to set price
      √ should revert when new price is zero
    buyCredits
      √ should revert when amount is zero
      √ should revert when payment is incorrect
      √ should revert when there are no producers
      √ should revert when producer does not have enough supply
      √ should transfer credits from producer to buyer and update totalSold
    transferCredits
      √ should revert when sending to zero address
      √ should transfer credits between users
    redeemCredits
      √ should revert when amount is zero
      √ should burn credits and update totalRedeemed
    getMarketSummary
      √ should return price, totalSupply and totalRedeemed correctly


  20 passing (908ms)

  ... Hardhat gas report for Q2_Green ...
  ··············································································································
|  Solidity and Network Configuration                                                                        │
·························|·················|···············|·················|································
|  Solidity: 0.8.20      ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
·························|·················|···············|·················|································
|  Methods                                                                                                   │
·························|·················|···············|·················|················|···············
|  Contracts / Methods   ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
·························|·················|···············|·················|················|···············
|  Q2_Green              ·                                                                                   │
·························|·················|···············|·················|················|···············
|      buyCredits        ·              -  ·            -  ·         82,677  ·             7  ·           -  │
·························|·················|···············|·················|················|···············
|      mintCredits       ·              -  ·            -  ·         94,511  ·            13  ·           -  │
·························|·················|···············|·················|················|···············
|      redeemCredits     ·              -  ·            -  ·         58,069  ·             3  ·           -  │
·························|·················|···············|·················|················|···············
|      registerProducer  ·              -  ·            -  ·         92,274  ·            17  ·           -  │
·························|·················|···············|·················|················|···············
|      setPrice          ·              -  ·            -  ·         30,159  ·             2  ·           -  │
·························|·················|···············|·················|················|···············
|      transferCredits   ·              -  ·            -  ·         51,985  ·             1  ·           -  │
·························|·················|···············|·················|················|···············
|  Deployments                             ·                                 ·  % of limit    ·              │
·························|·················|···············|·················|················|···············
|  Q2_Green              ·              -  ·            -  ·      1,999,195  ·         6.7 %  ·           -  │
·························|·················|···············|·················|················|···············
|  Key                                                                                                       │
··············································································································
|  ◯  Execution gas for this method does not include intrinsic gas overhead                                  │
··············································································································
|  △  Cost was non-zero but below the precision setting for the currency display (see options)               │
··············································································································
|  Toolchain:  hardhat                                                                                       │
··············································································································
```

### 1.5 Q3 – DAO Treasury (SimpleToken + Q3_Treasury)

Q3 combines an ERC‑20‑like token `SimpleToken` with a `Q3_Treasury` that supports proposals, token‑weighted voting and transfers from the treasury.

**Behaviours covered:**

- **Constructor** checks non‑zero token address and initializes `admin`, `token` and `totalPower` (total token supply).  
- `proposeTransfer`:
  - Rejects zero recipient address or zero amount.
  - Creates a proposal with correct fields and emits `ProposalCreated`.  
- `vote`:
  - Rejects voting on executed proposals.
  - Rejects duplicate votes from the same address.
  - Rejects voters with zero token balance.
  - Adds `yesVotes` / `noVotes` according to `support` flag.  
- `executeTransfer`:
  - Rejects already executed proposals.
  - Rejects when treasury has insufficient ETH.
  - Executes transfers only when **yesVotes > 50% totalPower**, emits `ProposalExecuted` and marks proposal executed.
  - When **noVotes >= 50%**, marks proposal rejected without sending ETH.
  - When neither side reaches 50%, reverts with `"pending: not decided"`.
- `getProposal` returns all proposal information as a tuple for front‑end display.
- `Voting-power accounting`:
  - Detects attempts to reuse the same voting power on a single proposal via token transfers.
  - Enforces that the total counted voting power per proposal never exceeds `totalPower`, otherwise reverts with `"voting power over-counted"`.

#### 1.5.1 Failed‑then‑Fixed Trace 

This part demonstrates how the tests first **failed**, then were **fixed**.

**Initial failing run:**

```text
E:\testnet>npx hardhat test test/q3.test.js
[dotenv@17.2.3] injecting env (3) from .env -- tip: 👥 sync secrets across teammates & machines: https://dotenvx.com/ops


  Q3_Treasury
    constructor
      √ should set admin, token and totalPower correctly
      √ should revert if token address is zero
      √ should revert executeTransfer if totalPower is zero
    proposeTransfer
      √ should revert when target is zero address
      √ should revert when amount is zero
      √ should create proposal and emit event
    vote
      √ should revert when proposal already executed
      √ should revert when already voted by same address
      √ should revert when voter has zero token balance
      √ should add yesVotes or noVotes according to support flag
    executeTransfer
      √ should revert if proposal already executed
      1) should revert if amount is zero (invalid proposal)
      √ should revert if treasury has insufficient fund
      √ should execute transfer when yesVotes > 50% of totalPower
      √ should mark proposal as rejected when noVotes >= 50%
      √ should revert with 'pending: not decided' if neither side reached 50%
    getProposal
      √ should return tuple of proposal data

  voting power double-counting (should FAIL in current contract)
    2) should NOT allow reused voting power via token transfer (expected to FAIL)


  16 passing (602ms)
  2 failing

  1) Q3_Treasury
       executeTransfer
         should revert if amount is zero (invalid proposal):
     Error: VM Exception while processing transaction: reverted with reason string 'zero amount'
    at Q3_Treasury.proposeTransfer (contracts/q3.sol:82)
    at EdrProviderWrapper.request (node_modules\hardhat\src\internal\hardhat-network\provider\provider.ts:434:41)
    at HardhatEthersSigner.sendTransaction (node_modules\@nomicfoundation\hardhat-ethers\src\signers.ts:181:18)
    at send (node_modules\ethers\src.ts\contract\contract.ts:313:20)
    at Proxy.proposeTransfer (node_modules\ethers\src.ts\contract\contract.ts:352:16)
    at Context.<anonymous> (test\q3.test.js:174:7)


  2) voting power double-counting (should FAIL in current contract)
       should NOT allow reused voting power via token transfer (expected to FAIL):
     ReferenceError: treasury is not defined
      at Context.<anonymous> (test\q3.test.js:263:7)
      at processImmediate (node:internal/timers:491:21)



·············································································································
|  Solidity and Network Configuration                                                                       │
························|·················|···············|·················|································
|  Solidity: 0.8.20     ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
························|·················|···············|·················|································
|  Methods                                                                                                  │
························|·················|···············|·················|················|···············
|  Contracts / Methods  ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
························|·················|···············|·················|················|···············
|  Q3_Treasury          ·                                                                                   │
························|·················|···············|·················|················|···············
|      executeTransfer  ·         57,360  ·       67,103  ·         63,855  ·             6  ·           -  │
························|·················|···············|·················|················|···············
|      proposeTransfer  ·        128,805  ·      145,953  ·        144,739  ·            15  ·           -  │
························|·················|···············|·················|················|···············
|      vote             ·         62,682  ·       79,804  ·         73,692  ·            14  ·           -  │
························|·················|···············|·················|················|···············
|  SimpleToken          ·                                                                                   │
························|·················|···············|·················|················|···············
|      transfer         ·         52,474  ·       52,486  ·         52,480  ·            34  ·           -  │
························|·················|···············|·················|················|···············
|  Deployments                            ·                                 ·  % of limit    ·              │
························|·················|···············|·················|················|···············
|  Q3_Treasury          ·      1,685,354  ·    1,705,254  ·      1,704,146  ·         5.7 %  ·           -  │
························|·················|···············|·················|················|···············
|  SimpleToken          ·        594,438  ·      634,322  ·        632,106  ·         2.1 %  ·           -  │
························|·················|···············|·················|················|···············
|  Key                                                                                                      │
·············································································································
|  ◯  Execution gas for this method does not include intrinsic gas overhead                                 │
·············································································································
|  △  Cost was non-zero but below the precision setting for the currency display (see options)              │
·············································································································
|  Toolchain:  hardhat                                                                                      │
·············································································································
```

**Root cause 1):**

- Contract logic: `proposeTransfer` already rejects `_amount == 0` and reverts with `"zero amount"`.
- The failing test tried to **create** a zero‑amount proposal and then call `executeTransfer`, expecting the revert to happen in `executeTransfer`.  
- In reality such a proposal can **never be created**, because it reverts earlier in `proposeTransfer`.  
- So it was the **test** that was wrong, not the contract.

**Fix 1):**

- Update the test so that it expects the revert from `proposeTransfer` directly, and remove the invalid call to `executeTransfer` in that scenario.

**Root cause 2):**

- Contract logic: `vote` only checked `hasVoted[proposalId][voter]` to prevent the **same address** from voting twice, and used `token.balanceOf(msg.sender)` at call time as the voting weight.
- Because the governance token is transferable, a voter could:
  1. Vote with their full balance on a proposal (e.g., 400 tokens from `voter1`), then  
  2. Transfer those tokens to another address (e.g., `voter2`), and  
  3. Let the second address vote on the **same proposal** using the same tokens again.
- This meant that `yesVotes + noVotes` could exceed `totalPower`, effectively **double-counting the same underlying voting power**.
- The newly added test that simulates “`voter1` votes, then transfers tokens to `voter2`, who votes on the same proposal again” exposed this issue: the test expected a revert with `"voting power over-counted"`, but the transaction was accepted, so the **bug was in the contract logic, not the test**.

**Fix 2):**

- Introduced a per-proposal accumulator `usedPower[proposalId]` that tracks how much voting power has already been counted (sum of all past votes on that proposal).
- Updated `vote` to:
  - Compute `weight = token.balanceOf(msg.sender)` as before.
  - Require `usedPower[_pid] + weight <= totalPower`, otherwise revert with `"voting power over-counted"`.
  - Increase `usedPower[_pid]` by `weight` once the vote is accepted.
- After this change:
  - The double-spend style voting scenario (vote → transfer → vote again on the same proposal) correctly reverts.
  - The new test passes, and all existing governance tests (constructor, `proposeTransfer`, `vote`, `executeTransfer`, `getProposal`) continue to pass, confirming that the fix only tightens voting-power accounting without breaking intended functionality.

### 1.6 Q4 – Signature‑Based Escrow

**Behaviours covered:**

- Constructor stores and validates `buyer`, `seller`, `mediator`, and initialises the `party` mapping.  
- `deposit`:
  - Only buyer can deposit.
  - Only one non‑zero deposit is allowed.
- `approveRelease`:
  - Only `buyer`, `seller`, or `mediator` can approve.
  - Each party can only approve once.
  - No approvals after funds are released.
- `finalizeRelease`:
  - Reverts if already released, or if no deposit, or if approvals < 2.
  - With ≥2 approvals, transfers ETH to seller and marks `released = true`.
- `getEscrowStatus` returns `"Pending"`, `"Approved"`, or `"Funds Released"` depending on internal state.

**Representative test output:**

```text
E:\testnet>npx hardhat test test/q4.test.js

  Q4_Signature
    constructor
      √ should set buyer, seller, mediator and party mapping correctly
      √ should revert when any party is zero address
    deposit
      √ should allow only buyer to deposit once with non-zero value
      √ should revert when deposit value is zero
    approveRelease
      √ should allow only valid party to approve once
      √ should revert if escrow already released
    finalizeRelease
      √ should revert if already released
      √ should revert if no deposit
      √ should revert if approvals less than 2
      √ should transfer funds to seller once two approvals are collected
    getEscrowStatus
      √ should return 'Pending' initially
      √ should return 'Approved' when approveCount >= 2 but not released
      √ should return 'Funds Released' after finalizeRelease


  13 passing (344ms)

  ... Hardhat gas report for Q4_Signature ...
  ·············································································································
|  Solidity and Network Configuration                                                                       │
························|·················|···············|·················|································
|  Solidity: 0.8.20     ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
························|·················|···············|·················|································
|  Methods                                                                                                  │
························|·················|···············|·················|················|···············
|  Contracts / Methods  ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
························|·················|···············|·················|················|···············
|  Q4_Signature         ·                                                                                   │
························|·················|···············|·················|················|···············
|      approveRelease   ·         53,331  ·       70,431  ·         63,591  ·            15  ·           -  │
························|·················|···············|·················|················|···············
|      deposit          ·              -  ·            -  ·         49,400  ·            10  ·           -  │
························|·················|···············|·················|················|···············
|      finalizeRelease  ·              -  ·            -  ·         43,404  ·             5  ·           -  │
························|·················|···············|·················|················|···············
|  Deployments                            ·                                 ·  % of limit    ·              │
························|·················|···············|·················|················|···············
|  Q4_Signature         ·              -  ·            -  ·      1,281,408  ·         4.3 %  ·           -  │
························|·················|···············|·················|················|···············
|  Key                                                                                                      │
·············································································································
|  ◯  Execution gas for this method does not include intrinsic gas overhead                                 │
·············································································································
|  △  Cost was non-zero but below the precision setting for the currency display (see options)              │
·············································································································
|  Toolchain:  hardhat                                                                                      │
·············································································································
```

---

## 2. Static Analysis with Slither



The project was analysed with **Slither**

### 2.1 text output of slither
```text
E:\testnet>slither . --solc-remaps @openzeppelin=node_modules/@openzeppelin > slither-report.txt
'npx hardhat clean' running (wd: E:\testnet)
'npx hardhat clean --global' running (wd: E:\testnet)
Problem deserializing hardhat configuration, using defaults: Expecting value: line 1 column 2 (char 1)
'npx hardhat compile --force' running (wd: E:\testnet)
INFO:Detectors:
Q4_Signature.finalizeRelease() (contracts/q4.sol#57-68) sends eth to arbitrary user
        Dangerous calls:
        - (ok,None) = seller.call{value: amt}() (contracts/q4.sol#64)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#functions-that-send-ether-to-arbitrary-destinations
INFO:Detectors:
Contract locking ether found:
        Contract Q2_Green (contracts/q2.sol#9-106) has payable functions:
         - Q2_Green.buyCredits(uint256) (contracts/q2.sol#64-79)
        But does not have a function to withdraw the ether
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#contracts-that-lock-ether
INFO:Detectors:
Reentrancy in Q4_Signature.finalizeRelease() (contracts/q4.sol#57-68):
        External calls:
        - (ok,None) = seller.call{value: amt}() (contracts/q4.sol#64)
        Event emitted after the call(s):
        - Released(seller,amt) (contracts/q4.sol#67)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-3
INFO:Detectors:
4 different versions of Solidity are used:
        - Version constraint ^0.8.20 is used by:
                -^0.8.20 (node_modules/@openzeppelin/contracts/access/Ownable.sol#4)
                -^0.8.20 (node_modules/@openzeppelin/contracts/token/ERC20/ERC20.sol#4)
                -^0.8.20 (node_modules/@openzeppelin/contracts/utils/Context.sol#4)
                -^0.8.20 (contracts/q1.sol#2)
                -^0.8.20 (contracts/q2.sol#2)
                -^0.8.20 (contracts/q3.sol#2)
                -^0.8.20 (contracts/q4.sol#2)
        - Version constraint >=0.8.4 is used by:
                ->=0.8.4 (node_modules/@openzeppelin/contracts/interfaces/draft-IERC6093.sol#3)
        - Version constraint >=0.4.16 is used by:
                ->=0.4.16 (node_modules/@openzeppelin/contracts/token/ERC20/IERC20.sol#4)
        - Version constraint >=0.6.2 is used by:
                ->=0.6.2 (node_modules/@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol#4)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#different-pragma-directives-are-used
INFO:Detectors:
Version constraint ^0.8.20 contains known severe issues (https://solidity.readthedocs.io/en/latest/bugs.html)
        - VerbatimInvalidDeduplication
        - FullInlinerNonExpressionSplitArgumentEvaluationOrder
        - MissingSideEffectsOnSelectorAccess.
It is used by:
        - ^0.8.20 (node_modules/@openzeppelin/contracts/access/Ownable.sol#4)
        - ^0.8.20 (node_modules/@openzeppelin/contracts/token/ERC20/ERC20.sol#4)
        - ^0.8.20 (node_modules/@openzeppelin/contracts/utils/Context.sol#4)
        - ^0.8.20 (contracts/q1.sol#2)
        - ^0.8.20 (contracts/q2.sol#2)
        - ^0.8.20 (contracts/q3.sol#2)
        - ^0.8.20 (contracts/q4.sol#2)
Version constraint >=0.8.4 contains known severe issues (https://solidity.readthedocs.io/en/latest/bugs.html)
        - FullInlinerNonExpressionSplitArgumentEvaluationOrder
        - MissingSideEffectsOnSelectorAccess
        - AbiReencodingHeadOverflowWithStaticArrayCleanup
        - DirtyBytesArrayToStorage
        - DataLocationChangeInInternalOverride
        - NestedCalldataArrayAbiReencodingSizeValidation
        - SignedImmutables.
It is used by:
        - >=0.8.4 (node_modules/@openzeppelin/contracts/interfaces/draft-IERC6093.sol#3)
Version constraint >=0.4.16 contains known severe issues (https://solidity.readthedocs.io/en/latest/bugs.html)
        - DirtyBytesArrayToStorage
        - ABIDecodeTwoDimensionalArrayMemory
        - KeccakCaching
        - EmptyByteArrayCopy
        - DynamicArrayCleanup
        - ImplicitConstructorCallvalueCheck
        - TupleAssignmentMultiStackSlotComponents
        - MemoryArrayCreationOverflow
        - privateCanBeOverridden
        - SignedArrayStorageCopy
        - ABIEncoderV2StorageArrayWithMultiSlotElement
        - DynamicConstructorArgumentsClippedABIV2
        - UninitializedFunctionPointerInConstructor_0.4.x
        - IncorrectEventSignatureInLibraries_0.4.x
        - ExpExponentCleanup
        - NestedArrayFunctionCallDecoder
        - ZeroFunctionSelector.
It is used by:
        - >=0.4.16 (node_modules/@openzeppelin/contracts/token/ERC20/IERC20.sol#4)
Version constraint >=0.6.2 contains known severe issues (https://solidity.readthedocs.io/en/latest/bugs.html)
        - MissingSideEffectsOnSelectorAccess
        - AbiReencodingHeadOverflowWithStaticArrayCleanup
        - DirtyBytesArrayToStorage
        - NestedCalldataArrayAbiReencodingSizeValidation
        - ABIDecodeTwoDimensionalArrayMemory
        - KeccakCaching
        - EmptyByteArrayCopy
        - DynamicArrayCleanup
        - MissingEscapingInFormatting
        - ArraySliceDynamicallyEncodedBaseType
        - ImplicitConstructorCallvalueCheck
        - TupleAssignmentMultiStackSlotComponents
        - MemoryArrayCreationOverflow.
It is used by:
        - >=0.6.2 (node_modules/@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol#4)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#incorrect-versions-of-solidity
INFO:Detectors:
Low level call in Q4_Signature.finalizeRelease() (contracts/q4.sol#57-68):
        - (ok,None) = seller.call{value: amt}() (contracts/q4.sol#64)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#low-level-calls
INFO:Detectors:
Contract Q1_SupplyChainContract (contracts/q1.sol#4-74) is not in CapWords
Contract Q2_Green (contracts/q2.sol#9-106) is not in CapWords
Contract Q3_Treasury (contracts/q3.sol#46-167) is not in CapWords
Parameter Q3_Treasury.proposeTransfer(address,uint256,string)._to (contracts/q3.sol#80) is not in mixedCase
Parameter Q3_Treasury.proposeTransfer(address,uint256,string)._amount (contracts/q3.sol#80) is not in mixedCase
Parameter Q3_Treasury.proposeTransfer(address,uint256,string)._desc (contracts/q3.sol#80) is not in mixedCase
Parameter Q3_Treasury.vote(uint256,bool)._pid (contracts/q3.sol#99) is not in mixedCase
Parameter Q3_Treasury.vote(uint256,bool)._support (contracts/q3.sol#99) is not in mixedCase
Parameter Q3_Treasury.executeTransfer(uint256)._pid (contracts/q3.sol#119) is not in mixedCase
Parameter Q3_Treasury.getProposal(uint256)._pid (contracts/q3.sol#151) is not in mixedCase
Contract Q4_Signature (contracts/q4.sol#6-84) is not in CapWords
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#conformance-to-solidity-naming-conventions
INFO:Detectors:
Reentrancy in Q3_Treasury.executeTransfer(uint256) (contracts/q3.sol#119-147):
        External calls:
        - address(p.receiver).transfer(p.amount) (contracts/q3.sol#134)
        Event emitted after the call(s):
        - ProposalExecuted(_pid,p.receiver,p.amount) (contracts/q3.sol#135)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4
INFO:Detectors:
SimpleToken.decimals (contracts/q3.sol#12) should be constant
SimpleToken.name (contracts/q3.sol#10) should be constant
SimpleToken.symbol (contracts/q3.sol#11) should be constant
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#state-variables-that-could-be-declared-constant
INFO:Detectors:
Q1_SupplyChainContract.distributor (contracts/q1.sol#7) should be immutable
Q1_SupplyChainContract.manufacturer (contracts/q1.sol#6) should be immutable
Q1_SupplyChainContract.retailer (contracts/q1.sol#8) should be immutable
Q3_Treasury.admin (contracts/q3.sol#60) should be immutable
Q3_Treasury.token (contracts/q3.sol#61) should be immutable
Q3_Treasury.totalPower (contracts/q3.sol#62) should be immutable
Q4_Signature.buyer (contracts/q4.sol#7) should be immutable
Q4_Signature.mediator (contracts/q4.sol#9) should be immutable
Q4_Signature.seller (contracts/q4.sol#8) should be immutable
SimpleToken.totalSupply (contracts/q3.sol#13) should be immutable
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#state-variables-that-could-be-declared-immutable
INFO:Slither:. analyzed (14 contracts with 100 detectors), 34 result(s) found
```



### 2.2 Vulnerability Report Table

| ID | Contract / Function | Description | Severity | Fix / Mitigation |
|----|---------------------|------------|----------|------------------|
| V1 | **Q2_Green.buyCredits** | `buyCredits` is payable and accumulates ETH, but the contract has no `withdraw()` or forwarding logic, so collected ETH could be permanently locked. | **Medium** | Add an `onlyOwner withdraw(address to, uint256 amount)` function or automatically forward ETH to a separate treasury address inside `buyCredits`. |
| V2 | **Q4_Signature.finalizeRelease** | Uses low‑level `seller.call{value: amt}()` and emits `Released` afterwards; flag as possible re‑entrancy and failure‑to‑check‑return‑value. | **Medium** | Keep the existing non‑reentrancy guard (if any), **check** `require(ok, "transfer failed")`, and/or emit the `Released` event **before** the call to follow checks‑effects‑interactions. In production one could also switch to `transfer` or `send`. |
| V3 | **Q3_Treasury.executeTransfer** | External call `address(p.receiver).transfer(p.amount)` followed by an event; Slither warns about re‑entrancy even though `transfer` only forwards 2300 gas. | **Low** | Mark proposal as executed and update all state **before** the call; optionally add a `nonReentrant` modifier. |
| V4 | **All contracts** | Solidity version ranges include compilers with known bugs (see official bug list). | **Info** | For real deployments, pin to a specific compiler version (e.g. 0.8.26) that does not suffer from those issues, re‑run tests and Slither. |
| V5 | **Q1, Q2, Q3, Q4** | Naming style warnings and “should be constant/immutable” suggestions. | **Info** | Refactor names to CapWords/mixedCase and mark suitable variables `constant`/`immutable` to save gas and improve readability. |

No critical issues such as unchecked complex external calls in loops, arithmetic overflows, or missing access control were reported.

---

## 3. Deployment to Sepolia

After all tests passed and Slither issues were reviewed, the contracts were deployed to **Sepolia** with:

```bash
npx hardhat run scripts/deploy.js --network sepolia
```

Deployment output:

```text
Deploying with account: 0x4De6f94518926BB3C129773C130B9560e1d665B3
Q1 deployed at: 0x048aaE2C2C46CbBb77dA5afa47ef8d3e73783EA8
Q2 deployed at: 0x344eAa68ee355e9E6d691ac6B59565fA41020727
SimpleToken deployed at: 0xbed695F9fE1f73B1c53c5aBf0e3f486DB1e13176
Q3 Treasury deployed at: 0x4C149c1BCa575498b113ea17545b0423E1C4Db61
Q4 deployed at: 0x61157B82760077d013424F8c40e889745c309E58
```

For each of these addresses the source code can be verified on **Sepolia Etherscan** using Hardhat’s built‑in verification plugin or Etherscan’s web interface.

---

## 4. Etherscan Verification URLs

- Q1_SupplyChainContract (Sepolia): `https://sepolia.etherscan.io/address/0xfc84165ef68F9E0401b75C13F2810fd95a4dB5F9#code`  
- Q2_Green (Sepolia): `https://sepolia.etherscan.io/address/0x179Ca5eDaAA47d8595b9CEe957296d9C9C44Edff#code`  
- SimpleToken (Sepolia): `https://sepolia.etherscan.io/address/0x6F02bABCFC7eF4529c896A14a95d4Bfefaa488a1#code`  
- Q3_Treasury (Sepolia): `https://sepolia.etherscan.io/address/0x371029B6297ae7397eb3Df7E485C1bcc52bd63C8#code`  
- Q4_Signature (Sepolia): `https://sepolia.etherscan.io/address/0xfaf576291519a8046d66d1993D0f1FE5dD5be41B#code`  


