# Problem 2: NFT-Based Influencer Reputation Platform

## 📋 Overview

A decentralized platform where creators mint unique NFTs representing their brand identity, with dynamically changing "influence scores" based on social interactions.

## 🎯 Requirements

### System Features

1. **Creator Registration and NFT Minting (ERC-721)**
   - Profile NFT with metadata (name, category, avatar URI)
   - Unique token per creator

2. **Influence Metrics Tracking**
   - Numeric scores increase through verified interactions
   - Fan donations boost influence

3. **Tier System / Badges**
   - Automatic tier changes: Bronze → Silver → Gold
   - Based on score thresholds

4. **Reputation Immutable Log**
   - Event emissions for analytics
   - On-chain reputation history

5. **Reward Token (Optional +5 pts)**
   - ERC-20 "Fan Token"
   - Used to boost influence or claim airdrops


## 🔧 Technical Guidelines

- ✅ Use OpenZeppelin contracts for ERC-721 and ERC-20
- ✅ Maintain `mapping(address => uint)` for creator scores
- ✅ Define events: `InfluenceUpdated(address creator, uint newScore, string tier)`
- ✅ Implement `updateScore(address creator, uint points)` with access control
- ✅ Store large data off-chain via IPFS URIs
- ✅ Minimize gas costs

## 📋 Deliverables

- ✅ 2a) Solidity contracts with clear comments and events
- ✅ 2b) Deployed testnet address links + metadata JSON samples
- ✅ 2c) Document outlining business logic and tier computation ⭐ **BUSINESS_LOGIC.md (NEW)**
- ✅ 2d) (Bonus) Matplotlib plot showing influence growth per creator

### Key Documents:

1. **BUSINESS_LOGIC.md** ⭐ NEW
   - Complete business logic explanation
   - Detailed tier computation algorithm
   - Influence scoring system
   - Interaction types and point values
   - Tier progression examples
   - Token economy mechanics

## 📊 Status

**Problem 2**: ✅ **COMPLETE** (with Bonus)

### Achievements:
- ✅ 3 Smart contracts implemented (770+ lines)
- ✅ Deployed to Sepolia testnet
- ✅ 3 metadata JSON samples created
- ✅ **BUSINESS_LOGIC.md** - Complete business logic & tier computation documentation ⭐ NEW
- ✅ Bonus: FanToken (ERC-20) fully implemented (+5 pts)
- ✅ Bonus: Matplotlib visualization (4 charts generated)

### Deployed Contracts (Sepolia):
- **InfluencerNFT**: `0x459251Ec012e49DD917Cefd445337EB748266356`
- **ReputationManager**: `0x87BE5CDbb6a990E12B2B7Ec8Fd655b9F0b59aad3`
- **FanToken**: `0x9bE792AE1f2FAD36737D437AB53c7F4fC7d3bf04`

