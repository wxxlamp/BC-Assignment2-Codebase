# NFT-Based Influencer Reputation Platform

## Overview

A decentralized platform where creators mint unique NFTs representing their brand identity, with **influence scores** that change dynamically based on verified social interactions, endorsements, and engagement metrics. The system supports actions that boost visibility, gamify engagement, and preserve reputation on-chain.

---

## Architecture

This platform follows a **three-contract structure** as recommended:

```
┌─────────────────────────────────────────────────────────┐
│  InfluencerNFT.sol                                      │
│  • ERC-721 NFT minting & metadata storage               │
│  • Tier system (Bronze/Silver/Gold)                     │
│  • Event logging (Reputation Immutable Log)             │
│  • Soul-bound mechanism (non-transferable)              │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────────────────────┐
│  ReputationManager.sol                                  │
│  • Endorsement logic between influencers                │
│  • Reputation score calculation                         │
│  • Content quality & engagement updates                 │
│  • Automatic tier promotion                             │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────────────────────┐
│  FanToken.sol (Optional +5 bonus)                       │
│  • ERC-20 token for fans                                │
│  • Boost influencer engagement                          │
│  • Airdrop claims for influencers                       │
│  • Gamification mechanism                               │
└─────────────────────────────────────────────────────────┘
```

---

## Project Structure

```
Question_2/
├── Code/
│   ├── InfluencerNFT.sol
│   ├── ReputationManager.sol
│   └── FanToken.sol
├── flatten_code/
│   ├── InfluencerNFT_flattened.sol
│   ├── ReputationManager_flattened.sol
│   └── FanToken_flattened.sol
├── Matplotlib_plot/
│   ├── influencer_growth_logs.csv
│   ├── visualize_influencer_growth.py
│   └── influencer_growth_analysis.png
├── verification_url/
│   └── contract_addresses.txt
├── metadata_samples.json
└── README.md
```

---

## Contract Files

| File | Description | Standard |
|------|-------------|----------|
| `Code/InfluencerNFT.sol` | Creator identity NFT with metadata and tier system | ERC-721 |
| `Code/ReputationManager.sol` | Handles influence score updates and endorsements | - |
| `Code/FanToken.sol` | Fan token for boosting creators (Optional) | ERC-20 |
| `flatten_code/*_flattened.sol` | Flattened contracts for Etherscan verification | - |
| `metadata_samples.json` | NFT metadata examples (3 influencers with attributes) | JSON |
| `Matplotlib_plot/visualize_influencer_growth.py` | Python script for generating growth analysis charts | Python |
| `Matplotlib_plot/influencer_growth_logs.csv` | Simulated event logs for 5 creators (29 events) | CSV |
| `Matplotlib_plot/influencer_growth_analysis.png` | Generated visualization (6 charts, 300 DPI) | Image |

---

## System Features

### 1. Creator Registration and NFT Minting (ERC-721)
Each creator sets up a profile NFT storing metadata:
- Creator name
- Category (e.g., Gaming, Art, Music)
- URI to avatar metadata
- Initial reputation score: **100** (Bronze tier)

**Function:**
```solidity
registerInfluencer(string _name, string _category, string _avatarURI)
```

### 2. Influence Metrics Tracking
Numeric scores increase through:
- **Endorsements** from other verified influencers (+10 points each)
- **Content Quality Score** (0-100 scale, ×0.5 weight)
- **Engagement Score** (0-100 scale, ×0.3 weight)

### 3. Tier System / Badges
Influence tier changes automatically based on reputation score:

| Tier | Score Range | Badge |
|------|-------------|-------|
| Bronze | 0 - 499 | Entry level |
| Silver | 500 - 749 | Established |
| Gold | 750 - 1000 | Elite |

**Auto-promotion:** When score crosses threshold, `TierPromoted` event is emitted.

### 4. Reputation Immutable Log
Events emitted for every influence increase:
- `InfluencerRegistered` - New creator joined
- `ReputationScoreIncreased` - Score updated with reason
- `TierPromoted` - Tier level changed
- `EndorsementGiven` - Creator endorsed another

Enables external analytics or dashboard visualization.

### 5. Reward Token (Optional +5 pts)
**FanToken** - Simple ERC-20 used to:
- **Boost creator scores:** Fans spend 10 tokens to give +5 engagement points
- **Claim NFT airdrops:** Influencers get 100 tokens on first claim
- **Fan rewards:** Owner distributes tokens to active fans

---

## Business Logic: Reputation Score Calculation

### Formula:
```
Reputation Score = (endorsements × 10) + (contentQuality × 0.5) + (engagement × 0.3)
```

**Maximum Score:** 1000 (capped)

### Example Calculation:

**Influencer Alice:**
- Endorsements: 15
- Content Quality: 80
- Engagement: 90

```
Score = (15 × 10) + (80 × 0.5) + (90 × 0.3)
      = 150 + 40 + 27
      = 217 points → Bronze Tier
```

**After 35 more endorsements:**
```
Score = (50 × 10) + (80 × 0.5) + (90 × 0.3)
      = 500 + 40 + 27
      = 567 points → Silver Tier (promoted)
```

### Tier Computation:
```solidity
function getTier(uint256 _tokenId) public view returns (string memory) {
    uint256 score = influencers[_tokenId].reputationScore;
    
    if (score >= 750) return "Gold";
    else if (score >= 500) return "Silver";
    else return "Bronze";
}
```

---

## Deployment Instructions

### Prerequisites:
1. **MetaMask** installed with **Sepolia Testnet** selected
2. **Sepolia ETH** from faucet: https://sepoliafaucet.com/
3. **Remix IDE**: https://remix.ethereum.org/

### Deployment Order:

#### Step 1: Deploy InfluencerNFT.sol
```
Compiler: 0.8.20
Optimizer: Enabled (200 runs)
Constructor: None
```
**Copy deployed address** to use as `NFT_ADDRESS`

#### Step 2: Deploy ReputationManager.sol
```
Constructor Parameters:
  _influencerNFT: <NFT_ADDRESS>
```
**Copy deployed address** to use as `REPUTATION_MGR_ADDRESS`

#### Step 3: Deploy FanToken.sol
```
Constructor Parameters:
  _influencerNFT: <NFT_ADDRESS>
  _reputationManager: <REPUTATION_MGR_ADDRESS>
```
**Copy deployed address** to use as `FAN_TOKEN_ADDRESS`

#### Step 4: Connect Contracts
In **InfluencerNFT** deployed contract:
```solidity
setReputationManager(REPUTATION_MGR_ADDRESS)
```

### Verify Deployment:
```solidity
// Should return REPUTATION_MGR_ADDRESS
InfluencerNFT.reputationManager()

// Should return NFT_ADDRESS
ReputationManager.influencerNFT()

// Should return NFT_ADDRESS
FanToken.influencerNFT()
```

---

## Testing Workflow

### 1. Register Influencers
```solidity
// Alice registers
registerInfluencer("Alice", "Gaming", "ipfs://alice-avatar")
// Returns tokenId = 1

// Bob registers
registerInfluencer("Bob", "Art", "ipfs://bob-avatar")
// Returns tokenId = 2
```

### 2. Endorse Other Influencers
```solidity
// Alice (tokenId 1) endorses Bob (tokenId 2)
ReputationManager.endorseInfluencer(2)

// Bob's score increases by 10 points
// Event: EndorsementGiven(1, 2, timestamp)
```

### 3. Update Metrics (Owner Only)
```solidity
// Owner updates Alice's content quality
ReputationManager.setContentQuality(1, 85)

// Owner updates Bob's engagement
ReputationManager.setEngagementScore(2, 75)
```

### 4. FanToken Operations
```solidity
// Alice claims airdrop (100 FAN tokens)
FanToken.claimAirdrop(1)

// Fan boosts Alice (costs 10 FAN → +5 engagement)
FanToken.boostInfluencer(1)

// Owner distributes tokens to fans
FanToken.distributeFanRewards([fanAddress], [50 * 10**18])
```

### 5. Check Tier Promotion
```solidity
// View current tier
InfluencerNFT.getTier(1) // Returns "Bronze", "Silver", or "Gold"

// Get full data
InfluencerNFT.getInfluencerData(1)
// Returns: name, category, avatarURI, reputationScore, etc.

// Get score breakdown
ReputationManager.getScoreBreakdown(1)
// Returns: (endorsementPoints, contentPoints, engagementPoints, totalScore)
```

---

## Key Functions Reference

### InfluencerNFT.sol

| Function | Access | Description |
|----------|--------|-------------|
| `registerInfluencer(name, category, avatarURI)` | Public | Mint soul-bound NFT |
| `getInfluencerData(tokenId)` | View | Get metadata & scores |
| `getTier(tokenId)` | View | Get current tier |
| `setReputationManager(address)` | Owner | Link ReputationManager |
| `deactivateInfluencer(tokenId)` | Owner | Disable influencer |
| `isInfluencerActive(tokenId)` | View | Check active status |

### ReputationManager.sol

| Function | Access | Description |
|----------|--------|-------------|
| `endorseInfluencer(tokenId)` | Registered Influencers | Endorse another creator |
| `setContentQuality(tokenId, score)` | Owner | Update content score (0-100) |
| `setEngagementScore(tokenId, score)` | Owner | Update engagement (0-100) |
| `simulateSocialInteraction(tokenId, boost)` | Public | Boost engagement (+0-20) |
| `getScoreBreakdown(tokenId)` | View | View calculation details |
| `hasEndorsed(fromId, toId)` | View | Check endorsement status |

### FanToken.sol

| Function | Access | Description |
|----------|--------|-------------|
| `claimAirdrop(tokenId)` | NFT Owners | Claim 100 FAN (one-time) |
| `boostInfluencer(tokenId)` | Token Holders | Spend 10 FAN → +5 engagement |
| `distributeFanRewards(recipients, amounts)` | Owner | Mint tokens to fans |
| `getBoostStats(tokenId)` | View | View boost statistics |
| `burn(amount)` | Token Holders | Burn own tokens |

---

## Security Features

### 1. Soul-Bound NFTs (Non-Transferable)
```solidity
function _update(address to, uint256 tokenId, address auth) internal override {
    address from = _ownerOf(tokenId);
    if (from != address(0) && to != address(0)) {
        revert("Soul-bound: Transfer not allowed");
    }
    return super._update(to, tokenId, auth);
}
```
**Purpose:** Reputation cannot be sold/transferred, ensuring authenticity.

### 2. Access Control
- `onlyOwner`: Admin functions (activate/deactivate, update scores)
- `onlyReputationManager`: Score updates only via ReputationManager
- Endorsement validation: Must be registered & active influencer

### 3. Endorsement Rules
- Cannot endorse yourself
- Cannot endorse same influencer twice
- Inactive influencers cannot endorse/be endorsed
- Must be registered influencer to endorse

### 4. Score Safeguards
- Content Quality & Engagement capped at 100
- Reputation score capped at 1000
- Engagement boost limited to +20 per interaction

---

## Use Cases

### 1. Brand Partnership Selection
Brands can filter influencers by tier:
```solidity
// Only work with Gold tier creators
if (getTier(influencerId) == "Gold") {
    // Offer premium partnership
}
```

### 2. Transparent Reputation History
All score changes logged on-chain:
- When: `block.timestamp`
- Reason: `"Endorsement received"`, `"Content quality updated"`
- Old/New scores tracked

### 3. Fan Engagement Gamification
Fans use tokens to support favorite creators:
```
Fan holds 50 FAN tokens
Boosts creator 5 times (5 x 10 tokens)
Creator gains +25 engagement points
Reputation increases accordingly
```

### 4. Anti-Fraud Mechanism
- On-chain verification prevents fake follower counts
- Endorsements only from verified influencers
- Immutable event logs for auditing

---

## Bonus Features (+5 Points)

### FanToken Integration:
1. **Initial Supply:** 1,000,000 FAN tokens
2. **Airdrop:** Each influencer can claim 100 FAN once
3. **Boost Mechanism:** 
   - Cost: 10 FAN
   - Effect: +5 engagement points
   - Tokens burned (deflationary)
4. **Promotional Distribution:** Owner can reward active fans

**Economic Loop:**
```
Owner distributes tokens to Fans
  |
  v
Fans boost Influencers (burn tokens)
  |
  v
Influencers gain higher engagement and better tier
  |
  v
Brands partner with top-tier influencers
```

---

## Assignment Deliverables Checklist

- [x] **Smart Contract Code**
  - [x] InfluencerNFT.sol (ERC-721) - Located in `Code/`
  - [x] ReputationManager.sol (Score logic) - Located in `Code/`
  - [x] FanToken.sol (ERC-20, Optional +5) - Located in `Code/`

- [x] **Flattened Contracts**
  - [x] InfluencerNFT_flattened.sol - Located in `flatten_code/`
  - [x] ReputationManager_flattened.sol - Located in `flatten_code/`
  - [x] FanToken_flattened.sol - Located in `flatten_code/`

- [x] **NFT Metadata JSON**
  - [x] metadata_samples.json - 3 influencer examples with full attributes

- [x] **Deployment Information**
  - [x] Contract addresses - Located in `verification_url/`

- [x] **Business Logic Documentation** (This README)
  - [x] Reputation formula explained
  - [x] Tier computation logic
  - [x] Use cases and examples

- [x] **Bonus Visualization (Optional)**
  - [x] visualize_influencer_growth.py - Located in `Matplotlib_plot/`
  - [x] influencer_growth_logs.csv - 5 creators, 29 events
  - [x] influencer_growth_analysis.png - 6 charts showing growth trends

---

## Etherscan Verification

### After Deployment:

1. Go to **Sepolia Etherscan**: https://sepolia.etherscan.io/
2. Search for your contract address
3. Click **"Contract"** → **"Verify and Publish"**
4. Fill in:
   - Compiler: `v0.8.20`
   - Optimization: `Yes` (200 runs)
   - License: `MIT`
5. Paste flattened contract code (use Remix Flattener plugin)
6. For ReputationManager & FanToken, encode constructor arguments

### Constructor Arguments Encoding:
```
ReputationManager:
  _influencerNFT: <NFT_ADDRESS>

FanToken:
  _influencerNFT: <NFT_ADDRESS>
  _reputationManager: <REPUTATION_MGR_ADDRESS>
```

Use Remix or Etherscan's ABI encoder to get hex-encoded values.

---

## Additional Resources

- **OpenZeppelin Contracts:** https://docs.openzeppelin.com/contracts/
- **ERC-721 Standard:** https://eips.ethereum.org/EIPS/eip-721
- **ERC-20 Standard:** https://eips.ethereum.org/EIPS/eip-20
- **Remix IDE:** https://remix.ethereum.org/
- **Sepolia Faucet:** https://sepoliafaucet.com/

---

## Troubleshooting

### Issue: "Only ReputationManager can call"
**Solution:** Make sure you called `setReputationManager()` on InfluencerNFT contract.

### Issue: "Already endorsed"
**Solution:** Each influencer can only endorse another influencer once.

### Issue: "Insufficient tokens" (FanToken)
**Solution:** 
1. Claim airdrop if you're an influencer: `claimAirdrop(tokenId)`
2. Or ask owner to distribute tokens: `distributeFanRewards()`

### Issue: Stack too deep compilation error
**Solution:** Already fixed by removing tier from getInfluencerData(). Call getTier() separately.

---

## Authors

**CSIT5760 Blockchain Assignment 2 - Question 2**

---

## License

MIT License - See contract headers for details.
