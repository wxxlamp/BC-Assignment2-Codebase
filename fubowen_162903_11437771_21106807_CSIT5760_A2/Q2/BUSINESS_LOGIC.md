# NFT Influencer Reputation Platform - Business Logic Documentation

## 🎯 System Overview
This platform is designed for the creator economy, quantifying and managing digital influence through NFT and blockchain technology, implementing a decentralized creator reputation system.

## 🏗️ System Architecture

### Core Contracts
1. **InfluencerNFT** (ERC-721)
   - Creator identity NFT minting and management
   - Metadata storage and querying
   - Creator information mapping

2. **ReputationManager**
   - Influence score management and updates
   - Automatic tier system calculation
   - Event logging

3. **FanToken** (ERC-20) - Optional Bonus Feature
   - Fan economy token system
   - Token burning for influence boosting
   - Incentive mechanisms

## 📊 Influence Tier System

### Score Thresholds
| Tier | Score Range | Description |
|------|-------------|-------------|
| 🆕 Newcomer | 0-99 points | New creators |
| 🥉 Bronze | 100-499 points | Bronze level creators |
| 🥈 Silver | 500-999 points | Silver level creators |
| 🥇 Gold | 1000+ points | Gold level creators |

### Score Acquisition Methods
1. **Social Interactions**: Simulated through function calls (likes, shares, etc.)
2. **Fan Support**: Fans using FAN tokens to boost influence
3. **Content Creation**: System reward mechanisms

## 🔄 Workflow

### Creator Registration Process
1. Call `registerCreator()` to register creator identity
2. System mints unique NFT representing the creator
3. Store creator metadata and category information
4. Initialize influence score to 0

### Influence Update Process
1. Social interactions or fan support occur
2. Call `updateScore()` to update the score
3. Automatically calculate and update tier
4. Trigger `InfluenceUpdated` event

### Fan Token Economy
1. Fans acquire FAN tokens
2. Call `boostInfluence()` to support creators
3. Tokens are burned and converted to influence points
4. Creator tier may be promoted

## 💡 Technical Features

### On-Chain Storage
- Creator scores and tiers
- NFT ownership information
- Transaction history records

### Off-Chain Storage
- NFT metadata (IPFS)
- Creator detailed profiles
- Media content

### Event System
- `InfluenceUpdated`: Score and tier changes
- `CreatorRegistered`: New creator registration
- `TokensUsedForBoost`: Token usage records

## 🎮 User Scenarios

### Scenario 1: New Creator Joins
1. Creator registers and receives identity NFT
2. Starts publishing content and gains initial scores
3. Upgrades from Newcomer to Bronze tier

### Scenario 2: Fan Supports Creator
1. Fan uses FAN tokens to support favorite creator
2. Creator's influence score increases
3. May trigger tier promotion
4. Fan gains sense of participation and privileges

### Scenario 3: Tier Benefits
1. Different tiers enjoy different platform benefits
2. Higher-tier creators get more exposure
3. Increased brand collaboration opportunities

## 🔧 Implementation Details

### Smart Contract Interactions
- InfluencerNFT calls ReputationManager for score queries
- FanToken calls ReputationManager for score updates
- All contracts maintain proper access control

### Gas Optimization
- Minimal on-chain state storage
- Efficient event logging
- Batch operations where possible

### Security Considerations
- Input validation on all functions
- Access control mechanisms
- Overflow protection
- Reentrancy protection