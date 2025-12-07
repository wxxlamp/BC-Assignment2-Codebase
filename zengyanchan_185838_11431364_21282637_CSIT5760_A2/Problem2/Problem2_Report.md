## Problem 2 – Report

### 1. Overview

This project implements a **Web3 reputation and engagement ecosystem** composed of three smart contracts:
- **InfluencerNFT.sol** – ERC-721 NFTs representing verified creators with tiered influence levels.
- **FanToken.sol** – ERC-20 utility token for fan interactions and reward distribution.
- **ReputationManager.sol** – Manages the dynamic reputation scores of creators and updates their NFT metadata tiers.

The system models a **gamified creator economy** where fans can support creators, and creators gain higher influence levels
based on verified reputation growth. All metadata is decentralized and hosted on **IPFS** to ensure transparency.

---

### 2. Contract Interactions

#### (a) InfluencerNFT

- Each creator calls `registerCreator(name, category, avatarURI)` to mint a personal NFT.
- Stores creator information in `CreatorProfile` including `name`, `category`, and `avatarURI`.
- Maintains `influenceScores` and `tiers` mappings.
- The contract emits events:
  - `CreatorRegistered(address creator, uint256 tokenId)`
  - `InfluenceUpdated(address creator, uint256 newScore, string newTier)`

#### (b) ReputationManager

- Deployed by the system owner and linked to the InfluencerNFT contract.
- The owner (platform admin) can call `updateScore(address creator, uint256 points)` to adjust influence scores.
- Each update triggers the NFT’s internal `_updateTier()` logic to recompute the tier and emit the `InfluenceUpdated` event.

#### (c) FanToken

- Implements ERC-20 standard as a reward currency.
- Fans receive tokens via airdrops from the owner using `airdrop(address to, uint256 amount)`.
- Future versions can integrate token burning or staking for engagement-based reputation boosts.

#### (d) Interaction Summary

| Action | Trigger Contract | Effect |
|--------|------------------|--------|
| Creator registration | `InfluencerNFT` | Mints new NFT with Bronze tier |
| Reputation update | `ReputationManager` | Updates score and re-computes tier |
| Reward airdrop | `FanToken` | Sends FAN tokens to active fans |
| Metadata retrieval | IPFS | Returns JSON metadata reflecting tier |

---

### 3. Influence Tier Logic

The influence tier is dynamically computed based on the creator’s cumulative reputation score.
The thresholds are defined within `InfluencerNFT._updateTier()`:

| Tier | Score Range | Description |
|------|--------------|-------------|
| **Bronze** | 0 – 499 | New creator, initial on-chain activity |
| **Silver** | 500 – 999 | Consistent engagement and verified participation |
| **Gold** | ≥ 1000 | Top creators with high fan engagement |

- Every social or campaign interaction triggers `ReputationManager.updateScore()`.
- Once thresholds are crossed, the NFT metadata is updated dynamically on IPFS.
- `FanToken` rewards are also distributed proportional to score growth.

---

#### 4. Metadata Integration on IPFS

Each creator’s profile metadata is stored as a JSON file following the ERC-721 metadata standard.
An example metadata entry is hosted on IPFS and linked below:

**CID:** `bafkreieemr4t4pn3mac6h6bcdu3ueaxeqvsmn6lreplbhefckxvbnmvklq`

**View JSON:** 
👉 [https://ipfs.io/ipfs/bafkreieemr4t4pn3mac6h6bcdu3ueaxeqvsmn6lreplbhefckxvbnmvklq](https://ipfs.io/ipfs/bafkreieemr4t4pn3mac6h6bcdu3ueaxeqvsmn6lreplbhefckxvbnmvklq)

**Sample metadata:**
```json
{
  "name": "Influencer Alice",
  "description": "Verified Web3 creator with growing reputation and fan engagement.",
  "influence_tier": "Gold",
  "reputation_score": 1250,
  "image": "ipfs://Qm123abc456def789ghi",
  "attributes": [
    { "trait_type": "Category", "value": "Tech & Innovation" },
    { "trait_type": "Followers", "value": 5000 },
    { "trait_type": "EngagementRate", "value": "12.5%" }
  ]
}
```

This metadata is automatically retrievable by marketplaces such as OpenSea or any ERC-721 compatible viewer.
