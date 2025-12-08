# TreasuryManagement

## Purpose

This contract implements a minimal decentralized treasury: contributors gain voting power by sending ETH to the contract, members can create transfer proposals, vote with token-weighted votes, and execute transfers once a simple majority (>50% of total voting power) approves.

## Assumptions

- Voting power is strictly 1:1 with ETH contributed (wei == voting weight). No delegation or token transfer of voting power is supported.
- Only addresses that have previously funded the treasury may propose or vote (non-contributor addresses have zero voting power).
- Proposal lifecycle is simple: create → vote (one vote per address per proposal) → execute. There are no timelocks, quorums beyond the simple majority rule, nor proposal expiry.
- Funds are stored in the contract balance; execute transfers use a single external call and will revert on failure. The contract assumes honest off-chain coordination and is intentionally minimal for teaching/demo use (not production hardened).
- The implementation omits advanced safety measures (e.g., reentrancy guards, duplicate-proposal prevention, governance upgrade paths). Use accordingly.
