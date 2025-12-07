

# 2 NFT-Based Influencer Reputation Platform

Deployed testnet address links:

InfluencerNFT.sol link:0xC7f8D9BE9ed5FA94e8bF6A4A629e9E7559Ae70c9

ReputationManager.sol link:0x272267C21BeaAb5010d82928aa5B44C7db2A25bB

Sample json:

```json
{
  "name": "Gravity",
  "description": "doujin anime works",
  "image": "ipfs://bafybeiea7yxufhtrb56sbs4b35i6lbf4j4xlobrqwvlwfuds2vcac32aiy",
  "attributes": [
    { "trait_type": "Category", "value": "anime" },
    { "trait_type": "Tier", "value": "Bronze" },
    { "trait_type": "Influence Score", "value": 120 }
  ]
}

```



## Purpose

The platform represents creators with unique ERC‑721 profile NFTs and maintains an auditable on‑chain reputation system. Influence scores increase through verified social interactions or fan activity, and creators progress through gamified tiers (Bronze, Silver, Gold) that signal status and unlock off‑chain benefits.

## Key Actors

- **Creator**: Mints and owns a profile NFT, which serves as their identity.
- **Fan**: Supports creators by spending FanTokens to boost influence scores.
- **Oracle/System**: Trusted role that verifies off‑chain events (likes, shares, donations) and updates scores.
- **Admin**: Configures thresholds, token settings, and manages roles.

# Business Logic and Tier Computation

## Influence Sources

1. **Oracle Updates**
   - Oracles call `updateScore(creator, points)` when verified off‑chain events occur.
   - Each update emits an `InfluenceUpdated` event for analytics.
2. **FanToken Boosts**
   - Fans approve and spend ERC‑20 FanTokens via `boostWithToken`.
   - Tokens are transferred to a treasury, and the creator’s score increases by `pointsPerToken × tokenAmount`.

## Tier Computation

- **Thresholds (default values in contract):**
  - None: 0 – 999 points
  - Bronze: 1,000 – 9,999 points
  - Silver: 10,000 – 99,999 points
  - Gold: 100,000+ points
- **Logic:**
  - After each score update, the contract computes the tier using `_tierEnum(score)` and `_computeTierString(score)`.
  - Tiers are cached in `cachedTier` for quick reads.
  - Admins can adjust thresholds via `setTierThresholds`, ensuring Bronze < Silver < Gold.
- **Events:**
  - Every influence change emits `InfluenceUpdated(address creator, address triggeredBy, uint256 newScore, string tier, uint256 delta)`.
  - These immutable logs allow off‑chain dashboards to track growth and tier progression.