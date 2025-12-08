# Influencer NFT Platform

## Overview

The Influencer NFT platform is a blockchain-based system that tracks creator influence through a reputation scoring mechanism. It combines NFT representation for creators with a comprehensive reputation system that calculates influence scores based on multiple factors including donations, social engagement, and fan token support.

## Deployment Address

- InfluencerNFT Contract: [`0x9496722F71b7e37c53224921C600c7F07610DD17`](https://sepolia.etherscan.io/address/0x9496722F71b7e37c53224921C600c7F07610DD17)
- ReputationManager Contract: [`0xd00eDCbFe702b2cdFb846552118251F2E524cb47`](https://sepolia.etherscan.io/address/0xd00eDCbFe702b2cdFb846552118251F2E524cb47)
- FanToken Contract: [`0x690D8af9FBe775a0CC74127468F042B08d826BFc`](https://sepolia.etherscan.io/address/0x690D8af9FBe775a0CC74127468F042B08d826BFc)

## Metadata JSON Samples

```json
{
  "name": "CryptoInfluencer",
  "description": "NFT representing creator profile for @cryptoking",
  "image": "ipfs://exampleCID/cryptoking-avatar.png",
  "attributes": [
    {
      "trait_type": "Category",
      "value": "Cryptocurrency"
    },
    {
      "trait_type": "Tier",
      "value": "SILVER"
    },
    {
      "trait_type": "Total Score",
      "value": 750
    },
    {
      "trait_type": "Registered Date",
      "value": "2024-01-15"
    }
  ]
}
```

## Core Components

### 1. InfluencerNFT Contract

- **Purpose**: ERC721-based NFT contract representing creator profiles
- **Functionality**:
  - Mints unique NFTs for each registered creator
  - Stores creator metadata (name, category, avatar URI)
  - Maps creator addresses to their NFT token IDs

### 2. FanToken Contract

- **Purpose**: ERC20 utility token used for fan support and engagement
- **Functionality**:
  - Mintable by authorized accounts
  - Can be burned when fans support creators
  - Acts as a measurement of fan contribution to creator reputation

### 3. ReputationManager Contract

- **Purpose**: Core business logic for influence calculation and tier determination
- **Functionality**:
  - Tracks and updates creator reputation scores
  - Calculates influence tiers based on accumulated scores
  - Manages different types of influence contributions

## Influence Scoring System

### Score Categories

#### 1. Donation Score

- **Source**: Direct monetary donations to creators
- **Formula**: `donationAmount × donationWeight`
- **Default Weight**: 10 points per 1 token unit
- **Example**: 100 token donation = 1,000 influence points

#### 2. Engagement Score

Derived from social media interactions:

- **Shares**: `shareCount × shareWeight` (default: 5 points per share)
- **Likes**: `likeCount × likeWeight` (default: 1 point per like)
- **Comments**: `commentCount × commentWeight` (default: 3 points per comment)

#### 3. Token Support Score

- **Source**: Fans spending FanTokens to support creators
- **Formula**: `tokenAmount × tokenWeight`
- **Default Weight**: 5 points per 1 FanToken
- **Mechanism**: Tokens are transferred from fans and burned to prevent inflation

### Total Score Calculation

```
Total Score = (Donation Score) + (Engagement Score) + (Token Support Score)
```

## Influence Tier System

### Tier Structure

The platform uses a 4-tier system based on accumulated total scores:

| Tier       | Threshold | Description                                    |
| ---------- | --------- | ---------------------------------------------- |
| **NONE**   | 0-99      | New creator, no significant influence          |
| **BRONZE** | 100-499   | Emerging influencer with basic engagement      |
| **SILVER** | 500-999   | Established creator with consistent engagement |
| **GOLD**   | 1000+     | Top-tier influencer with significant reach     |

### Tier Progression

- **Automatic**: Tiers are calculated in real-time based on total score
- **Dynamic**: Creators can move up or down tiers as their scores change
- **Event-driven**: Tier changes emit events for transparency

## Business Logic Flow

### 1. Creator Registration

```
Creator registers → NFT minted → Auto-tracking enabled in ReputationManager
```

- Each creator gets a unique NFT token
- Creator automatically enters the reputation system
- Initial score: 0, Tier: NONE

### 2. Influence Accumulation Pathways

#### Donation Pathway

1. Fan donates tokens to creator
2. ReputationManager records donation
3. Score increases: `donationAmount × donationWeight`
4. Tier may upgrade based on new total

#### Engagement Pathway

1. Creator's content receives social engagement
2. External system calls `updateInfluenceFromEngagement()`
3. Score increases based on action type and weights
4. Tier recalculated

#### Token Support Pathway

1. Fan approves FanToken spending to ReputationManager
2. Fan calls `supportCreatorWithTokens()`
3. Tokens transferred from fan and burned
4. Creator receives: `tokenAmount × tokenWeight` influence points

### 3. Score Management

#### Weight Configuration

Platform owner can adjust score weights:

- `donationWeight`: Default 10
- `shareWeight`: Default 5
- `likeWeight`: Default 1
- `commentWeight`: Default 3
- `tokenWeight`: Default 5

#### Threshold Configuration

Owner can adjust tier thresholds:

- `bronzeThreshold`: Default 100
- `silverThreshold`: Default 500
- `goldThreshold`: Default 1000

## Key Features

### 1. Comprehensive Tracking

- Separates donation vs engagement contributions
- Timestamps for all updates
- Detailed reputation history available

### 2. Token Economics

- Deflationary mechanism through token burning
- Direct correlation between fan support and creator reputation
- Prevents token inflation while measuring engagement

### 3. Permission Structure

- **Minter Role**: Can mint NFTs for new creators
- **Burner Role**: Can burn FanTokens during support transactions
- **Owner Role**: Can configure weights and thresholds
- **Auto-tracking**: ReputationManager automatically tracks registered creators

### 4. Event System

- `CreatorRegistered`: New creator joins platform
- `InfluenceScoreUpdated`: Score changes occur
- `TierChanged`: Creator tier advancement
- `TokensSupported`: Fans use tokens to support creators

## Use Cases

### For Creators

- Establish verifiable influence metrics on-chain
- Unlock opportunities based on tier achievements
- Track growth across multiple engagement channels

### For Fans

- Directly support favorite creators
- Contribute to creator's measurable influence
- Participate in creator economy

### For Platforms/Brands

- Verify creator influence through on-chain data
- Make data-driven partnership decisions
- Access transparent reputation metrics
