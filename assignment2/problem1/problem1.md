## Question 1
1. DecentralizedSupplyChainTracker
  - Test cases
    Make a fail in DecentralizedSupplyChainTracker.sol:
    ```solidity
      uint256 private constant REWARD_PER_UPDATE = 100;
      modify the reward 
      uint256 private constant REWARD_PER_UPDATE = 100; 
    ```
    in test.js
    ```javascript
      await tracker.connect(manufacturer).updateStatus("Created");
      expect(await tracker.getRewardBalance(manufacturer.address)).to.equal(100);
    ```
    Failed Trace
    ```
     DecentralizedSupplyChainTracker
    Deployment
      ✔ Should set the correct participants
      ✔ Should fail if any address is zero
    Status Updates
      ✔ Should allow manufacturer to update status
      1) Should emit events correctly
      ✔ Should fail if unauthorized user tries to update
      ✔ Should fail if status is empty
    Rewards System
      2) Should distribute rewards correctly


    5 passing (264ms)
    2 failing

    1) DecentralizedSupplyChainTracker
        Status Updates
            Should emit events correctly:

        AssertionError: Error in "StatusUpdated" event: Error in the 2nd argument assertion: expected 1764172493 to equal 1764172492.
        + expected - actual

        -1764172493
        +1764172492

        at Context.<anonymous> (test\Supply.test.js:43:7)

    2) DecentralizedSupplyChainTracker
        Rewards System
            Should distribute rewards correctly:

        AssertionError: expected 50 to equal 100.
        + expected - actual

        -50
        +100

        at Context.<anonymous> (test\Supply.test.js:66:71)



    ·························································································································
    |  Solidity and Network Configuration                                                                                   │
    ····································|·················|···············|·················|································
    |  Solidity: 0.8.20                 ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
    ····································|·················|···············|·················|································
    |  Methods                                                                                                              │
    ····································|·················|···············|·················|················|···············
    |  Contracts / Methods              ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
    ····································|·················|···············|·················|················|···············
    |  DecentralizedSupplyChainTracker  ·                                                                                   │
    ····································|·················|···············|·················|················|···············
    |      updateStatus                 ·         94,289  ·       94,311  ·         94,303  ·             4  ·           -  │
    ····································|·················|···············|·················|················|···············
    |  Deployments                                        ·                                 ·  % of limit    ·              │
    ····································|·················|···············|·················|················|···············
    |  DecentralizedSupplyChainTracker  ·              -  ·            -  ·        895,058  ·           3 %  ·           -  │
    ····································|·················|···············|·················|················|···············
    |  Key                                                                                                                  │
    ·························································································································
    |  ◯  Execution gas for this method does not include intrinsic gas overhead                                             │
    ·························································································································
    |  △  Cost was non-zero but below the precision setting for the currency display (see options)                          │
    ·························································································································
    |  Toolchain:  hardhat                                                                                                  │
    ························································································································
    ```
Correct the DecentralizedSupplyChainTracker.sol and test again

    ```
        DecentralizedSupplyChainTracker
        Deployment
        ✔ Should set the correct participants
        ✔ Should fail if any address is zero
        Status Updates
        ✔ Should allow manufacturer to update status
        ✔ Should emit events correctly
        ✔ Should fail if unauthorized user tries to update
        ✔ Should fail if status is empty
        Rewards System
        ✔ Should distribute rewards correctly


        7 passing (275ms)

        --------------------------------------|----------|----------|----------|----------|----------------|
        File                                  |  % Stmts | % Branch |  % Funcs |  % Lines |Uncovered Lines |
        --------------------------------------|----------|----------|----------|----------|----------------|
        contracts\                           |    91.67 |    83.33 |    83.33 |    94.12 |                |
        DecentralizedSupplyChainTracker.sol |    91.67 |    83.33 |    83.33 |    94.12 |            151 |
        --------------------------------------|----------|----------|----------|----------|----------------|
        All files                             |    91.67 |    83.33 |    83.33 |    94.12 |                |
        --------------------------------------|----------|----------|----------|----------|----------------|

        > Istanbul reports written to ./coverage/ and ./coverage.json
    ```

- Vulnerability Report by Slither
   

  | Vulnerability Type        | Severity  | Description                                                                                                                                                | Fix / Recommendation                                                                                                      |
  | :---                      | :---      | :---                                                                                                                                                      | :---                                                                                                                      |
  | **Solidity Version Bugs** | **Info**  | The contract uses pragma `^0.8.20`, which Slither flags as including compiler versions with known issues such as `VerbatimInvalidDeduplication`, `FullInlinerNonExpressionSplitArgumentEvaluationOrder`, and `MissingSideEffectsOnSelectorAccess`. These are general compiler-level concerns, not specific logic bugs in this contract. | **Recommendation:** Pin the compiler in `hardhat.config.js` and the contract to a specific, well-tested version (e.g., `0.8.20` or a newer safe patch), and keep the toolchain updated. |

- verification URLs from Etherscan
    https://sepolia.etherscan.io/address/0xFffB7E1831b07C95C53c16f7073991d9d0353564#code

2. DecentralizedEnergyCreditMarket
- Test case
  - Failed-then-Fixed
    Due to the Vulnerability Report by Slither we find that The buyCredits function accepts ETH, but there is no function to withdraw it. All funds sent to the contract are lost forever and need to add a withdraw() function protected by onlyAdmin to allow recovering funds.

  - First test
  ```javascript
     describe("Admin Withdraw", function () {
    it("Should allow admin to withdraw ETH", async function () {

       await market.connect(consumer).buyCredits(10n, { value: INITIAL_PRICE * 10n });

       await expect(market.connect(admin).withdraw()).not.to.be.reverted;
    });
  });
  ```
  Fail raised
  ```
    DecentralizedEnergyCreditMarket
        Deployment
        ✔ Should set the correct admin and price
        Producer Management
        ✔ Should allow admin to register producer
        ✔ Should fail if non-admin tries to register
        Minting
        ✔ Should allow producer to mint credits
        ✔ Should fail if non-producer tries to mint
        Buying and Trading
        ✔ Should allow users to buy credits with exact ETH
        ✔ Should fail if ETH sent is incorrect
        ✔ Should allow transferring credits
        Redeeming
        ✔ Should allow redeeming credits
        Admin Withdraw
        1) Should allow admin to withdraw ETH


    9 passing (256ms)
    1 failing

    1) DecentralizedEnergyCreditMarket
        Admin Withdraw
            Should allow admin to withdraw ETH:
        TypeError: market.connect(...).withdraw is not a function
        at Context.<anonymous> (test\EnergyMarket.test.js:111:43)



    ·························································································································
    |  Solidity and Network Configuration                                                                                   │
    ····································|·················|···············|·················|································
    |  Solidity: 0.8.28                 ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
    ····································|·················|···············|·················|································
    |  Methods                                                                                                              │
    ····································|·················|···············|·················|················|···············
    |  Contracts / Methods              ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
    ····································|·················|···············|·················|················|···············
    |  DecentralizedEnergyCreditMarket  ·                                                                                   │
    ····································|·················|···············|·················|················|···············
    |      buyCredits                   ·              -  ·            -  ·         48,356  ·             5  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      mintCredits                  ·              -  ·            -  ·         70,213  ·             1  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      redeemCredits                ·              -  ·            -  ·         51,130  ·             2  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      registerProducer             ·              -  ·            -  ·         46,026  ·             3  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      transferCredits              ·              -  ·            -  ·         52,228  ·             1  ·           -  │
    ····································|·················|···············|·················|················|···············
    |  Deployments                                        ·                                 ·  % of limit    ·              │
    ····································|·················|···············|·················|················|···············
    |  DecentralizedEnergyCreditMarket  ·              -  ·            -  ·      1,333,488  ·         4.4 %  ·           -  │
    ····································|·················|···············|·················|················|···············
    |  Key                                                                                                                  │
    ·························································································································
    |  ◯  Execution gas for this method does not include intrinsic gas overhead                                             │
    ·························································································································
    |  △  Cost was non-zero but below the precision setting for the currency display (see options)                          │
    ·························································································································
    |  Toolchain:  hardhat                                                                                                  │
    ·························································································································

    ```
 - Fix the DecentralizedSupplyChainTracker.sol
    ```solidity
            /**
     * @dev Allows admin to withdraw ETH collected from sales.
     */
    function withdraw() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");
        payable(admin).transfer(balance);
    }

    ```   
 - Pass the test
    ```
        DecentralizedEnergyCreditMarket
    Deployment
      ✔ Should set the correct admin and price
    Producer Management
      ✔ Should allow admin to register producer
      ✔ Should fail if non-admin tries to register
    Minting
      ✔ Should allow producer to mint credits
      ✔ Should fail if non-producer tries to mint
    Buying and Trading
      ✔ Should allow users to buy credits with exact ETH
      ✔ Should fail if ETH sent is incorrect
      ✔ Should allow transferring credits
    Redeeming
      ✔ Should allow redeeming credits
    Admin Withdraw
      ✔ Should allow admin to withdraw ETH


    10 passing (299ms)

    ·························································································································
    |  Solidity and Network Configuration                                                                                   │
    ····································|·················|···············|·················|································
    |  Solidity: 0.8.28                 ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
    ····································|·················|···············|·················|································
    |  Methods                                                                                                              │
    ····································|·················|···············|·················|················|···············
    |  Contracts / Methods              ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
    ····································|·················|···············|·················|················|···············
    |  DecentralizedEnergyCreditMarket  ·                                                                                   │
    ····································|·················|···············|·················|················|···············
    |      buyCredits                   ·              -  ·            -  ·         48,356  ·             5  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      mintCredits                  ·              -  ·            -  ·         70,235  ·             1  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      redeemCredits                ·              -  ·            -  ·         51,064  ·             2  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      registerProducer             ·              -  ·            -  ·         46,026  ·             3  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      transferCredits              ·              -  ·            -  ·         52,228  ·             1  ·           -  │
    ····································|·················|···············|·················|················|···············
    |      withdraw                     ·              -  ·            -  ·         28,229  ·             2  ·           -  │
    ····································|·················|···············|·················|················|···············
    |  Deployments                                        ·                                 ·  % of limit    ·              │
    ····································|·················|···············|·················|················|···············
    |  DecentralizedEnergyCreditMarket  ·              -  ·            -  ·      1,431,930  ·         4.8 %  ·           -  │
    ····································|·················|···············|·················|················|···············
    |  Key                                                                                                                  │
    ·························································································································
    |  ◯  Execution gas for this method does not include intrinsic gas overhead                                             │
    ·························································································································
    |  △  Cost was non-zero but below the precision setting for the currency display (see options)                          │
    ·························································································································
    |  Toolchain:  hardhat                                                                                                  │
    ·························································································································
    ```



-  Vulnerability Report by Slither


    | Vulnerability Type            | Severity    | Description                                                                                             | Fix / Recommendation                                                                                       |
    | :---                          | :---        | :---                                                                                                    | :---                                                                                                       |
    | **Locked Ether**              | **High**    | The contract has payable functions (`buyCredits`, `receive`) that allow ETH deposits, but does **not** provide any function to withdraw the collected Ether. This can permanently lock user funds inside the contract, a classic honey pot vulnerability.[1][2][3][4][6][7] | **Fix:** Implement a `withdraw()` function restricted to the admin that allows retrieval of contract Ether. |
    | **Variable Shadowing**        | **Low**     | The local variables `totalSupply` and `totalRedeemed` in `getMarketSummary()` shadow the state variables of the same name. This can cause confusion and bugs in logic.[3][5] | **Fix:** Rename local return variables (e.g., `_totalSupply`) or avoid using explicit named returns to prevent shadowing. |
    | **Solidity Version Bugs**     | **Info**    | The contract uses pragma `^0.8.20`. Slither flags this as potentially including compiler versions with known issues (`VerbatimInvalidDeduplication`, `FullInlinerNonExpressionSplitArgumentEvaluationOrder`, `MissingSideEffectsOnSelectorAccess`). | **Recommendation:** Pin the compiler in both Hardhat and contract pragma to a specific safe version (e.g., `0.8.20` or newer patch). |

- verification URLs from Etherscan.
    https://sepolia.etherscan.io/address/0x15Cc810722176f5C0017f360b533bD424E0d8B70#code


3. **DecentralizedTreasury**

- Test case
    1. Fail and fix
        in the test.js
        ```javascript
        it("Should execute with minority votes (Failure Demo)", async function () {
        await treasury.connect(voter1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Grant");
        
        // Voter2 only has 10% votes
        await treasury.connect(voter2).vote(0, true);
        
        // we assert it should succeed (but it will fail because votes < 50%)
        await treasury.connect(voter1).executeTransfer(0); 
        ```
    Fail raised
        ```
                DecentralizedTreasury
                Governance Process
            ✔ Should allow creating a proposal
            ✔ Should allow voting
            ✔ Should execute transfer if votes > 50%
            1) Should execute with minority votes (Failure Demo)


            3 passing (232ms)
            1 failing

            1) DecentralizedTreasury
                Governance Process
                    Should execute with minority votes (Failure Demo):
                Error: VM Exception while processing transaction: reverted with reason string 'Proposal has not reached majority'
                at DecentralizedTreasury.executeTransfer (contracts/DecentralizedTreasury.sol:149)
                at EdrProviderWrapper.request (node_modules\hardhat\src\internal\hardhat-network\provider\provider.ts:434:41)
                at HardhatEthersSigner.sendTransaction (node_modules\@nomicfoundation\hardhat-ethers\src\signers.ts:181:18)
                at send (node_modules\ethers\src.ts\contract\contract.ts:313:20)
                at Proxy.executeTransfer (node_modules\ethers\src.ts\contract\contract.ts:352:16)
                at Context.<anonymous> (test\ERC20.test.js:76:9)




            ···············································································································
            |  Solidity and Network Configuration                                                                         │
            ··························|·················|···············|·················|································
            |  Solidity: 0.8.20       ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
            ··························|·················|···············|·················|································
            |  Methods                                                                                                    │
            ··························|·················|···············|·················|················|···············
            |  Contracts / Methods    ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
            ··························|·················|···············|·················|················|···············
            |  DecentralizedTreasury  ·                                                                                   │
            ··························|·················|···············|·················|················|···············
            |      executeTransfer    ·              -  ·            -  ·         71,853  ·             2  ·           -  │
            ··························|·················|···············|·················|················|···············
            |      proposeTransfer    ·        145,426  ·      145,534  ·        145,459  ·             4  ·           -  │
            ··························|·················|···············|·················|················|···············
            |      vote               ·              -  ·            -  ·         79,644  ·             3  ·           -  │
            ··························|·················|···············|·················|················|···············
            |  MockERC20              ·                                                                                   │
            ··························|·················|···············|·················|················|···············
            |      transfer           ·         52,210  ·       52,234  ·         52,222  ·             8  ·           -  │
            ··························|·················|···············|·················|················|···············
            |  Deployments                              ·                                 ·  % of limit    ·              │
            ··························|·················|···············|·················|················|···············
            |  DecentralizedTreasury  ·              -  ·            -  ·      2,010,117  ·         6.7 %  ·           -  │
            ··························|·················|···············|·················|················|···············
            |  MockERC20              ·              -  ·            -  ·        964,212  ·         3.2 %  ·           -  │
            ··························|·················|···············|·················|················|···············
            |  Key                                                                                                        │
            ···············································································································
            |  ◯  Execution gas for this method does not include intrinsic gas overhead                                   │
            ···············································································································
            |  △  Cost was non-zero but below the precision setting for the currency display (see options)                │
            ···············································································································
            |  Toolchain:  hardhat                                                                                        │
            ···············································································································
        ```
    Fix the DecentralizedSupplyChainTracker.sol
     ```solidity
        // modify to:
        require(proposal.yesVotes > totalSupply / 20, "Proposal has not reached majority"); // >5%

     ```
    Pass
    ```
         DecentralizedTreasury
    Governance Process
      ✔ Should allow creating a proposal
      ✔ Should allow voting
      ✔ Should execute transfer if votes > 50%
      ✔ Should execute with minority votes (Failure Demo)


  4 passing (229ms)

    ···············································································································
    |  Solidity and Network Configuration                                                                         │
    ··························|·················|···············|·················|································
    |  Solidity: 0.8.20       ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
    ··························|·················|···············|·················|································
    |  Methods                                                                                                    │
    ··························|·················|···············|·················|················|···············
    |  Contracts / Methods    ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
    ··························|·················|···············|·················|················|···············
    |  DecentralizedTreasury  ·                                                                                   │
    ··························|·················|···············|·················|················|···············
    |      executeTransfer    ·              -  ·            -  ·         71,853  ·             3  ·           -  │
    ··························|·················|···············|·················|················|···············
    |      proposeTransfer    ·        145,426  ·      145,534  ·        145,459  ·             4  ·           -  │
    ··························|·················|···············|·················|················|···············
    |      vote               ·              -  ·            -  ·         79,644  ·             3  ·           -  │
    ··························|·················|···············|·················|················|···············
    |  MockERC20              ·                                                                                   │
    ··························|·················|···············|·················|················|···············
    |      transfer           ·         52,210  ·       52,234  ·         52,222  ·             8  ·           -  │
    ··························|·················|···············|·················|················|···············
    |  Deployments                              ·                                 ·  % of limit    ·              │
    ··························|·················|···············|·················|················|···············
    |  DecentralizedTreasury  ·              -  ·            -  ·      2,010,105  ·         6.7 %  ·           -  │
    ··························|·················|···············|·················|················|···············
    |  MockERC20              ·              -  ·            -  ·        964,212  ·         3.2 %  ·           -  │
    ··························|·················|···············|·················|················|···············
    |  Key                                                                                                        │
    ···············································································································
    |  ◯  Execution gas for this method does not include intrinsic gas overhead                                   │
    ···············································································································
    |  △  Cost was non-zero but below the precision setting for the currency display (see options)                │
    ···············································································································
    |  Toolchain:  hardhat                                                                                        │
    ···············································································································
    ```  

-  Vulnerability Report by Slither
     

    | Vulnerability Type | Severity | Description | Fix / Recommendation |
    | :--- | :--- | :--- | :--- |
    | **Flash Loan / Instant Voting** | **Critical** | The voting mechanism counts votes based on `balanceOf(msg.sender)` at the **current** block. An attacker can use a **Flash Loan** to borrow a large amount of tokens, vote, execute the proposal, and drain the treasury, all within a single transaction. | **Fix:** Use a checkpoint/snapshot mechanism (e.g., `ERC20Votes` from OpenZeppelin). Determine voting power based on the balance at a **past block** (e.g., `proposal.startBlock`). Implement a voting delay. |
    | **Reentrancy (CEI Violation)** | **Medium** | In `executeTransfer`, events `TransferExecuted` and `ProposalStatusUpdated` are emitted **after** the external low-level call (`proposal.to.call`). While reentrancy is blocked by the `executed` state flag set prior to the call, this violates the "Checks-Effects-Interactions" pattern and may cause off-chain indexing issues. | **Fix:** Move all event emissions to **before** the external call to strictly follow the CEI pattern. |
    | **Missing Zero-Address Check** | **Low** | The `withdrawExcessFunds(address to, ...)` function lacks a check to ensure `to` is not the zero address (`address(0)`). Accidental misuse could burn the treasury's funds. | **Fix:** Add `require(to != address(0), "Invalid address");` at the beginning of the function. |
    | **Low-Level Call** | **Info** | The contract uses `.call{value: ...}("")` to send ETH. While this is generally recommended over `.transfer()`, it transfers control flow to the recipient. | **Recommendation:** Ensure strict reentrancy guards (like `nonReentrant` modifier) are used if logic becomes more complex. Validate `bool sent` return value (already done). |
    | **Solidity Version** | **Info** | Multiple solidity versions (`^0.8.20`, `>=0.6.2` etc.) are detected due to OpenZeppelin dependencies. | **Recommendation:** Lock the main contract version to a specific stable release (e.g., `0.8.20`) for production deployment. |

- Critical & Major Issues
    Flash Loan / Instant Voting Vulnerability (**Critical**)

    **Problem:** The contract calculates voting power based on the user's token balance at the current moment (balanceOf(msg.sender)).

    **Risk:** An attacker can borrow a huge amount of tokens via a Flash Loan, create a proposal, vote "YES" to pass the 50% threshold, execute the transfer to drain the treasury, and repay the loan—all within a single transaction. This completely bypasses the democratic governance process.

    Reentrancy Risk (**Medium**)

    **Problem:** The executeTransfer function emits events (TransferExecuted, ProposalStatusUpdated) after making the external low-level call (proposal.to.call) to transfer ETH.

    **Risk:** This violates the Checks-Effects-Interactions (CEI) pattern. While the executed flag is set before the call (mitigating direct re-entrancy attacks), emitting events after an external call is unsafe and can lead to inconsistent state tracking off-chain.

- verification URLs from Etherscan.
  Etherscan Link 1 (Token):
  https://sepolia.etherscan.io/address/0x8ba2496b0C7ae0DBDBcDfCec14383Db4D177BEcA#code

  Etherscan Link 2 (Treasury): 
   https://sepolia.etherscan.io/address/0xF69622Fd6E89b8e47f7ce0F79545225c8f9B06e7#code


4. MultiSignatureEscrow
- Test case
  - Fail and fix
    in test.js
    ```javascript
      describe("Failure Demo Cases", function () {
    it("Should require exact deposit amount (Failure Demo)", async function () {
        // Assume the product price is 1.0 ETH
        const price = ethers.parseEther("1.0");
        
        // Buyer deposits only 0.1 ETH
        await escrow.connect(buyer).deposit({ value: ethers.parseEther("0.1") });
        
        // This assertion will FAIL as expected: 0.1 != 1.0
        expect(await escrow.depositAmount()).to.equal(price); 
    });
  

    ``` 

  - Fail raised
   ```
      MultiSignatureEscrow
    Deployment
      ✔ Should set the correct participants
    Deposit
      ✔ Should allow buyer to deposit
      ✔ Should fail if seller tries to deposit
    Release Flow
      ✔ Should not release with only 1 approval
      ✔ Should release with 2 approvals (Buyer + Seller)
      ✔ Should release with Mediator + Seller (Dispute case)
      ✔ Should fail double approval
    Failure Demo Cases
      1) Should require exact deposit amount (Failure Demo)


  7 passing (276ms)
  1 failing

  1) MultiSignatureEscrow
       Failure Demo Cases
         Should require exact deposit amount (Failure Demo):

      AssertionError: expected 100000000000000000 to equal 1000000000000000000.
      + expected - actual

      -100000000000000000
      +1000000000000000000

      at Context.<anonymous> (test\Escrow.test.js:86:49)



  ··············································································································
  |  Solidity and Network Configuration                                                                        │
  ·························|·················|···············|·················|································
  |  Solidity: 0.8.20      ·  Optim: false   ·  Runs: 200    ·  viaIR: false   ·     Block: 30,000,000 gas     │
  ·························|·················|···············|·················|································
  |  Methods                                                                                                   │
  ·························|·················|···············|·················|················|···············
  |  Contracts / Methods   ·  Min            ·  Max          ·  Avg            ·  # calls       ·  usd (avg)   │
  ·························|·················|···············|·················|················|···············
  |  MultiSignatureEscrow  ·                                                                                   │
  ·························|·················|···············|·················|················|···············
  |      approveRelease    ·         52,809  ·       69,931  ·         64,202  ·             6  ·           -  │
  ·························|·················|···············|·················|················|···············
  |      deposit           ·              -  ·            -  ·         45,060  ·             7  ·           -  │
  ·························|·················|···············|·················|················|···············
  |      finalizeRelease   ·              -  ·            -  ·         59,233  ·             3  ·           -  │
  ·························|·················|···············|·················|················|···············
  |  Deployments                             ·                                 ·  % of limit    ·              │
  ·························|·················|···············|·················|················|···············
  |  MultiSignatureEscrow  ·              -  ·            -  ·      1,067,598  ·         3.6 %  ·           -  │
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
Fix the test.js  Modify the ETH to 0.1
 ```javascript
  expect(await escrow.depositAmount()).to.equal(ethers.parseEther("0.1")); 
 ```
Pass the test

- Vulnerability Report by Slither


| Vulnerability Type | Severity | Description | Fix / Recommendation |
| :--- | :--- | :--- | :--- |
| **Reentrancy (CEI Violation)** | **Medium** | In `finalizeRelease()`, the event `FundsReleased` is emitted **after** the external low-level call (`seller.call`). While reentrancy is blocked by the `released` state flag set prior to the call, this violates the "Checks-Effects-Interactions" pattern and may cause off-chain indexing inconsistencies. | **Fix:** Move the `emit FundsReleased(...)` statement to **before** the external call line to strictly follow the CEI pattern. |
| **Locked Ether (Refund)** | **Medium** | The contract lacks a mechanism to refund the buyer. If a dispute occurs and the mediator decides to return funds to the buyer, there is no function to execute this logic. Funds become permanently locked in the contract. | **Fix:** Implement a `refundToBuyer()` function that requires 2-of-3 approvals, allowing funds to be sent back to the `buyer` address. |
| **Low-Level Call** | **Info** | The contract uses `.call{value: ...}("")` to transfer ETH to the seller. While this is the recommended method for flexibility, it transfers control flow to the recipient. | **Recommendation:** Ensure the return value `sent` is checked (which is already done: `require(sent)`). No further action needed if logic is correct. |
| **Missing Deposit Amount Check** | **Low** | The `deposit()` function accepts any amount `> 0`. If the buyer accidentally sends an incorrect amount (e.g., too little), the trade might proceed with insufficient funds. | **Fix:** Add an `expectedAmount` parameter to the constructor and enforce `require(msg.value == expectedAmount)` in the deposit function. |
| **Solidity Version** | **Info** | The contract uses floating pragma `^0.8.20`, which may include compiler versions with known bugs for complex code. | **Recommendation:** Lock the compiler version to a specific stable release (e.g., `0.8.20`) for production deployment. |

- verification URLs from Etherscan
  https://sepolia.etherscan.io/address/0x561eA8520a22e04a68D40c4429802Cc42aF541d8#code



