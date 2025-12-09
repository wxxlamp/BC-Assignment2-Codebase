## Purpose

The MultiSigEscrow contract holds a buyer's deposit in native ETH and releases it to the seller once a 2-of-3 approval threshold is reached among the buyer, seller, and mediator. The design favors simplicity, auditability (clear state machine + events), and a minimal on-chain approval flow.

## Assumptions

### Parties & roles

- Exactly three unique parties are required at construction: buyer, seller, and mediator. Each is represented by an externally owned address.

### Approval model

- Each party may approve once; approvals are tracked per-address and cannot be revoked.
- Release requires at least 2 approvals (majority of the three parties).

### Deposits & funds

- Only native ETH is supported. The buyer makes a single deposit (the contract stores one `depositAmount`). Multiple or partial deposits are not supported.
- There are no built-in refund/cancellation flows; once approvals reach the threshold funds are released to the seller.

### Security & operational

- The contract updates state to `FundsReleased` before performing the external transfer (checks-effects-interactions) to reduce reentrancy risk. There is no explicit reentrancy guard.
- The mediator is expected to be a neutral trusted third party for dispute resolution; the contract does not provide an on-chain dispute protocol beyond approvals.
