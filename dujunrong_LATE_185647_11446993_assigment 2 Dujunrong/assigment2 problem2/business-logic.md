# NFT-Based Influencer Reputation Platform: Business Logic and Architecture

**Author:** Du Jun Rong  
**Date:** November 1, 2025

## 1. Introduction

This document outlines the business logic, architecture, and technical implementation of the decentralized influencer reputation platform. The platform leverages Non-Fungible Tokens (NFTs) on the Ethereum blockchain to create a transparent, dynamic, and immutable system for measuring and rewarding digital influence. 

In the burgeoning creator economy, a verifiable and standardized measure of influence is crucial. This platform addresses this need by providing creators with a unique ERC-721 NFT that serves as their digital identity. This NFT's metadata dynamically updates to reflect the creator's **Influence Score**, which is algorithmically calculated based on verified on-chain and off-chain interactions. The system is designed to foster a more direct and engaging relationship between creators and their fans, while providing a permanent, auditable record of a creator's reputation.

## 2. Core Components & System Architecture

The platform is built upon a modular smart contract architecture, ensuring security, scalability, and clear separation of concerns. The core components are three distinct but interconnected smart contracts deployed on the blockchain.

| Contract            | Standard  | Purpose                                                                                                                              |
| ------------------- | --------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `InfluencerNFT.sol` | ERC-721   | Represents the creator's unique identity. It stores core profile metadata, the dynamic influence score, and the current reputation tier. |
| `ReputationManager.sol` | N/A       | Acts as the central logic hub for all reputation-related activities. It processes interactions, calculates points, and updates scores. |
| `FanToken.sol`      | ERC-20    | An optional utility token that provides fans with a means to directly support creators and boost their influence in a tangible way.      |

The contracts interact as follows:

1.  **Creator Registration:** A creator calls the `registerCreator` function in the `InfluencerNFT` contract. This mints a new, soulbound ERC-721 token to their address and initializes their on-chain profile.
2.  **Interaction Processing:** Fans interact with a creator's content (e.g., like, share, donate). These actions are processed by the `ReputationManager` contract.
3.  **Score Updates:** The `ReputationManager` calculates the appropriate influence points for each action and calls the `updateInfluenceScore` function on the `InfluencerNFT` contract. This function is restricted and can only be called by the authorized `ReputationManager`.
4.  **Token Boosting:** Fans can spend `FanToken`s by calling the `boostWithTokens` function in the `ReputationManager`. This contract then calls the `spendForBoost` function on the `FanToken` contract (which burns the tokens) before updating the creator's score in `InfluencerNFT`.

This decoupled architecture ensures that the core NFT identity is separate from the business logic that governs reputation, allowing for future upgrades to the reputation system without altering the fundamental creator NFTs.

## 3. Influence Score Calculation

The **Influence Score** is a numeric representation of a creator's impact and engagement within the ecosystem. The score is designed to be cumulative and increases through a variety of actions performed by fans and supporters. The `ReputationManager` contract defines the points awarded for each type of interaction.

| Action                      | Points Awarded                                 | Function Called in `ReputationManager` |
| --------------------------- | ---------------------------------------------- | -------------------------------------- |
| **Like Content**            | 1 point per like                               | `likeContent(creator)`                 |
| **Share Content**           | 5 points per share                             | `shareContent(creator)`                |
| **Comment on Content**      | 3 points per comment                           | `commentOnContent(creator)`            |
| **ETH Donation**            | 10 points per Wei donated                      | `donateToCreator(creator)`             |
| **Fan Token Boost**         | 2 points per `FAN` token spent                 | `boostWithTokens(creator, amount)`     |

To prevent spam and ensure genuine engagement, a cooldown period of **1 minute** is enforced per user per creator for basic interactions (like, share, comment).

## 4. Influence Tier System

To gamify engagement and provide clear milestones for creators, the platform implements a dynamic **Influence Tier System**. A creator's tier is automatically computed and updated based on their total Influence Score. The `InfluencerNFT` contract contains the logic for tier calculation.

When a creator's score is updated, the contract checks if the new score crosses a tier threshold. If it does, the creator's `currentTier` is upgraded, and a `TierUpgraded` event is emitted.

The tier thresholds are defined as follows:

| Tier       | Minimum Influence Score Required |
| ---------- | -------------------------------- |
| **Bronze** | 0                                |
| **Silver** | 1,000                            |
| **Gold**   | 5,000                            |
| **Platinum**| 10,000                           |
| **Diamond**| 50,000                           |

These tiers are stored on-chain within the creator's profile and can be reflected in the NFT's metadata, making a creator's reputation level instantly verifiable by any third-party application or marketplace.

## 5. Immutable Reputation Log

A key feature of the platform is the creation of an immutable, on-chain log of a creator's reputation history. This is achieved through the emission of events from the smart contracts whenever a reputation-related action occurs. These events can be indexed and queried by external analytics tools, dashboards, or data providers to build a rich, verifiable history of influence growth.

The primary events are:

-   `CreatorRegistered(address creator, uint256 tokenId, ...)`: Fired when a new creator joins the platform.
-   `InfluenceUpdated(address creator, uint256 newScore, string tier)`: Fired every time a creator's score changes, providing a real-time feed of activity.
-   `TierUpgraded(address creator, string oldTier, string newTier, ...)`: Fired specifically when a creator advances to a new influence tier.
-   `DonationReceived(...)`, `ContentLiked(...)`, etc.: Granular events for each specific type of interaction, allowing for detailed analysis.

## 6. Fan Token (ERC-20) Integration

The optional `FanToken` (ticker: `FAN`) is an ERC-20 utility token that adds another layer to the creator economy. Its primary functions are:

1.  **Direct Support:** Fans can purchase or earn `FAN` tokens and spend them to directly boost a creator's Influence Score. This provides a more direct and impactful way to show support than traditional social media metrics.
2.  **Economic Incentive:** Creators can reward their most loyal fans with `FAN` token airdrops, creating a circular economy where engagement is rewarded with the means to further support creators.
3.  **Gated Access:** In the future, `FAN` tokens could be used to unlock exclusive content, participate in governance, or gain access to special creator events.

When a fan uses the `boostWithTokens` function, the specified amount of `FAN` tokens is burned, removing them from circulation. This deflationary mechanism can potentially increase the value of the remaining tokens as the platform grows.
