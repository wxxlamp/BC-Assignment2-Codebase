# Q2 
## Deployed testnet address links
    contract address: 0x8c324d7F250Bacd2bF176821b047BfC47d698E44

    URL from etherscan: https://sepolia.etherscan.io/address/0x8c324d7F250Bacd2bF176821b047BfC47d698E44#code

## metadata JSON samples.
```json
{
  "name": "Creator: Alice",
  "description": "Lifestyle creator focusing on wellness and productivity.",
  "image": "ipfs://bafybeiexampleavatarhash",
  "external_url": "https://alice.example.com",
  "attributes": [
    {"trait_type": "Category", "value": "Lifestyle"},
    {"trait_type": "Tier", "value": "Bronze"},
    {"display_type": "number", "trait_type": "InfluenceScore", "value": 1234}
  ]
}

```
## Business Logic
1. Roles and Permissions:

        1.Admin: Possesses the highest privileges, capable of setting thresholds and assigning roles.
        2.Oracle: Responsible for updating creators' influence scores (e.g., from external data sources: likes, views).
        3.System: Handles internal system boosts (e.g., boosts from donations or purchases).


2. Tier thresholds:
    
        1.Unranked: score < bronze；
        2.Bronze: score ≥ bronze
        3.Silver: score ≥ silver
        4.Gold: score ≥ gold

    Thresholds are managed by admin.

3. Score Update Logic

        1.Oracle Update: Call updateScore to increment creator points.
        2.System Boost: Call systemBoost to increment creator points.
        3.Batch Update: Call batchUpdate to update multiple creators' points simultaneously.

    Each update triggers the InfluenceUpdated event, containing: creator address, new points, new level, and points incremented (delta).

4. External Query Interface

        1.scoreOf(address) → Returns the creator's current score.
        2.tierOf(address) → Returns the creator's current tier.

5. Business Process

        1.Deploy Contract: Administrator sets initial thresholds.
        2.Assign Roles:Administrator authorizes Oracle and System.
        3.Data Updates: 
            3.1.Oracle updates scores based on external data; 
            3.2.System boosts scores based on internal events; 
            3.3.Batch updates save gas.
        4.Tier Changes: Score changes may trigger tier upgrades or downgrades.
        5.Governance Adjustments: Administrators modify thresholds based on community feedback or economic conditions.
        6.Query Interface: External applications or frontends call scoreOf / tierOf to retrieve user tiers.
