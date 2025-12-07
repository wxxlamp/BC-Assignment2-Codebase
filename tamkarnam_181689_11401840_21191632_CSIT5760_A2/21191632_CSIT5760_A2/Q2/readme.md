# NFT-Based Influencer Reputation Platform

## Overview

This project implements a decentralized platform for measuring and rewarding digital influence using NFTs. The platform allows creators to mint unique NFTs representing their brand identity, dynamically tracks their "influence score," and assigns influence tiers based on predefined thresholds. Fans can interact with creators by boosting their scores using a reward token, creating a gamified and transparent reputation system.

---

## System Features

### 1. **Creator Registration and NFT Minting**
   - Creators can register by minting a profile NFT using the `SimpleNFT` contract.
   - Each NFT stores metadata such as the creator's name, category, and a URI pointing to avatar metadata (e.g., IPFS link).
   - A creator can only mint one profile NFT, ensuring uniqueness.

### 2. **Influence Metrics Tracking**
   - Influence scores are tracked and updated dynamically through the `ReputationManager` contract.
   - Scores increase based on verified social interactions or fan donations (simulated via function calls).
   - The `FanToken` contract allows fans to burn tokens to boost a creator's score.

### 3. **Tier System / Badges**
   - Influence tiers are computed automatically based on the creator's score:
     - **Bronze**: Default tier for new creators.
     - **Silver**: Achieved when the score reaches or exceeds 3.
     - **Gold**: Achieved when the score reaches or exceeds 5.
   - Tiers are updated dynamically whenever a creator's score changes.

### 4. **Reputation Immutable Log**
   - Events are emitted whenever a creator's influence score is updated:
     - `InfluenceUpdated(address creator, uint256 newScore, string tier)`
   - These events enable external analytics or dashboards to track reputation changes over time.

### 5. **Reward Token (FanToken)**
   - The `FanToken` contract implements an ERC-20 token that fans can use to boost a creator's influence score.
   - Fans burn tokens to increase a creator's score, creating a direct interaction between fans and creators.

---

## Business Logic

### 1. **Creator Registration**:
   - A creator calls the `createProfile` function in `SimpleNFT` to mint their profile NFT.
   - The creator is rewarded with 1 influence point upon registration.

### 2. **Influence Score Updates**:
   - Influence scores are updated through the `updateScore` function in `ReputationManager`.
   - Only authorized contracts (e.g., `FanToken`, `SimpleNFT`) can call this function.

### 3. **Tier Computation**:
   - The `ReputationManager` contract dynamically computes a creator's tier based on their score:
     - **Bronze**: Default tier for scores below 3.
     - **Silver**: Score ≥ 3.
     - **Gold**: Score ≥ 5.
   - Tiers are updated automatically whenever a creator's score changes.

### 4. **Fan Interaction**:
   - Fans use the `FanToken` contract to burn tokens and boost a creator's score.
   - The `boostCreator` function burns tokens from the fan's balance and updates the creator's score in `ReputationManager`.

---

## Technical Guidelines

- **Security**: OpenZeppelin contracts are used for ERC-20, ERC-721, and access control to ensure security and standardization.
- **Gas Optimization**: On-chain state is minimized, and large data (e.g., metadata) is stored off-chain via IPFS URIs.
- **Event Logging**: Events like `InfluenceUpdated` and `TokensBurnedForReputation` are emitted to enable external analytics and dashboards.
- **Access Control**: Only authorized contracts can update influence scores, ensuring integrity.

---

## How Influence Tiers Are Computed

1. **Score Thresholds**:
   - **Bronze**: Default tier for new creators or scores below 3.
   - **Silver**: Achieved when the score reaches or exceeds 3.
   - **Gold**: Achieved when the score reaches or exceeds 5.

2. **Dynamic Updates**:
   - The `updateScore` function in `ReputationManager` updates the score and recalculates the tier.
   - The `_updateTier` private function determines the tier based on the creator's current score.

3. **Event Emission**:
   - The `InfluenceUpdated` event is emitted whenever a creator's score or tier changes, providing an immutable log of reputation updates.

---

## Getting Started

### 1. **Deploy Contracts**:
   - Deploy `ReputationManager`, `SimpleNFT`, and `FanToken` contracts.
   - Authorize `SimpleNFT` and `FanToken` to update scores in `ReputationManager`.

### 2. **Mint Profile NFT**:
   - Creators call `createProfile` in `SimpleNFT` to mint their profile NFT and register on the platform.

### 3. **Boost Influence**:
   - Fans use `FanToken` to burn tokens and boost a creator's score.

### 4. **Track Reputation**:
   - Use event logs (e.g., `InfluenceUpdated`) to track reputation changes and visualize data in external dashboards.

---

## Conclusion

This platform gamifies engagement and preserves reputation on-chain, empowering creators to build their brand identity while enabling fans to interact meaningfully. By leveraging NFTs and ERC-20 tokens, the system ensures transparency, security, and scalability in the creator economy.