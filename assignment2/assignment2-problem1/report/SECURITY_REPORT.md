## **Vulnerability Report (Based on Slither Static Analysis)**

**Author:** Zhuang Yuting
**Generated via:** Slither + Manual Review

### 1. Introduction

This report documents a static-analysis–based security audit of four Solidity smart contracts (Problem 1–4).
Using **Slither**, supplemented with manual reasoning, the audit identifies vulnerabilities including:

- Reentrancy
- Unsafe low-level calls
- Improper event emission
- Compiler-version risks
- Naming convention inconsistencies
- Non-immutable variables that should be immutable

All identified issues were fixed and documented.

### 2. Methodology

### **Tools Used**

1. **Slither** → static analysis detecting common vulnerability patterns
2. **Manual Review** → checked CEI pattern, event completeness, logic correctness
3. **Patch Development** → applied Solidity best practices for safety

### 3. Vulnerability Report (Summary Table)

| ID     | Contract           | Vulnerability                     | Severity | Description                                                  | Recommended Fix                                             |
| ------ | ------------------ | --------------------------------- | -------- | ------------------------------------------------------------ | ----------------------------------------------------------- |
| **V1** | Problem2, Problem3 | Missing events                    | Medium   | Critical state updates (`pricePerCredit`, `totalVotingPower`) done without event emission | Add events like `PriceUpdated`, `TotalVotingPowerUpdated`   |
| **V2** | Problem4, Problem3 | Reentrancy                        | High     | External calls occur before state updates or event emission  | Apply CEI pattern; optionally use ReentrancyGuard           |
| **V3** | Problem4           | Unsafe low-level call             | Medium   | `.call{value:amount}()` without revert forwarding            | Use `require(success)` or switch to safer `.transfer`       |
| **V4** | All                | Compiler version ^0.8.20 unsafe   | High     | Known Solidity compiler bugs documented by the security advisory | Upgrade to `pragma solidity ^0.8.26`                        |
| **V5** | Problem2–4         | Missing `immutable`               | Low      | Roles like admin / buyer / seller never change               | Declare as `immutable`                                      |
| **V6** | Problem1           | Naming convention violation       | Low      | Parameters named `_new` violate mixedCase                    | Use descriptive names like `newManufacturer`                |
| **V7** | Problem3           | Event emitted after external call | Medium   | Allows partial execution on failures                         | Emit event *before* external call or after checking success |

### 4. Fix Summary by Contract

#### **Problem 1 – SupplyChainTracker**

##### Issues

- Naming convention violations (`_new`)
- Minor stylistic clarity issues

##### Fix

- Updated names to `newManufacturer`, etc.
- No major security issues found

#### **Problem 2 – EnergyCredits**

##### Issues

- Missing price-change event
- `admin` could be immutable

##### Fix

- Added `PriceUpdated(uint256 oldPrice, uint256 newPrice)`
- Declared `admin` as `immutable` for efficiency and clarity

#### **Problem 3 – TreasuryDAO**

##### Issues

- Reentrancy risk in `executeTransfer`
- Missing event for total voting power update
- admin not immutable

##### Fix

- Applied CEI pattern
- Added `TotalVotingPowerUpdated(uint256 oldVal, uint256 newVal)`
- Marked `admin` as `immutable`

#### **Problem 4 – Escrow**

##### Issues

- Reentrancy risk due to low-level call
- Role addresses not immutable

##### Fix

- Applied CEI and zeroized state before external call
- Required success of low-level call
- Marked `buyer`, `seller`, `mediator` as immutable

### 5. Conclusion

The contracts have been significantly improved in terms of:

- Safety (reentrancy eliminated)
- Transparency (full event coverage)
- Gas efficiency (use of immutable)
- Best practices compliance (naming, compiler version)