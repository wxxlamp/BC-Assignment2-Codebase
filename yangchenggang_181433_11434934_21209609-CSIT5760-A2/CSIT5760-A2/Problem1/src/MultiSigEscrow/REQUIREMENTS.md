# Multi-Signature Escrow System

## Problem Statement:

When two unfamiliar parties engage in commerce online, holding funds securely until delivery is critical. Design a three-party escrow smart contract in which a buyer deposits funds, a seller receives funds after delivery, and a mediator resolves disputes. Funds are released only when any two parties (out of three) approve the release, ensuring balanced trust and fairness.

## System Features:

- Secure Deposit: Buyer sends Ether to the contract to lock funds on-chain.
- Approval Logic: Buyer, seller, or mediator may call approveRelease; each only
  once.
- Consensus Release: If ≥ 2 approvals are detected, Ether releases to the seller.
- Event Tracking: Contract emits approval and release events for external auditing.
- Fail-Safe Design: Prevents double-payouts or re-approvals by the same party.

## Interface and Explanation:

- `constructor(address buyer, address seller, address mediator)` Initializes participant roles.
- `deposit() payable` Buyer sends Ether to the contract; value stored as escrow deposit.
- `approveRelease()` Logs approval from one of the three permitted parties and increments total approvals.
- `finalizeRelease()` Transfers locked funds to seller once at least two unique approvals exist.
- `getEscrowStatus() view returns (string memory)` Returns current escrow state: "Pending", "Approved", or "Funds Released".
