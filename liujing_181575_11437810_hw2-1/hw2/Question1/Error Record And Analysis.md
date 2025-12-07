# 1. Test Error Analysis

## 1.1 Error Log
Test suit
```
(base) PS D:\hardhatDemo> npx hardhat test test/Treasury.test.js   
  Treasury
    Deployment
      ✔ Should set correct voting token and total voting power
    proposeTransfer
      ✔ Should allow token holder to propose transfer
      ✔ Should revert if proposer has no tokens
      ✔ Should revert for zero address recipient
      ✔ Should revert for zero amount
    vote
      ✔ Should allow token holder to vote yes
      ✔ Should allow token holder to vote no
      ✔ Should revert if already voted
      ✔ Should revert if voting on non-existent proposal
      ✔ Should revert if proposal already executed
      ✔ Should revert if voter has no tokens
    executeTransfer
      ✔ Should execute transfer when yes votes > 50% total supply
      ✔ Should revert if not enough yes votes
      ✔ Should revert if treasury has insufficient ETH
      ✔ Should revert if already executed
      ✔ Should revert for invalid proposal ID
    Edge Cases
      1) Should handle exactly 50% votes (should fail)
  16 passing (1s)
  1 failing
  1) Treasury
       Edge Cases
         Should handle exactly 50% votes (should fail):
     Error: VM Exception while processing transaction: reverted with reason string 'ERC20: transfer amount exceeds balance'
    at MockERC20._transfer (@openzeppelin/contracts/token/ERC20/ERC20.sol:229)
    at MockERC20.transfer (@openzeppelin/contracts/token/ERC20/ERC20.sol:115)
    at EdrProviderWrapper.request (node_modules\hardhat\src\internal\hardhat-network\provider\provider.ts:434:41)
    at HardhatEthersSigner.sendTransaction (node_modules\@nomicfoundation\hardhat-ethers\src\signers.ts:181:18)
    at send (node_modules\ethers\src.ts\contract\contract.ts:313:20)
    at Proxy.transfer (node_modules\ethers\src.ts\contract\contract.ts:352:16)
at Context.<anonymous> (test\Treasury.test.js:203:7)
```
Core error:
```
1) Treasury
     Edge Cases
       Should handle exactly 50% votes (should fail):
   Error: VM Exception while processing transaction: reverted with reason string 'ERC20: transfer amount exceeds balance'

```
**1) Treasury — Edge Cases**

**Should handle exactly 50% votes (should fail):**


---

## 1.2 Root Cause

The test attempts to simulate a voting scenario using a TinyToken with a total supply of **2**.  
However, during token distribution, the test transfers more tokens than the deployer actually owns.

This causes the ERC20 transfer to revert with:


This issue is **not** related to DAO logic, but caused by an incorrect token setup in the test.

---

## 1.3 Corrected Test Code
A corrected version of the test ensures that:
- The TinyToken total supply is 2.
- The deployer sends exactly 1 token to voter1 and 1 token to proposer.
- The DAO correctly handles the 50% voting threshold.

```javascript
describe("Edge Cases", function () {
  it("Should handle exactly 50% votes (should fail)", async function () {
    // Create a token with totalSupply = 2, so 1 vote = 50%
    const tinyToken = await MockToken.deploy("TinyToken", "TINY", 2n);
    await tinyToken.waitForDeployment();

    // Give 1 token to voter1 (50%), 1 to proposer (so they can propose)
    await tinyToken.transfer(voter1.address, 1n);
    await tinyToken.transfer(proposer.address, 1n);

    const dao = await DAOTreasury.deploy(tinyToken.target);
    await dao.waitForDeployment();

    // Fund treasury
    await owner.sendTransaction({ to: dao.target, value: ethers.parseEther("1") });

    // Propose
    await dao.connect(proposer).proposeTransfer(recipient.address, ethers.parseEther("0.1"), "50% test");

    // voter1 votes yes → 1 vote = 50% of totalSupply(2) → NOT > 50%
    await dao.connect(voter1).vote(0, true);

    // Should FAIL because 1 is not > (2 / 2) = 1
    await expect(dao.executeTransfer(0))
      .to.be.revertedWith("Not enough yes votes");
    });
  });
```
# 2. Slither Vulnerability Analysis

Below is the analysis of vulnerabilities detected by **Slither** when running:


---

### 2.2 Common Issues Reported by Slither

---
Slither produced warnings that fall into several typical categories.
Below is an explanation of common Slither findings and why they appear.
#### 2.2.1 Reentrancy Warning
Error Output：
```
(base) PS D:\hardhatDemo> slither .
'npx hardhat clean' running (wd: D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo)
'npx hardhat clean --global' running (wd: D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo)
'npx hardhat compile --force' running (wd: D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo)
INFO:Detectors:
Reentrancy in DAOTreasury.executeTransfer(uint256) (contracts/Treasury.sol#66-79):
        External calls:
        - (success,None) = proposal.to.call{value: proposal.amount}() (contracts/Treasury.sol#74)
        State variables written after the call(s):
        - proposal.executed = true (contracts/Treasury.sol#77)
        DAOTreasury.proposals (contracts/Treasury.sol#19) can be used in cross function reentrancies:
        - DAOTreasury.executeTransfer(uint256) (contracts/Treasury.sol#66-79)
        - DAOTreasury.getProposal(uint256) (contracts/Treasury.sol#81-101)
        - DAOTreasury.proposals (contracts/Treasury.sol#19)
        - DAOTreasury.proposeTransfer(address,uint256,string) (contracts/Treasury.sol#31-45)
        - DAOTreasury.vote(uint256,bool) (contracts/Treasury.sol#47-64)
Reentrancy in MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#60-70):
        External calls:
        - (success,None) = seller.call{value: amount}() (contracts/MultiSigEscrow.sol#64)
        State variables written after the call(s):
        - currentState = EscrowState.FundsReleased (contracts/MultiSigEscrow.sol#68)
        MultiSigEscrow.currentState (contracts/MultiSigEscrow.sol#12) can be used in cross function reentrancies:
        - MultiSigEscrow.approveRelease() (contracts/MultiSigEscrow.sol#48-58)
        - MultiSigEscrow.constructor(address,address,address) (contracts/MultiSigEscrow.sol#18-25)
        - MultiSigEscrow.currentState (contracts/MultiSigEscrow.sol#12)
        - MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#60-70)
        - MultiSigEscrow.getEscrowStatus() (contracts/MultiSigEscrow.sol#72-80)
        - MultiSigEscrow.inState(MultiSigEscrow.EscrowState) (contracts/MultiSigEscrow.sol#37-40)
        - MultiSigEscrow.receive() (contracts/MultiSigEscrow.sol#82-86)
        - escrowAmount = 0 (contracts/MultiSigEscrow.sol#67)
        MultiSigEscrow.escrowAmount (contracts/MultiSigEscrow.sol#8) can be used in cross function reentrancies:
        - MultiSigEscrow.deposit() (contracts/MultiSigEscrow.sol#42-46)
        - MultiSigEscrow.escrowAmount (contracts/MultiSigEscrow.sol#8)
        - MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#60-70)
        - MultiSigEscrow.receive() (contracts/MultiSigEscrow.sol#82-86)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities
INFO:Detectors:
DecentralizedEnergyCredit.constructor(string,string,address).name (contracts/DecentralizedEnergyCredit.sol#18) shadows:
        - ERC20.name() (node_modules/@openzeppelin/contracts/token/ERC20/ERC20.sol#62-64) (function)
        - IERC20Metadata.name() (node_modules/@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol#17) (function)
DecentralizedEnergyCredit.constructor(string,string,address).symbol (contracts/DecentralizedEnergyCredit.sol#18) shadows:
        - ERC20.symbol() (node_modules/@openzeppelin/contracts/token/ERC20/ERC20.sol#70-72) (function)
        - IERC20Metadata.symbol() (node_modules/@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol#22) (function)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#local-variable-shadowing
INFO:Detectors:
DecentralizedEnergyCredit.setCreditPrice(uint256) (contracts/DecentralizedEnergyCredit.sol#65-68) should emit an event for:
        - creditPrice = newPrice (contracts/DecentralizedEnergyCredit.sol#67)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#missing-events-arithmetic
INFO:Detectors:
Reentrancy in DAOTreasury.executeTransfer(uint256) (contracts/Treasury.sol#66-79):
        External calls:
        - (success,None) = proposal.to.call{value: proposal.amount}() (contracts/Treasury.sol#74)
        Event emitted after the call(s):
        - TransferExecuted(proposalId,proposal.to,proposal.amount) (contracts/Treasury.sol#78)
Reentrancy in MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#60-70):
        External calls:
        - (success,None) = seller.call{value: amount}() (contracts/MultiSigEscrow.sol#64)
        Event emitted after the call(s):
        - FundsReleased(seller,amount) (contracts/MultiSigEscrow.sol#69)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-3
INFO:Detectors:
2 different versions of Solidity are used:
        - Version constraint ^0.8.0 is used by:
                -^0.8.0 (node_modules/@openzeppelin/contracts/access/Ownable.sol#4)
                -^0.8.0 (node_modules/@openzeppelin/contracts/token/ERC20/ERC20.sol#4)
                -^0.8.0 (node_modules/@openzeppelin/contracts/token/ERC20/IERC20.sol#4)
                -^0.8.0 (node_modules/@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol#4)
                -^0.8.0 (node_modules/@openzeppelin/contracts/utils/Context.sol#4)
        - Version constraint ^0.8.20 is used by:
                -^0.8.20 (contracts/DecentralizedEnergyCredit.sol#2)
                -^0.8.20 (contracts/MultiSigEscrow.sol#2)
                -^0.8.20 (contracts/SupplyChainTracker.sol#2)
                -^0.8.20 (contracts/Treasury.sol#2)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#different-pragma-directives-are-used
INFO:Detectors:
Version constraint ^0.8.0 contains known severe issues (https://solidity.readthedocs.io/en/latest/bugs.html)
        - FullInlinerNonExpressionSplitArgumentEvaluationOrder
        - MissingSideEffectsOnSelectorAccess
        - AbiReencodingHeadOverflowWithStaticArrayCleanup
        - DirtyBytesArrayToStorage
        - DataLocationChangeInInternalOverride
        - NestedCalldataArrayAbiReencodingSizeValidation
        - SignedImmutables
        - ABIDecodeTwoDimensionalArrayMemory
        - KeccakCaching.
It is used by:
        - ^0.8.0 (node_modules/@openzeppelin/contracts/access/Ownable.sol#4)
        - ^0.8.0 (node_modules/@openzeppelin/contracts/token/ERC20/ERC20.sol#4)
        - ^0.8.0 (node_modules/@openzeppelin/contracts/token/ERC20/IERC20.sol#4)
        - ^0.8.0 (node_modules/@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol#4)
        - ^0.8.0 (node_modules/@openzeppelin/contracts/utils/Context.sol#4)
Version constraint ^0.8.20 contains known severe issues (https://solidity.readthedocs.io/en/latest/bugs.html)
        - VerbatimInvalidDeduplication
        - FullInlinerNonExpressionSplitArgumentEvaluationOrder
        - MissingSideEffectsOnSelectorAccess.
It is used by:
        - ^0.8.20 (contracts/DecentralizedEnergyCredit.sol#2)
        - ^0.8.20 (contracts/MultiSigEscrow.sol#2)
        - ^0.8.20 (contracts/SupplyChainTracker.sol#2)
        - ^0.8.20 (contracts/Treasury.sol#2)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#incorrect-versions-of-solidity
INFO:Detectors:
Low level call in MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#60-70):
        - (success,None) = seller.call{value: amount}() (contracts/MultiSigEscrow.sol#64)
Low level call in DAOTreasury.executeTransfer(uint256) (contracts/Treasury.sol#66-79):
        - (success,None) = proposal.to.call{value: proposal.amount}() (contracts/Treasury.sol#74)
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#low-level-calls
INFO:Detectors:
DAOTreasury.totalVotingPower (contracts/Treasury.sol#20) should be immutable
DAOTreasury.votingToken (contracts/Treasury.sol#18) should be immutable
Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#state-variables-that-could-be-declared-immutable
INFO:Slither:. analyzed (9 contracts with 100 detectors), 14 result(s) found
```

# 3. Slither Vulnerability Report Summary

This section summarizes all warnings generated by **Slither** and explains their potential risks in smart contract security.

---

### 3.1 Reentrancy Vulnerabilities

Slither reports reentrancy risks in two contracts:

- `DAOTreasury.executeTransfer()`
- `MultiSigEscrow.finalizeRelease()`

#### Cause
Both functions:
- Make an **external call using `.call{value: ...}()`**  
- Update state **after** the external call  
- Emit events **after** the external call  
- Use state variables shared across multiple functions

#### Risk
If the external address (`proposal.to`, `seller`) is malicious and can receive ETH with arbitrary fallback logic, it may re-enter the contract and manipulate internal state before the function finishes, leading to:

- double withdrawals  
- modifying proposal/execution state  
- manipulating escrow transitions

#### Severity
**High**, because reentrancy is historically one of the most dangerous vulnerabilities (e.g., The DAO hack).

---

### 3.2 Variable Shadowing

In `DecentralizedEnergyCredit` constructor:

- `name` shadows ERC20’s `name()`
- `symbol` shadows ERC20’s `symbol()`

#### Cause
Local variables share the same name as inherited function names.

#### Risk
- Confusing code behavior  
- Wrong values assigned  
- Unexpected override-like behavior  

This is **not a critical security risk**, but affects code clarity and maintainability.

#### Severity
**Low**

---

### 3.3 Missing Events on State Changes

`DecentralizedEnergyCredit.setCreditPrice()` updates:

creditPrice = newPrice but does not emit an event.

#### Risk
- Off-chain systems cannot track changes  
- Harder to audit contract behavior  
- Potentially misleading price updates in UI or indexers  

#### Severity
**Low**

---

### 3.4 Different Solidity Versions Used

Slither detects two version constraints:

- `^0.8.0` (OpenZeppelin)
- `^0.8.20` (your contracts)

#### Risk
- Inconsistent compiler behavior  
- Unexpected optimization decisions  
- Harder to ensure compatibility  
- Potential exposure to version-specific compiler bugs  

#### Severity
**Medium**

---

### 3.5 Known Solidity Compiler Bugs

Slither identifies that both `^0.8.0` and `^0.8.20` have existing known severe issues listed in the official Solidity bug tracker.

#### Risk
Compiler bugs may cause:

- Miscompiled logic  
- Incorrect ABI encoding  
- Storage corruption  
- Reentrancy due to compiler misbehavior  

These risks vary depending on contract usage, but they are non-zero.

#### Severity
**Medium**

---

### 3.6 Low-Level Calls (`.call`)

Slither warns about:

- `seller.call{value: amount}()`
- `proposal.to.call{value: proposal.amount}()`

#### Risk
Low-level calls:
- Do **not propagate errors automatically**
- Allow fallback execution on malicious contracts
- Bypass type safety
- Are more susceptible to reentrancy

Often, `.call` should be replaced with:
- `transfer`  
- `send`  
- or guarded with reentrancy protections

#### Severity
**High**, because low-level calls often cause reentrancy and failure-handling issues.

---

### 3.7 Variables Should Be Marked `immutable`

Slither suggests:

- `DAOTreasury.totalVotingPower`
- `DAOTreasury.votingToken`

should be made immutable.

#### Risk
- Variables that should never change could be accidentally modified  
- Increase trust assumptions  
- Less gas-efficient than immutable storage  

#### Severity
**Low**

---

### 3.8 Overall Risk Summary

| Category                           | Severity | Summary |
|-----------------------------------|----------|---------|
| Reentrancy vulnerabilities         | **High** | External calls before state updates allow attackers to re-enter |
| Low-level calls                    | **High** | Unsafe `.call()` patterns create attack surfaces |
| Compiler version inconsistencies   | Medium   | Multiple Solidity versions increase maintenance and bug exposure |
| Known compiler bugs                | Medium   | Exposes contract to rare but real compiler-level issues |
| Missing event emission             | Low      | Reduces transparency but not a security flaw |
| Variable shadowing                 | Low      | Readability risk, not security-critical |
| Should be immutable                | Low      | Gas optimization + trust assurance |

---

### 3.9 Conclusion

The most critical issues involve **reentrancy** and **unsafe low-level calls**.  
These should be addressed immediately by:

- Moving state updates **before** external calls  
- Adding `ReentrancyGuard`  
- Emitting events after state changes  
- Reviewing fallback-safe transfer patterns  

Other warnings are best-practice issues but still important for code robustness and maintainability.

# 4. URL for four contracts

### 4.1 text output from the verification tool
```
(base) PS D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo> npx hardhat verify --network sepolia 0x816aC3c60632819155D7097FC67a95C600662c0F "EnergyCredit" "ECRED" 0xF43ce689Cc78422941586123732fB2AB2e17e0D2
[dotenv@17.2.3] injecting env (2) from .env -- tip: ⚙️  suppress all logs with { quiet: true }
[INFO] Sourcify Verification Skipped: Sourcify verification is currently disabled. To enable it, add the following entry to your Hardhat configuration:

sourcify: {
  enabled: true
}

Or set 'enabled' to false to hide this message.

For more information, visit https://v2.hardhat.org/hardhat-runner/plugins/nomicfoundation-hardhat-verify#verifying-on-sourcify
The contract 0x816aC3c60632819155D7097FC67a95C600662c0F has already been verified on the block explorer. If you're trying to verify a partially verified contract, please use the --force flag.
https://sepolia.etherscan.io/address/0x816aC3c60632819155D7097FC67a95C600662c0F#code

(base) PS D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo> npx hardhat verify --network sepolia 0xd158E940806B01970a2B92b2b45572F09F6F5B84 0xF43ce689Cc78422941586123732fB2AB2e17e0D2 0x70997970C51812dc3A010C7d01b50e0d17dc79C8 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC        
[dotenv@17.2.3] injecting env (2) from .env -- tip: 🔑 add access controls to secrets: https://dotenvx.com/ops
[INFO] Sourcify Verification Skipped: Sourcify verification is currently disabled. To enable it, add the following entry to your Hardhat configuration:

sourcify: {
  enabled: true
}

Or set 'enabled' to false to hide this message.

For more information, visit https://v2.hardhat.org/hardhat-runner/plugins/nomicfoundation-hardhat-verify#verifying-on-sourcify
Successfully submitted source code for contract
contracts/MultiSigEscrow.sol:MultiSigEscrow at 0xd158E940806B01970a2B92b2b45572F09F6F5B84
for verification on the block explorer. Waiting for verification result...

Successfully verified contract MultiSigEscrow on the block explorer.
https://sepolia.etherscan.io/address/0xd158E940806B01970a2B92b2b45572F09F6F5B84#code

(base) PS D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo> npx hardhat verify --network sepolia 0x5f391932eb5BA393C93F70d7a50F592C71cE9D97 0xF43ce689Cc78422941586123732fB2AB2e17e0D2 0x70997970C51812dc3A010C7d01b50e0d17dc79C8 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC        
[dotenv@17.2.3] injecting env (2) from .env -- tip: ⚙️  write to custom object with { processEnv: myObject }
[INFO] Sourcify Verification Skipped: Sourcify verification is currently disabled. To enable it, add the following entry to your Hardhat configuration:

sourcify: {
  enabled: true
}

Or set 'enabled' to false to hide this message.

For more information, visit https://v2.hardhat.org/hardhat-runner/plugins/nomicfoundation-hardhat-verify#verifying-on-sourcify
Successfully submitted source code for contract
contracts/SupplyChainTracker.sol:SupplyChainTracker at 0x5f391932eb5BA393C93F70d7a50F592C71cE9D97
for verification on the block explorer. Waiting for verification result...

Successfully verified contract SupplyChainTracker on the block explorer.
https://sepolia.etherscan.io/address/0x5f391932eb5BA393C93F70d7a50F592C71cE9D97#code

(base) PS D:\major\hkust\2025\blockchain\hw\hw2\code\hardhatDemo> npx hardhat verify --network sepolia 0xD304083Ee81b500D186c839B8D74EE528EfC9672 0x816aC3c60632819155D7097FC67a95C600662c0F
[dotenv@17.2.3] injecting env (2) from .env -- tip: 🔑 add access controls to secrets: https://dotenvx.com/ops
[INFO] Sourcify Verification Skipped: Sourcify verification is currently disabled. To enable it, add the following entry to your Hardhat configuration:

sourcify: {
  enabled: true
}

Or set 'enabled' to false to hide this message.

For more information, visit https://v2.hardhat.org/hardhat-runner/plugins/nomicfoundation-hardhat-verify#verifying-on-sourcify
The contract 0xD304083Ee81b500D186c839B8D74EE528EfC9672 has already been verified on the block explorer. If you're trying to verify a partially verified contract, please use the --force flag.
https://sepolia.etherscan.io/address/0xD304083Ee81b500D186c839B8D74EE528EfC9672#code
```

### 4.2 URL for four contracts in homework1
Verification URLs from Etherscan (all contracts successfully verified on Sepolia):

- DecentralizedEnergyCredit: https://sepolia.etherscan.io/address/0x816aC3c60632819155D7097FC67a95C600662c0F#code
- MultiSigEscrow: https://sepolia.etherscan.io/address/0xd158E940806B01970a2B92b2b45572F09F6F5B84#code
- SupplyChainTracker: https://sepolia.etherscan.io/address/0x5f391932eb5BA393C93F70d7a50F592C71cE9D97#code
- Treasury: https://sepolia.etherscan.io/address/0xD304083Ee81b500D186c839B8D74EE528EfC9672#code








