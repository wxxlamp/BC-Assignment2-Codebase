
# NFT Metadata JSON Samples

## 1. Bronze Tier Creator Metadata
```json
{
  "name": "CryptoArtist Profile NFT",
  "description": "Influencer Reputation NFT",
  "image": "ipfs://QmArtExampleAvatarImageHash987654321",
  "attributes": [
    {
      "trait_type": "Creator",
      "value": "CryptoArtist"
    },
    {
      "trait_type": "Category",
      "value": "Digital Art"
    },
    {
      "trait_type": "Score",
      "value": 150,
      "display_type": "number"
    },
    {
      "trait_type": "Tier",
      "value": "Bronze"
    }
  ]
}
```
## 2. Silver Tier Creator Metadata
```json
{
  "name": "TechEducator Profile NFT", 
  "description": "Influencer Reputation NFT",
  "image": "ipfs://QmTechExampleAvatarImageHash456789123",
  "attributes": [
    {
      "trait_type": "Creator",
      "value": "TechEducator"
    },
    {
      "trait_type": "Category",
      "value": "Technology"
    },
    {
      "trait_type": "Score", 
      "value": 750,
      "display_type": "number"
    },
    {
      "trait_type": "Tier",
      "value": "Silver"
    }
  ]
}
```
## 3. Gold Tier Creator Metadata
```json
{
  "name": "Web3Influencer Profile NFT",
  "description": "Influencer Reputation NFT",
  "image": "ipfs://QmWeb3ExampleAvatarImageHash789123456", 
  "attributes": [
    {
      "trait_type": "Creator",
      "value": "Web3Influencer"
    },
    {
      "trait_type": "Category",
      "value": "Blockchain"
    },
    {
      "trait_type": "Score",
      "value": 2500, 
      "display_type": "number"
    },
    {
      "trait_type": "Tier",
      "value": "Gold"
    }
  ]
}
```
## 4. New Creator (None Tier) Metadata
```json
{
  "name": "DigitalCreator Profile NFT",
  "description": "Influencer Reputation NFT - Building digital influence on-chain",
  "image": "ipfs://QmXyzExampleAvatarImageHash123456789",
  "attributes": [
    {
      "trait_type": "Creator",
      "value": "DigitalCreator"
    },
    {
      "trait_type": "Category", 
      "value": "Lifestyle"
    },
    {
      "trait_type": "Score",
      "value": 0,
      "display_type": "number"
    },
    {
      "trait_type": "Tier",
      "value": "None"
    }
  ]
}
```

## After Token Boost Metadata (Score: 180 → 230)
```json
{
  "name": "MusicProducer Profile NFT",
  "description": "Influencer Reputation NFT", 
  "image": "ipfs://QmMusicExampleAvatarImageHash321654987",
  "attributes": [
    {
      "trait_type": "Creator",
      "value": "MusicProducer"
    },
    {
      "trait_type": "Category",
      "value": "Music"
    },
    {
      "trait_type": "Score",
      "value": 230,
      "display_type": "number"
    },
    {
      "trait_type": "Tier", 
      "value": "Bronze"
    }
  ]
}
```

## Metadata Generation Logic Explanation:
### Field Mapping from Solidity Code:
```javascript
// Direct mapping from CreatorProfile struct
attributes = [
  creatorName,    // → "Creator" trait (from struct)
  category,       // → "Category" trait (from struct)  
  influenceScore, // → "Score" trait (dynamic number)
  currentTier     // → "Tier" trait (calculated by _calculateTier function)
]
// Tier calculation logic (based on contract constants):
// BRONZE_THRESHOLD = 100
// SILVER_THRESHOLD = 500  
// GOLD_THRESHOLD = 2000
```
### Dynamic Update Mechanism:
-   **Score Updates**: When `ReputationManager` calls `updateInfluenceScore()`
-   **Tier Changes**: Automatically recalculated via `_calculateTier()` internal function
-   **Event Emission**: `TierUpdated` event emitted when tier changes
-   **Metadata Refresh**: `tokenURI()` function generates real-time updated metadata
### Actual Contract Call Examples:
```solidity
// Register new creator
influencerNFT.registerCreator("Web3Influencer", "Blockchain", "ipfs://QmWeb3...");

// Update score through social interactions
reputationManager.updateScoreWithAction(creatorAddress, "like");     // +1 point
reputationManager.updateScoreWithAction(creatorAddress, "share");    // +5 points  
reputationManager.updateScoreWithAction(creatorAddress, "donation"); // +10 points
reputationManager.updateScoreWithAction(creatorAddress, "purchase"); // +20 points

// Boost influence using FanTokens
reputationManager.boostInfluenceWithTokens(creatorAddress, 50 * 10**18); // +50 points
```
