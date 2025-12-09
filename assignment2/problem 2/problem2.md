1. The Solidity contracts are in the folder contracts/

2. Deployed testnet address links + metadata JSON samples:

    Successfully verified contract FanToken on the block explorer.
    https://sepolia.etherscan.io/address/0xb94a09B026eB493263CEeE8d6A71e9c9f219C43E#code


    Successfully verified contract InfluencerNFT on the block explorer.
    https://sepolia.etherscan.io/address/0xc581F77453Ad90E71aC994bBe3c11573e7B5A233#code

3. Metadata JSON
``` json
    {
  "name": "CryptoArtist #1",
  "description": "Official Influencer Identity for CryptoArtist.",
  "image": "ipfs://QmYourImageHash",
  "attributes": [
    { "trait_type": "Category", "value": "Digital Art" },
    { "trait_type": "Join Date", "value": "2025-11-27" }
  ]
}
```

4. NFT-Based Influencer Reputation Platform: Business Logic & Tier System

### **1. Business Logic Overview**

This platform is a decentralized reputation management system designed to tokenize and gamify the digital influence of content creators. The core mechanism revolves around an ERC-721 NFT that acts as a dynamic "identity card" for each creator.

*   **Creator Identity (NFT):**
    Upon registration, a creator mints a unique **InfluencerNFT**. This NFT stores immutable metadata (Name, Category, etc.) pointing to an IPFS URI. Unlike static NFTs, the attributes of this NFT (specifically "Score" and "Tier") are dynamic and evolve based on on-chain interactions.

*   **Engagement & Scoring:**
    Influence is quantified as a numeric **"Influence Score"**. This score increases through verified actions, primarily simulated by:
    *   **Fan Boosts:** Fans purchase and spend **FanTokens (ERC-20)** to support creators. Each token spent translates directly into score points (e.g., 1 Token = 1 Score Point).
    *   **System Updates:** An admin or oracle can manually update scores to reflect off-chain metrics (e.g., viral tweets, YouTube subscribers).

*   **Incentives:**
    *   **For Creators:** Higher scores lead to prestige tiers (Gold/Silver), unlocking potential platform perks or higher visibility.
    *   **For Fans:** Supporting creators is gamified. Future expansions could reward top supporters with exclusive NFT drops or access.

***

### **2. Influence Tier Computation**

The platform implements an **automatic tier progression system**. Tiers are not stored as static data but are derived dynamically from the creator's current `Influence Score` whenever a query is made or a state change occurs.

#### **Tier Thresholds:**

| Tier Level | Score Range | Description |
| :--- | :--- | :--- |
| **Bronze** | `0 - 99` | Entry-level tier for new creators. |
| **Silver** | `100 - 499` | Intermediate tier. Achieved after moderate community support. |
| **Gold** | `500+` | Top-tier status. Reserved for high-impact influencers. |

#### **Computation Logic:**
The smart contract uses a view function `getTier(uint256 score)` to determine the tier. This ensures that as soon as a score crosses a threshold, the tier updates instantly without requiring a separate transaction to "claim" the new rank.

**Pseudocode Logic:**
```solidity
function getTier(score) {
    if (score >= 500) return "Gold";
    if (score >= 100) return "Silver";
    return "Bronze";
}
```

**Event Logging:**
Every time a score increases (via `boostCreator` or `updateScore`), the contract emits an `InfluenceUpdated` event. This event logs the **new score** and the **current tier**, allowing off-chain indexers (like The Graph) or frontend dashboards to track reputation history and visualize growth over time.

***

**Key Benefits of this Design:**
1.  **Transparency:** All reputation changes are verifiable on-chain.
2.  **Immutability:** Once earned, history cannot be erased (though scores could be designed to decay, in this MVP they only increase).
3.  **Interoperability:** The "Tier" is public data, meaning other dApps could grant special access (e.g., a VIP Metaverse room) specifically to holders of "Gold Tier" InfluencerNFTs.
