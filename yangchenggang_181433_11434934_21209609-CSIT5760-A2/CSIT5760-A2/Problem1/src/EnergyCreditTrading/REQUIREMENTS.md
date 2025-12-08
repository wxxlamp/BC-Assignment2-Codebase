# Decentralized Energy Credit Trading Platform

## Problem Statement:

As global energy systems shift toward renewables, transparent markets for renewable-energy
credits (RECs) help incentivize carbon-neutral production. You are to create a decentralized
marketplace that allows approved producers to issue energy credits and consumers to buy,
transfer, or redeem them. One credit represents 1 kWh of green energy, and credits can be
retired (burned) when used to offset carbon impact.

## System Features:

- Producer Registration: Only the contract admin can register verified energy producers.
- Minting Mechanism: Registered producers can mint (issue) new energy credits, increasing supply.
- Purchasing and Payments: Consumers may buy credits by sending Ether equal to the per-credit price.
- Transfer and Redemption: Credit holders can transfer to other users or redeem credits for carbon offsets (credits are burned).
- Market Metrics: The contract tracks total credits issued, sold, and redeemed for transparency.
- Dynamic Pricing (Optional Extension): The admin could later adjust the unit price to reflect demand; this feature is optional for bonus credit.

## Detailed Interface:

- `constructor(uint256 initialPrice)` Sets the per-credit price in Wei and designates the deployer as admin.
- `registerProducer(address producer)` Allows the admin to whitelist new producers eligible to mint credits.
- `mintCredits(uint256 amount)` Enables a registered producer to create new credits added to their balance and the overall supply.
- `buyCredits(uint256 amount)` payable Allows users to buy credits by sending Ether (must cover amount × price);
  purchased credits are added to the buyer’s balance.
- `transferCredits(address to, uint256 amount)` Lets holders transfer credits to another account if they have enough balance.
- `redeemCredits(uint256 amount)` Burns credits from the caller’s balance and increases the total redeemed counter.
- `getMarketSummary() view returns (uint256 price, uint256 totalSupply, uint256 totalRedeemed)`
  Provides a summarized snapshot of the market’s state for dashboard queries.
