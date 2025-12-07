# System Design Document

# NFT-Based Influencer Reputation Platform — System Design Document

**Author:** Zhuang Yuting
**Student ID:** 21189926

------

## 1. Introduction

This document describes the architecture, business logic, smart contract interactions, tier computation rules, token utility, and deployment considerations for the **NFT-Based Influencer Reputation Platform** developed for **CSIT5760 Assignment 2 (Problem 2)**.

The platform enables creators to register and mint identity NFTs that represent their profile on-chain. Their influence score increases dynamically through interactions such as likes, shares, donations, or fan token boosts. A tier system classifies creators into Bronze, Silver, or Gold groups and updates in real-time, creating a gamified reputation environment.

------

## 2. System Objectives

- Provide a decentralized identity layer for creators using ERC-721 NFT profiles.
- Track and quantify creator reputation with an on-chain score.
- Implement tier design to reflect influence growth.
- Emit immutable event logs to support analytics, dashboards, and transparency.
- Integrate optional ERC-20 FanToken to incentivize audience engagement.

------

## 3. System Architecture Overview

```
Users / Fans
    │
    │ mintProfileNFT() / boostInfluence()
    ▼
InfluencerNFT (ERC721) — stores creator identity, metadata, dynamic tier
    ▲
    │ updateTier()
    │
ReputationManager — influence score, tier computation, score update events
    ▲
    │ updateScore()
    │
FanToken (ERC20) — reward token used by fans to increase creator influence
```

------

## 4. Smart Contract Components

### 4.1 InfluencerNFT.sol

Responsible for:

- Minting identity NFT per creator (one per address)
- Storing base metadata (via URI)
- Maintaining dynamic tier per token
- Emitting `TierUpdated` events

Key storage:

```
mapping(address => uint256) creatorToTokenId;
mapping(uint256 => string) tokenTier;
```

### 4.2 ReputationManager.sol

Responsible for:

- Tracking influence score via mapping
- Tier computation logic
- Updating NFT tier through InfluencerNFT contract
- Emitting `InfluenceUpdated` events

```
mapping(address => uint256) public influenceScore;
```

Score update call chain:

```
updateScore() → compute tier → InfluencerNFT.updateTier → log events
```

### 4.3 FanToken.sol (Bonus +5pts)

Provides:

- ERC20 fungible token (FAN)
- Fans can boost creators using token spending
- Calls ReputationManager.updateScore() directly

------

## 5. Data Model & Storage

| Component         | Location        | Description                        |
| ----------------- | --------------- | ---------------------------------- |
| NFT Metadata      | IPFS / URI      | Creator name, category, avatar URI |
| Influence Score   | On-chain (uint) | Numeric measure of reputation      |
| Tier              | On-chain string | Bronze / Silver / Gold             |
| Creator Identity  | NFT mapping     | One token per wallet               |
| FanToken Balances | ERC20 mapping   | Tracks fan token ownership         |

------

## 6. Tier Computation Rules

```
if score ≥ 1000 → Gold
else if score ≥ 500 → Silver
else → Bronze
```

Implemented in ReputationManager.sol:

```
function _computeTier(uint256 score) internal pure returns (string memory)
```

------

## 7. Event-driven Reputation Tracking

### InfluencerNFT

```
event TierUpdated(address indexed creator, uint256 tokenId, string newTier);
```

### ReputationManager

```
event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
```

Events allow:

- Off-chain analytics dashboards
- Graph indexing (TheGraph / Dune)
- Transparent audit of score history

------

## 8. Access Control & Security

| Role                    | Privilege          |
| ----------------------- | ------------------ |
| Contract Owner / Oracle | updateScore()      |
| Creator                 | mintProfileNFT()   |
| Everyone                | view score & tiers |

Deployment security sequence:

```
Deploy InfluencerNFT
Deploy ReputationManager with NFT Address
Transfer InfluencerNFT ownership → ReputationManager
Deploy FanToken
```

Prevents unauthorized tier modification.

------

## 9. System Interaction Flow (Sequence Diagram)

```
Creator → InfluencerNFT: mintProfileNFT(uri)
InfluencerNFT → Creator: tokenId issued (tier=Bronze)
Fan / system → ReputationManager: updateScore(points)
ReputationManager → InfluencerNFT: updateTier(creator,newTier)
InfluencerNFT → Events: TierUpdated
ReputationManager → Events: InfluenceUpdated
```

------

## 10. Gas Efficiency Considerations

- Tier computed dynamically rather than stored repeatedly
- Minimal storage writes
- IPFS storage for metadata reduces on-chain cost
- Avoids string operations except when needed

------

## 11. Deployment Plan & Etherscan Verification

Testnet networks supported:

- Sepolia / Goerli
  Verification deliverables:
- Contract addresses
- Etherscan verify links
- Metadata JSON sample

------

## 12. Bonus Feature Summary (FanToken)

| Feature                     | Result                               |
| --------------------------- | ------------------------------------ |
| Gamified Engagement         | Fans increase influence using tokens |
| Expands Incentive Economy   | Creator monetization mechanics       |
| Direct Contract Interaction | ERC20 → ReputationManager            |

------

## 13. Future Improvements

- Automated governance for decentralizing score control
- Additional tier achievements (Platinum, Diamond)
- NFT dynamic metadata updates and animations
- Cross-chain identity portability

------

## 14. Conclusion

This system implements a decentralized model for creator reputation and fan engagement using NFTs, ERC20 tokens, event-driven logs, and transparent scoring. It demonstrates gamification, decentralized identity, and Web3 incentive design.

------

## Appendix

**Metadata JSON Example:**

```
{
  "name": "Alice Official Profile NFT",
  "description": "Creator profile NFT with dynamic influence tier.",
  "image": "ipfs://QmExampleAvatarCID",
  "attributes": [
    {"trait_type": "Category", "value": "Fashion"},
    {"trait_type": "Influence Score", "value": 1250},
    {"trait_type": "Tier", "value": "Gold"}
  ]
}
```

