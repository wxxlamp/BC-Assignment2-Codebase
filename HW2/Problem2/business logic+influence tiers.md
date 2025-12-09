**Business Logic Summary and Influence Tier Computation**





This system implements an on-chain reputation framework for content creators using Ethereum smart contracts. It consists of two core components—**InfluencerNFT** and **ReputationManager**—plus an optional ERC-20 **FanToken** for gamified boosts. All interactions and state changes are recorded immutably on the blockchain for transparency and auditability.



------





## **1. Business Logic Overview**







### **1.1 Creator Registration**





Creators register themselves by calling the registerCreator function in the **ReputationManager** contract.

The steps are:



1. The caller (msg.sender) must not already be registered.

2. ReputationManager instructs **InfluencerNFT** to mint a unique ERC-721 profile NFT for the creator.

3. Metadata such as creator name, category, and avatar URI is stored alongside the minted NFT.

4. A CreatorInfo record is created with:

   

   - registered = true
   - score = 0
   - tier = Bronze
   - profileTokenId = newly minted NFT ID

   

5. Events are emitted so external systems can index new creators.





This ensures each creator has a **unique, verifiable, non-transferable profile NFT** serving as their on-chain identity.



------





### **1.2 Influence Score Updates**





A creator’s influence score represents their reputation growth and engagement.

Updates can only be made by:



- the **contract owner** (platform admin), or
- addresses explicitly approved as **oracles**.





Authorised parties call:

```
updateScore(creatorAddress, points)
```

Each update:



1. Validates that the creator is registered.
2. Adds points to the creator’s existing score.
3. Recomputes the creator’s tier (see Section 2).
4. Stores the updated score and tier.
5. Emits InfluenceUpdated for analytics dashboards and off-chain indexers.





This design ensures score updates are **trusted, controlled, and tamper-resistant**.



------





### **1.3 Optional: Token-Based Influence Boosts**





When the bonus **FanToken** contract is used, creators may spend ERC-20 tokens to gain influence points.



Flow:



1. Creator approves the ReputationManager to spend FAN tokens.
2. Calls boostInfluenceWithTokens(amount).
3. FAN tokens are transferred to a treasury.
4. Influence points are awarded proportionally (e.g., 1 FAN = 10 points).
5. Tier is recomputed and events emitted.





This mechanism provides a **gamified, opt-in** way for creators to promote their profiles.



------





## **2. Influence Tier Computation**





Influence tiers classify creators into three categories:



- **Bronze**
- **Silver**
- **Gold**





Two adjustable thresholds define tier boundaries:

```
silverThreshold
goldThreshold
```

The computation is performed every time the score changes, using:

```
function _computeTier(uint256 score) returns (Tier)
```



### **Tier Rules**



| **Condition**                           | **Tier**   |
| --------------------------------------- | ---------- |
| score < silverThreshold                 | **Bronze** |
| silverThreshold ≤ score < goldThreshold | **Silver** |
| score ≥ goldThreshold                   | **Gold**   |

Whenever a tier changes (e.g., Silver → Gold), the new tier is stored and emitted via an event. This allows dashboards, wallets, and indexing services (e.g., The Graph) to track creator milestones over time.



------





## **3. Summary**





- **InfluencerNFT** creates a verifiable, non-transferable on-chain identity for each creator.
- **ReputationManager** manages registration, score updates, event logging, and tier computation.
- Influence tiers reflect cumulative score thresholds and adjust automatically as creators grow.
- (Optional) **FanToken** integrates token-based boosting for gamification.





This design results in a transparent, extensible, and fully on-chain creator reputation system suitable for decentralized platforms or Web3 social applications.



