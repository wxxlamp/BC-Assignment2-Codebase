

# CSIT5760 – Assignment 2

## **Problem 1: Automated Smart-Contract Testing and Formal Verification**

### **Testing framework:** Foundry (Forge)

### ![image-20251127200316972](image-20251127200316972.png)

### Assignment 1 – Problem 1

------

## 1. Test Cases (Unit + Integration, Coverage > 50%)

### Tested functions

- `updateStatus()`
- `getHistory()`
- `getRewardBalance()`
- `getHistoryLength()`
- constructor role setup

### Tested scenarios

| Test Case                                                    | Expected Result |
| ------------------------------------------------------------ | --------------- |
| Authorized user calls `updateStatus`                         | Pass            |
| Unauthorized user calls `updateStatus`                       | Revert          |
| Empty status string                                          | Revert          |
| History grows correctly                                      | Pass            |
| ERC20 reward minted                                          | Pass            |
| Multi-role full flow (Manufacturer → Distributor → Retailer) | Pass            |

### Coverage result for `problem1.sol`

![image-20251127110816253](image-20251127110816253.png)

------

## 2. Failed → Fixed Test Case

![image-20251127112358433](image-20251127112358433.png)

**Failure scenario:**

- `updateStatus("")` originally did not reject an empty string
- Test expected a revert, but no revert happened → **FAIL**

**Fix applied:**

```solidity
require(bytes(newStatus).length > 0, "Status cannot be empty");
```

**After fix:**

- Same test passed successfully → **PASS**

![image-20251127112732663](image-20251127112732663.png)

------

## 3. Vulnerability Scanning Tool

Tool used: **Slither**

![image-20251127120309217](image-20251127120309217.png)

------

## 4. Vulnerability Report Table

| Description                                                  | Severity      | Fix / Action                                       |
| ------------------------------------------------------------ | ------------- | -------------------------------------------------- |
| Variable `REWARD_PER_UPDATE` is not in mixedCase (reported by Slither) | Low           | Renamed to `rewardPerUpdate`                       |
| Multiple Solidity versions detected due to OpenZeppelin imports | Low           | No action required. Dependency-related             |
| No critical vulnerabilities detected                         | Informational | Contract considered safe based on Slither analysis |

------

## 5. Testnet Deployment & Verification

> The SupplyChainTracker contract was successfully deployed to the Sepolia test network using Remix and MetaMask.
>
> Deployed contract address:
> 0xAF96666FbDfaFcC63F2d70E517493a4E7177293b
>
> Etherscan (Sepolia) verification link:
> https://sepolia.etherscan.io/address/0xAF96666FbDfaFcC63F2d70E517493a4E7177293b
>
> ##### Additional Verification Platforms:
>
> Sourcify verification successful.
> https://repo.sourcify.dev/11155111/0xAF96666FbDfaFcC63F2d70E517493a4E7177293b/
>
> Blockscout verification successful.
> https://eth-sepolia.blockscout.com/address/0xAF96666FbDfaFcC63F2d70E517493a4E7177293b?tab=contract
>
> Routescan verification successful.
> https://testnet.routescan.io/address/0xAF96666FbDfaFcC63F2d70E517493a4E7177293b/contract/11155111/code
>
> 

![image-20251127182356277](image-20251127182356277.png)

------

### Assignment 1 – Problem 2

------

## 1. Test Cases (Unit + Integration, Coverage > 50%)

### Tested functions

- `registerProducer()`
- `mintCredits()`
- `buyCredits()`
- `transferCredits()`
- `redeemCredits()`
- `setPerCreditPrice()`
- `getMarketSummary()`
- `constructor (RenewableEnergyCredits)`

### Tested scenarios

| Test Case                               | Expected Result |
| --------------------------------------- | --------------- |
| Admin registers a producer              | Pass            |
| Non-admin tries to register producer    | Revert          |
| Register zero address as producer       | Revert          |
| Registered producer mints credits       | Pass            |
| Non-producer tries to mint              | Revert          |
| Mint 0 credits                          | Revert          |
| User buys credits with enough ETH       | Pass            |
| User buys credits with insufficient ETH | Revert          |
| Extra ETH is refunded after buying      | Pass            |
| User transfers credits                  | Pass            |
| Transfer 0 credits                      | Revert          |
| User redeems credits                    | Pass            |
| Redeem without enough balance           | Revert          |
| Redeem 0 credits                        | Revert          |
| Admin updates credit price              | Pass            |
| Non-admin updates price                 | Revert          |
| Get correct market summary              | Pass            |
| Initial contract state correct          | Pass            |
| Constructor reverts if price is 0       | Revert          |

### Coverage result for `problem2.sol`

![image-20251127184234728](image-20251127184234728.png)

------

## 2. Failed → Fixed Test Case

![image-20251127184932445](image-20251127184932445.png)

**Failure scenario:**

- The function `mintCredits()` originally did **not validate** that the minting amount must be greater than zero.
- As a result, calling `mintCredits(0)` did **not revert**, causing the following test to fail:

```
test_RevertIfMintZeroAmount()
```

**Fix applied:**

```
// Added input validation to prevent zero-amount minting
require(amount > 0, "Amount must be greater than zero");
```

**After fix:**

- The same test passed successfully → **PASS**
- The contract now correctly rejects zero-value minting, improving logical correctness and safety.

![image-20251127184959152](image-20251127184959152.png)

------

## 3. Vulnerability Scanning Tool

Tool used: **Slither**

![image-20251127185545124](image-20251127185545124.png)

------

## 4. Vulnerability Report Table

| Description                                                  | Severity           | Fix / Action                                                 |
| ------------------------------------------------------------ | ------------------ | ------------------------------------------------------------ |
| Low-level call detected in `buyCredits()` when refunding excess Ether and transferring payment to admin | Low                | Kept intentionally. Protected by `nonReentrant` modifier, Checks-Effects-Interactions pattern, and explicit return value checks. Safe by design. |
| Potential reentrancy risk in `buyCredits()` before fix       | High (theoretical) | Fixed by adding `ReentrancyGuard` and applying the Checks-Effects-Interactions pattern |
| Multiple Solidity versions detected due to OpenZeppelin imports | Informational      | No action needed. This is a dependency-related version mismatch and does not impact security |

------

## 5. Testnet Deployment & Verification

> The contract was successfully deployed to the Sepolia test network using Remix and MetaMask.
>
> Deployed contract address:
> 0xc16ccE2b6917B9CC81325bFe021C4D2dc2298726
>
> Etherscan (Sepolia) verification link:
> https://sepolia.etherscan.io/address/0xc16ccE2b6917B9CC81325bFe021C4D2dc2298726
>
> ##### Additional Verification Platforms:
>
> Sourcify verification successful.
> https://repo.sourcify.dev/11155111/0xc16ccE2b6917B9CC81325bFe021C4D2dc2298726/
>
> Blockscout verification successful.
> https://eth-sepolia.blockscout.com/address/0xc16ccE2b6917B9CC81325bFe021C4D2dc2298726?tab=contract
>
> Routescan verification successful.
> https://testnet.routescan.io/address/0xc16ccE2b6917B9CC81325bFe021C4D2dc2298726/contract/11155111/code

![image-20251127191413469](image-20251127191413469.png)

------

### Assignment 1 – Problem 3

------

## 1. Test Cases (Unit + Integration, Coverage > 50%)

### Tested functions

- `proposeTransfer()`
- `vote()`
- `executeTransfer()`
- `getProposal()` / `getProposalCount()` / constructor (ERC20 init)

### Tested scenarios

| Test Case                                          | Expected Result |
| -------------------------------------------------- | --------------- |
| Initial governance tokens are minted to deployer   | Pass            |
| Member can create a proposal                       | Pass            |
| Non-member cannot create proposal                  | Revert          |
| Cannot create proposal with zero address           | Revert          |
| Cannot create proposal with zero amount            | Revert          |
| Member can vote **yes**                            | Pass            |
| Member can vote **no**                             | Pass            |
| Same address cannot vote twice                     | Revert          |
| Non-member cannot vote                             | Revert          |
| Proposal executes when yes votes > 50% supply      | Pass            |
| Execution fails when yes votes < 50%               | Revert          |
| Execution fails if treasury has insufficient funds | Revert          |
| Executed proposal cannot be executed again         | Revert          |
| Proposal count increases correctly                 | Pass            |

### Coverage result for `problem3.sol`

![image-20251127192610096](image-20251127192610096.png)

------

## 2. Failed → Fixed Test Case

![image-20251127193014741](image-20251127193014741.png)

- **Failure scenario:**

  - The `proposeTransfer()` function did **not reject a proposal with a zero transfer amount**
  - A proposal with `amount = 0` was still accepted and created successfully
  - The test case `test_RevertIfZeroAmount()` expected a revert, but no revert occurred → **FAIL**

  **Fix applied:**

  ```
  // Added validation to prevent zero-amount proposals
  require(amount > 0, "Amount must be greater than zero");
  ```

  (Inserted inside `proposeTransfer()`)

  **After fix:**

  - Zero-amount proposals are now rejected correctly
  - The same test passed successfully → **PASS**

![image-20251127192913525](image-20251127192913525.png)

------

## 3. Vulnerability Scanning Tool

Tool used: **Slither**

![image-20251127194908883](image-20251127194908883.png)

------

## 4. Vulnerability Report Table

| Description                                                  | Severity             | Fix / Action                                                 |
| ------------------------------------------------------------ | -------------------- | ------------------------------------------------------------ |
| Low-level call detected in `executeTransfer()` when sending Ether to proposal target | Low (Informational)  | Function uses `call{value}` intentionally. State is updated before transfer and balance is checked. Consider acceptable risk |
| Potential reentrancy surface via external Ether transfer     | Medium (Theoretical) | Mitigated by setting `executed = true` before transfer and strict proposal validation |
| Multiple Solidity versions in OpenZeppelin imports           | Low                  | Dependency-based, no action required                         |
| No critical vulnerabilities detected                         | Informational        | Contract considered safe based on analysis                   |

------

## 5. Testnet Deployment & Verification

> The contract was successfully deployed to the Sepolia test network using Remix and MetaMask.
>
> Deployed contract address:
> 0xA684663c37cB7213Db985cA2B4Af3f6E614333ca
>
> Etherscan (Sepolia) verification link:
>
> https://sepolia.etherscan.io/address/0xA684663c37cB7213Db985cA2B4Af3f6E614333ca
>
> ##### Additional Verification Platforms:
>
> Sourcify verification successful.
> https://repo.sourcify.dev/11155111/0xA684663c37cB7213Db985cA2B4Af3f6E614333ca/
>
> Blockscout verification successful.
> https://eth-sepolia.blockscout.com/address/0xA684663c37cB7213Db985cA2B4Af3f6E614333ca?tab=contract
>
> Routescan verification successful.
> https://testnet.routescan.io/address/0xA684663c37cB7213Db985cA2B4Af3f6E614333ca/contract/11155111/code

![image-20251127195550734](image-20251127195550734.png)

------

### Assignment 1 – Problem 4

------

## 1. Test Cases (Unit + Integration, Coverage > 50%)

### **Tested functions**

- `deposit()`
- `approveRelease()`
- `finalizeRelease()`
- `getEscrowStatus()`

### Tested scenarios

| Test Case                                       | Expected Result  |
| ----------------------------------------------- | ---------------- |
| Buyer deposits valid Ether into escrow          | Pass             |
| Non-buyer tries to deposit                      | Revert           |
| Deposit value is 0                              | Revert           |
| Buyer attempts to deposit twice                 | Revert           |
| Participant approves without deposit            | Revert           |
| Unauthorized user attempts approval             | Revert           |
| Same participant approves twice                 | Revert           |
| Two approvals reached (auto-release triggered)  | Pass             |
| Finalize release with less than 2 approvals     | Revert           |
| Finalize release successfully with ≥2 approvals | Pass             |
| Finalize release twice                          | Revert           |
| Escrow status before deposit                    | "Pending"        |
| Escrow status after deposit but <2 approvals    | "Pending"        |
| Escrow status after funds released              | "Funds Released" |

### Coverage result for `problem4.sol`

![image-20251127200343979](image-20251127200343979.png)

------

## 2. Failed → Fixed Test Case

![image-20251127200850827](image-20251127200850827.png)

**Failure scenario:**

- `finalizeRelease()` could be called a second time after the funds were already released
- The second call did **not revert**, causing `test_RevertIfFinalizeTwice()` to fail

**Fix applied:**

```solidity
require(!fundsReleased, "Funds already released");
```

**After fix:**

- Same test passed successfully → **PASS**

![image-20251127200923218](image-20251127200923218.png)

------

## 3. Vulnerability Scanning Tool

Tool used: **Slither**

![image-20251127201255917](image-20251127201255917.png)

------

## 4. Vulnerability Report Table

| **Description**                                              | **Severity** | **Fix / Action**                                             |
| ------------------------------------------------------------ | ------------ | ------------------------------------------------------------ |
| Use of low-level call in `_releaseFunds()` to transfer Ether to seller: `address(seller).call{value: amount}("")` may lead to unexpected behavior or reentrancy if the recipient is a malicious contract | Medium       | Keep using Checks–Effects–Interactions pattern (already applied), set escrowAmount to 0 and fundsReleased = true *before* the call. Optionally add `ReentrancyGuard` modifier to enhance safety |
| Potential reentrancy risk during Ether transfer to seller in `_releaseFunds()` | Medium       | State updated before external call (`escrowAmount = 0; fundsReleased = true`) prevents reentrancy attack. Further mitigation: add `nonReentrant` (if imported) |
| Reliance on low-level call which does not automatically bubble errors without `require(ok)` | Low          | Already handled with `require(ok, "Ether transfer failed")` to ensure execution reverts on failure |

------

## 5. Testnet Deployment & Verification

> The contract was successfully deployed to the Sepolia test network using Remix and MetaMask.
>
> Deployed contract address:
> 0x3d12400648DAF97C6b9855cf51E9C72802912b6a
>
> Etherscan (Sepolia) verification link:
>
> https://sepolia.etherscan.io/address/0x3d12400648DAF97C6b9855cf51E9C72802912b6a
>
> ##### Additional Verification Platforms:
>
> Sourcify verification successful.
> https://repo.sourcify.dev/11155111/0x3d12400648DAF97C6b9855cf51E9C72802912b6a/
>
> Blockscout verification successful.
> https://eth-sepolia.blockscout.com/address/0x3d12400648DAF97C6b9855cf51E9C72802912b6a?tab=contract
>
> Routescan verification successful.
> https://testnet.routescan.io/address/0x3d12400648DAF97C6b9855cf51E9C72802912b6a/contract/11155111/code

![image-20251127202234048](image-20251127202234048.png)

