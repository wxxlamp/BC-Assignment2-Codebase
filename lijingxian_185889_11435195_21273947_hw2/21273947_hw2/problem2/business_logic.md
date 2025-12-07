
# NFT-Based Influencer Reputation Platform - Business Logic & Tier System

## Overview
This decentralized platform enables creators to establish verifiable digital influence through NFT-based reputation tracking. The system gamifies social engagement by dynamically calculating influence scores and awarding tier-based badges.

## Core Business Logic

### 1. Creator Registration & NFT Minting
- **Process**: Creators register by minting a unique ERC-721 NFT representing their brand identity
- **Metadata Storage**: Each NFT stores creator name, category, avatar URI, and reputation data
- **One-time Registration**: Each address can only register once to prevent Sybil attacks

### 2. Influence Score Calculation
The influence score increases through verified social interactions:

| Action Type | Points Awarded | Description |
|-------------|----------------|-------------|
| **Like** | 1 point | Basic engagement metric |
| **Share** | 5 points | Content amplification |
| **Donation** | 10 points | Financial support from fans |
| **Purchase** | 20 points | NFT or merchandise sales |
| **Token Boost** | 1 point per token | Direct influence boosting |

### 3. Tier System Computation

#### Tier Thresholds:
- **None**: 0-99 points (New creators)
- **Bronze**: 100-499 points (Emerging influence)
- **Silver**: 500-1,999 points (Growing audience)
- **Gold**: 2,000+ points (Established influencer)

#### Tier Promotion Logic:
```solidity
function _calculateTier(uint256 _score) internal pure returns (string memory) {
    if (_score >= GOLD_THRESHOLD) return "Gold";
    else if (_score >= SILVER_THRESHOLD) return "Silver";
    else if (_score >= BRONZE_THRESHOLD) return "Bronze";
    else return "None";
}
```

### 4. Reputation Update Flow

1. **Action Verification**: Authorized oracles verify real-world social interactions
2. **Score Update**: ReputationManager calculates and applies points
3. **Tier Check**: System automatically checks if tier promotion is warranted
4. **Event Emission**: All changes logged as immutable on-chain events
5. **NFT Metadata Update**: Token URI dynamically reflects new score and tier

### 5. Fan Token Integration

**Token Economics:**
- **Initial Supply**: 1,000,000 FAN tokens
- **Airdrop**: 100 tokens per fan (one-time claim)
- **Utility**: 1 token = 1 influence point when burned
- **Engagement Rewards**: Additional token minting for active participation

**Use Cases:**
- Fans can directly boost creator influence by spending tokens
- Creators can reward engaged fans with token airdrops
- Gamified ecosystem where engagement translates to measurable value
