# Business Logic Documentation - NFT-Based Influencer Reputation Platform

## 📋 Overview

This document outlines the business logic and technical implementation of the NFT-Based Influencer Reputation Platform, including the influence scoring system and tier computation mechanics.

---

## System Architecture

```
┌─────────────────────────────────────────┐
│         InfluencerNFT (ERC-721)         │
│  - Creator Profile NFTs (Soulbound)     │
│  - Influence Score Storage              │
│  - Automatic Tier Calculation           │
└─────────────────┬───────────────────────┘
                  │
        ┌─────────┴─────────┐
        │                   │
┌───────▼──────────┐  ┌────▼──────────────┐
│ ReputationManager│  │   FanToken        │
│ - Interactions   │  │   (ERC-20)        │
│ - Donations      │  │ - Influence Boost │
│ - History Log    │  │ - Creator Airdrop │
└──────────────────┘  └───────────────────┘
```

---

## Core Concepts

### 1. Creator Profile NFT

Each creator receives a unique ERC-721 NFT:
- **Soulbound**: Non-transferable (locked to creator)
- **Dynamic**: Influence score updates in real-time
- **Metadata**: Stored on IPFS

**Metadata Structure**:
```json
{
  "name": "Creator Name",
  "category": "Gaming/Art/Music/Tech",
  "specialization": "Specific niche",
  "image": "ipfs://QmHash/avatar.png"
}
```

### 2. Influence Score

**Definition**: Cumulative numeric value representing creator engagement

**Properties**:
- Starts at 0
- Increases through interactions
- Never decreases
- Stored on-chain
- Triggers tier recalculation

---

## Influence Scoring System

### Interaction Types & Points

| Interaction Type | Points | Cost | Frequency |
|------------------|--------|------|-----------|
| **Like** | 1 | Free | Unlimited |
| **Comment** | 3 | Free | Unlimited |
| **Share** | 5 | Free | Unlimited |
| **Donation** | 10 per 0.001 ETH | Min 0.001 ETH | Unlimited |
| **Token Boost** | 50 | 100 FAN tokens | Unlimited |

### Donation Point Calculation

**Formula**:
```
points = (donation_amount_wei / MIN_DONATION_wei) × 10
```

**Examples**:
- 0.001 ETH = 10 points
- 0.01 ETH = 100 points
- 0.1 ETH = 1,000 points
- 1.0 ETH = 10,000 points

### Scoring Process

```
1. Fan initiates interaction
   ↓
2. ReputationManager validates
   ↓
3. Points calculated
   ↓
4. InfluencerNFT.updateInfluence() called
   ↓
5. Score updated, tier recalculated
   ↓
6. Events emitted
```

---

## Tier System & Computation

### Three-Tier Structure

| Tier | Badge | Score Range | Description |
|------|-------|-------------|-------------|
| **Bronze** 🥉 | Entry | 0 - 999 | New creators |
| **Silver** 🥈 | Growing | 1,000 - 4,999 | Established |
| **Gold** 🥇 | Elite | 5,000+ | Top influencers |

### Tier Computation Algorithm

**Automatic Calculation**:
```solidity
function calculateTier(uint256 score) public pure returns (Tier) {
    if (score >= 5000) {
        return Tier.Gold;      // 5,000+
    } else if (score >= 1000) {
        return Tier.Silver;    // 1,000 - 4,999
    } else {
        return Tier.Bronze;    // 0 - 999
    }
}
```

**Thresholds**:
- `SILVER_THRESHOLD = 1000`
- `GOLD_THRESHOLD = 5000`

### Tier Upgrade Process

**Trigger**: Every influence score update

**Flow**:
```
1. Score updated
   ↓
2. New tier calculated
   ↓
3. Compare with current tier
   ↓
4. If changed:
   - Update tier
   - Emit TierUpgraded event
```

**Implementation**:
```solidity
function updateInfluence(address creator, uint256 points) external {
    CreatorProfile storage profile = creators[creator];
    uint256 oldScore = profile.influenceScore;
    uint256 newScore = oldScore + points;
    
    profile.influenceScore = newScore;
    
    Tier oldTier = profile.currentTier;
    Tier newTier = calculateTier(newScore);
    
    if (newTier != oldTier) {
        profile.currentTier = newTier;
        emit TierUpgraded(creator, oldTier, newTier, newScore, block.timestamp);
    }
    
    emit InfluenceUpdated(creator, oldScore, newScore, block.timestamp);
}
```

### Tier Progression Examples

#### Example 1: Organic Growth

| Day | Actions | Points | Total | Tier |
|-----|---------|--------|-------|------|
| 1 | Registration | 0 | 0 | 🥉 Bronze |
| 30 | 500 likes | 500 | 500 | 🥉 Bronze |
| 90 | 50 shares | 250 | 1,050 | 🥈 **Silver** ⬆️ |
| 365 | Continued | 4,000 | 5,050 | 🥇 **Gold** ⬆️ |

#### Example 2: Donation-Driven

| Day | Actions | Points | Total | Tier |
|-----|---------|--------|-------|------|
| 1 | Registration | 0 | 0 | 🥉 Bronze |
| 7 | 1 ETH donation | 10,000 | 10,000 | 🥇 **Gold** ⬆️ |

#### Example 3: Hybrid Strategy

| Week | Actions | Points | Total | Tier |
|------|---------|--------|-------|------|
| 1 | 100 likes, 20 comments | 160 | 160 | 🥉 Bronze |
| 2 | 0.5 ETH donation | 5,000 | 5,160 | 🥇 **Gold** ⬆️ |

---

## Fan Token Economy

### Token Overview

- **Name**: Fan Token
- **Symbol**: FAN
- **Type**: ERC-20
- **Supply**: 1,000,000 FAN

### Use Cases

#### 1. Influence Boosting

**Cost**: 100 FAN tokens  
**Reward**: 50 influence points

**Process**:
```
Fan → Burn 100 FAN → Creator gains 50 points
```

#### 2. Creator Airdrops

**Amount**: 1,000 FAN per creator  
**Eligibility**: Registered creators  
**Frequency**: Once

#### 3. Fan Rewards

**Method**: Owner distributes rewards  
**Use**: Contest prizes, engagement rewards

---

## Business Flows

### Flow 1: Creator Registration

```
1. Creator calls registerCreator()
   ↓
2. Validate input (name, category, URI)
   ↓
3. Create profile & mint NFT
   - influenceScore = 0
   - currentTier = Bronze
   ↓
4. Emit CreatorRegistered event
```

### Flow 2: Donation Process

```
1. Fan calls donate(creator) with ETH
   ↓
2. Validate amount >= 0.001 ETH
   ↓
3. Calculate points & transfer ETH
   - Points = (amount / 0.001) × 10
   - ETH sent directly to creator
   ↓
4. Update influence score
   ↓
5. Recalculate tier
   ↓
6. Emit events
```

### Flow 3: Influence Update

```
1. Interaction occurs
   ↓
2. ReputationManager validates
   ↓
3. Calculate points
   ↓
4. Call updateInfluence()
   ↓
5. Update score & tier
   ↓
6. Emit events
```

---

## Security & Access Control

### Authorization Levels

1. **Owner**: Deploy, authorize managers, reward tokens
2. **Authorized Managers**: Update scores, batch operations
3. **Creators**: Register, claim airdrop, receive donations
4. **Fans**: Interact, donate, boost

### Security Features

- ✅ Soulbound NFTs (non-transferable)
- ✅ Input validation
- ✅ Role-based access control
- ✅ Direct ETH transfers (no contract balance)
- ✅ Event logging for audit trail

---

## Analytics & Tracking

### On-Chain Events

**InfluencerNFT**:
- `CreatorRegistered`
- `InfluenceUpdated`
- `TierUpgraded`

**ReputationManager**:
- `InteractionRecorded`
- `DonationReceived`

**FanToken**:
- `InfluenceBoosted`
- `CreatorAirdropClaimed`

### Queryable Data

```solidity
// Creator profile
getCreatorProfile(address) → (name, category, score, tier, ...)

// Interaction stats
getCreatorInteractions(address) → uint256
getRecentInteractions(address, count) → Interaction[]

// Token stats
getBoostCount(address) → uint256
hasClaimedAirdrop(address) → bool
```

---

## Technical Specifications

**Solidity Version**: 0.8.20  
**Standards**: ERC-721, ERC-20  
**Framework**: Hardhat  
**Testing**: 96 passing tests  
**Coverage**: 98.13%  
**Network**: Sepolia Testnet

---

## Summary

### Key Features

1. ✅ Soulbound creator NFTs
2. ✅ Dynamic influence scoring
3. ✅ Automatic tier system
4. ✅ Multiple interaction types
5. ✅ Direct creator monetization
6. ✅ Token-based boosting
7. ✅ Comprehensive event logging
8. ✅ Role-based access control

### Benefits

**For Creators**:
- Transparent reputation
- Direct monetization
- Gamified progression
- Immutable proof of influence

**For Fans**:
- Multiple engagement options
- Direct creator support
- Token rewards
- Transparent impact

**For Platform**:
- Decentralized reputation
- Automated management
- Scalable architecture
- Security-first design

---

**Document Version**: 1.0  
**Last Updated**: November 2025  
**Status**: Production Ready
