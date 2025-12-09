# Influencer Reputation Platform

A decentralized platform for measuring and rewarding digital influence in the creator economy using NFTs and on-chain reputation tracking.

![Solidity](https://img.shields.io/badge/Solidity-0.8.20-blue)
![OpenZeppelin](https://img.shields.io/badge/OpenZeppelin-5.0.0-purple)
![Hardhat](https://img.shields.io/badge/Hardhat-2.19.0-yellow)

## Overview

This platform enables content creators to:
- **Mint unique Profile NFTs** representing their brand identity (ERC-721)
- **Track influence scores** that change dynamically based on engagement
- **Earn tier badges** (Bronze -> Silver -> Gold -> Platinum -> Diamond)
- **Receive fan support** through ETH donations and token boosts
- **Build immutable reputation** with on-chain event logging

## Smart Contract Architecture

```
contracts/
├── InfluencerNFT.sol     # ERC-721 profile NFTs with metadata
├── ReputationManager.sol  # Score tracking and tier promotions
└── FanToken.sol          # ERC-20 utility token for boosting
```

### Contract Interactions

```
┌──────────────────┐      ┌────────────────────┐      ┌──────────────┐
│  InfluencerNFT   │<---->│ ReputationManager  │<---->│   FanToken   │
│   (ERC-721)      │      │   (Score Logic)    │      │   (ERC-20)   │
└──────────────────┘      └────────────────────┘      └──────────────┘
        │                          │                         │
        v                          v                         v
   Creator Profiles          Influence Scores          Boost/Airdrop
   Category System           Tier Badges               Burn Mechanism

