# Purpose

Minimal on-chain marketplace for energy credits (1 credit = 1 kWh). Whitelisted producers can mint credits; users can buy with ETH, transfer credits, and redeem (burn) them.

# Assumptions

- Off-chain proof-of-generation: producers are vetted and energy generation is verified off-chain before they mint. The contract does not verify physical energy production.
- Small whitelist: the implementation uses an `address[]` and linear search for producers — this assumes the producer list is small and rarely changed. For larger lists, use `mapping(address => bool)`.
- Funds handling: ETH paid via `buyCredits` stays in the contract; there is no withdraw/treasury function in the current contract.
- Integer credits: credits are whole units (no fractional credits); pricing and accounting use integer arithmetic.
- Minimal on-chain controls: no events, no detailed RBAC, and no explicit reentrancy guard in the current implementation — the contract assumes simple usage patterns and low-risk flows.
