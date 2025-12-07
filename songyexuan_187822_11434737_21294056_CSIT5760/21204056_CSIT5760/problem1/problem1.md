# Vulnerability Report – Assignment 2 Problem 1

This document summarises the static-analysis style findings and manual review
for all smart contracts developed in Assignment 1:

- `SupplyChainTracker`
- `EnergyCreditTrading`
- `DecentralizedTreasury`
- `MultiSigEscrow`

Severity levels are:

- **Critical** – Easily exploitable, loss of funds / ownership.
- **High** – Serious impact, but may require specific conditions.
- **Medium** – Important liveness / UX / economic risks.
- **Low** – Minor issues, gas / scalability / minor behaviour surprises.
- **Informational** – Design notes, assumptions, or documentation gaps.

---

## 1. SupplyChainTracker

### Overview

`SupplyChainTracker` is a simple supply-chain status tracker with three
authorised roles (manufacturer, distributor, retailer). Each authorised
address can append a status string to the `productHistory` and earn a fixed
reward in an internal balance mapping.

No reentrancy or arithmetic issues were found. Findings are mainly related to
gas efficiency and incentive design.

### Findings

| ID  | Contract            | Component              | Description                                                                                                                       | Severity      | Fix Summary                                                                                                                             | Status    |
|-----|---------------------|------------------------|-----------------------------------------------------------------------------------------------------------------------------------|---------------|-----------------------------------------------------------------------------------------------------------------------------------------|-----------|
| S1  | SupplyChainTracker  | `getHistory()`         | `getHistory()` returns the full dynamic `string[] productHistory`. As the history grows, on-chain calls can become very gas-costly or fail. | Low           | Optionally provide a paginated getter (e.g. `getHistoryRange(start,end)`) and/or rely on `getStatusByIndex()` for frontends.         | Accepted  |
| S2  | SupplyChainTracker  | `updateStatus()`       | Authorised addresses can call `updateStatus()` arbitrarily often and receive a fixed reward each time. No rate limiting or uniqueness check, so a dishonest participant could “farm” rewards with meaningless statuses. | Informational | Depending on business rules, add a minimal time interval per address, or only reward certain state transitions / non-duplicate updates. | Accepted  |
| S3  | SupplyChainTracker  | `getRewardBalance()`   | The function uses a `validAddress` modifier and reverts for the zero address, even though it is a view-only read. This is safe but strict and may surprise callers. | Informational | Either keep the strict behaviour and document it, or relax the check for view functions and only enforce non-zero addresses on state-changing operations. | Accepted  |

**Remarks:**  
The contract uses clear role-based access control and Solidity `^0.8.20`,
which mitigates overflow/underflow issues. No critical issues found.

---

## 2. EnergyCreditTrading

### Overview

`EnergyCreditTrading` implements a simple marketplace for renewable energy
credits (RECs) with producer minting, ETH purchases with refunds, transfers,
redeems, and a withdraw function for the admin. It uses a custom
`nonReentrant` guard and follows Checks–Effects–Interactions.

No direct reentrancy or arithmetic issues were identified. Most findings
relate to admin control and economic design.

### Findings

| ID  | Contract             | Component            | Description                                                                                                                       | Severity      | Fix Summary                                                                                                                            | Status    |
|-----|----------------------|----------------------|-----------------------------------------------------------------------------------------------------------------------------------|---------------|----------------------------------------------------------------------------------------------------------------------------------------|-----------|
| E1  | EnergyCreditTrading  | `withdraw()`         | Admin can call `withdraw(to, amount)` without an explicit balance check. If `amount > address(this).balance`, the call will revert. Not exploitable by attackers, but may surprise the admin. | Low           | Add `require(amount <= address(this).balance, "insufficient balance");` before the external call, and/or provide a helper view to show max withdrawable amount. | Accepted  |
| E2  | EnergyCreditTrading  | `buyCredits()`       | `buyCredits()` uses an external call to refund overpayment and is protected by `nonReentrant`. CEI is followed, but this remains an interaction point with untrusted addresses. | Informational | Keep `nonReentrant` and CEI. If more state changes are added after the refund in future versions, reassess reentrancy risk.           | Accepted  |
| E3  | EnergyCreditTrading  | `setPrice()`         | The admin can arbitrarily change `creditPrice`. This centralises pricing power and requires users to trust the admin not to set abusive prices. | Informational | Document the trust model; for production use, consider multi-sig, timelocks, or governance mechanisms for price updates.              | Accepted  |
| E4  | EnergyCreditTrading  | Accounting design    | `totalCreditsIssued`, `totalCreditsSold`, `totalCreditsRedeemed`, and `totalRevenue` are maintained for statistics only. They are not enforced as solvency constraints, so there is no on-chain guarantee that credits are backed by revenue. | Informational | Clarify that these metrics are informational. If backing/solvency guarantees are required, add checks before minting or withdrawing.  | Accepted  |

**Remarks:**  
Security primitives (nonReentrant, CEI, no `tx.origin`) are used correctly.
Findings are design- and governance-related rather than exploitable bugs.

---

## 3. DecentralizedTreasury

### Overview

`DecentralizedTreasury` is a DAO-style treasury that uses an external ERC20
token for voting power. It supports transfer proposals, token-weighted voting
with a simple snapshot model, quorum, majority checks, and two-step admin
transfer. The execution path is protected with a reentrancy guard and CEI.

No critical vulnerabilities were identified. Findings focus on governance and
liveness considerations.

### Findings

| ID  | Contract               | Component                      | Description                                                                                                                    | Severity      | Fix Summary                                                                                                                                     | Status   |
|-----|------------------------|--------------------------------|--------------------------------------------------------------------------------------------------------------------------------|---------------|-------------------------------------------------------------------------------------------------------------------------------------------------|----------|
| D1  | DecentralizedTreasury  | `proposeTransfer()` / balance  | `proposeTransfer()` requires `address(this).balance >= amount` at proposal creation, but balances can change before execution. A previously valid proposal may become non-executable and revert on `executeTransfer()`. | Low           | Optionally remove the balance check at creation time and only check at execution, or document that funds for a proposal must remain reserved. | Accepted |
| D2  | DecentralizedTreasury  | Snapshot voting model          | `totalVotingPowerSnapshot` is taken from `votingToken.totalSupply()` at creation, and each voter’s power is recorded on first vote. Later balance changes do not affect recorded votes. This is by design but may surprise users. | Informational | Document that voting uses a per-proposal snapshot model. If stronger guarantees are needed, use ERC20Votes or a full snapshot token.          | Accepted |
| D3  | DecentralizedTreasury  | `emergencyPause()`             | `emergencyPause()` sets `snapshotDelaySeconds` to a very large value, effectively preventing new votes from starting and bypassing the bound enforced in `setSnapshotDelay()`. This centralises emergency power in the admin. | Informational | Document the emergency powers of the admin. In a production DAO, consider restricting this via multi-sig or time-locked governance.          | Accepted |
| D4  | DecentralizedTreasury  | Admin transfer (`pendingAdmin`) | Once `pendingAdmin` is set, there is no direct cancel function; the only paths are accept or overwrite by a new proposal later. This is mainly an operational/UX issue. | Informational | Optionally add a `cancelPendingAdmin()` function for the current admin, or keep behaviour and document the expected admin handover flow.     | Accepted |

**Remarks:**  
The contract follows CEI and uses `nonReentrant` on execution. The main risks
are around governance assumptions, not technical exploits.

---

## 4. MultiSigEscrow

### Overview

`MultiSigEscrow` is a three-party escrow between buyer, seller, and mediator.

- Funds are deposited once by the buyer.
- Any two of the three parties can approve release to the seller.
- Refund approvals are tracked separately:
  - Either all three approve refund; or  
  - After a 30-day timeout, at least one party approves refund → emergency refund to buyer.
- Uses OpenZeppelin `ReentrancyGuard` and `Address.sendValue`.
- Rejects direct ETH transfers and unknown function calls.

The original HW1Q4 escrow design issues have been replaced by this improved
version. No critical vulnerabilities were found; remaining points are design
and UX–related.

### Findings

| ID  | Contract        | Component                     | Description                                                                                                                         | Severity      | Fix Summary                                                                                                                             | Status   |
|-----|-----------------|-------------------------------|-------------------------------------------------------------------------------------------------------------------------------------|---------------|-----------------------------------------------------------------------------------------------------------------------------------------|----------|
| M1  | MultiSigEscrow  | Single-use escrow lifecycle   | The escrow is intentionally single-use: `deposit()` can only be called once (`depositAmount == 0`), and once funds are released or refunded, `fundsReleased` is set to true, preventing reuse. | Informational | Clearly document that each `MultiSigEscrow` instance is for a single trade; deploy a new contract per transaction if multiple trades are needed. | Accepted |
| M2  | MultiSigEscrow  | Emergency refund model        | `emergencyRefund()` allows refund either when all three parties agree to refund, or after `REFUND_TIMEOUT` with at least one refund approval. This ensures a liveness path for the buyer after timeout but encodes a specific trust model. | Informational | Document the refund rules: (1) pre-timeout requires 3-of-3 consensus; (2) post-timeout requires ≥1 refund approval. Adjust thresholds if needed in non-homework scenarios. | Accepted |
| M3  | MultiSigEscrow  | Approval UX (release vs refund) | Release approvals (`approvals`) and refund approvals (`refundApprovals`) are independent. A party may, in theory, hold both, and the final outcome depends on which condition is met first (release approvals ≥2 vs refund conditions). | Informational | Keep the current explicit separation for clarity, but ensure front-end / docs clearly explain that release and refund approvals are distinct flows. | Accepted |

**Remarks:**  
The contract correctly uses `nonReentrant`, rejects unwanted ETH transfers,
and separates release vs refund approval flows. Compared to the original
homework escrow, the main liveness/griefing issues have been addressed.

---

## 5. Overall Assessment

Across all four contracts:

- No **critical** or **high** severity vulnerabilities (reentrancy, unchecked
  arithmetic in pre-0.8 Solidity, broken access control) were identified.
- Most findings are **Low** or **Informational**, focusing on:
  - Gas and scalability (`getHistory()` returning a large dynamic array).
  - Economic and incentive design (reward farming, credit accounting).
  - Governance and UX (snapshot voting model, admin powers, escrow lifecycle).

After addressing the suggested improvements or clearly documenting the
assumptions behind each design choice, the contracts are considered suitable
for deployment to a public testnet as required by **Assignment 2 – Problem 1**.
