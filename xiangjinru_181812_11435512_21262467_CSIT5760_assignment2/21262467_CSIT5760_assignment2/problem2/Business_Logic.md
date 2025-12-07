# Business Logic & Influence Tier Calculation (Sepolia Testnet)

## 1. Core Contract Architecture (Deployed Addresses)

- ReputationManager: 0x9CA68d5336032687125Ab7a8298f760C7a93f0bB (Manages score updates and tier calculation)
- InfluencerNFT: 0x2B1cBEAF10b430edF170396F18696a4dF5A52197 (Mints creator NFTs and stores metadata)
- FanToken: 0x903b00E1eaD7B24455d049fc3CA9963B28a762f5 (ERC-20 token for fan-driven score boosts and airdrops)
- Contract Link: ReputationManager is linked to InfluencerNFT via setInfluencerNFT (tx hash: 0x5ef944e583f271328f8dc26cde5a443d2804d811b301fd9a81a479f8bc94d125)

## 2. Core Business Processes

### 2.1 Creator Registration & NFT Minting

- Trigger: Creator calls InfluencerNFT.registerCreator(string name, string category, string avatarURI) (e.g., name="Luna", category="Technology", avatarURI="ipfs://bafkreif6ye4p7twmiiu5orno6qzfno5zu5dhwt5eytjbnofwd7ncr3crjm/luna_tech_avatar.png")
- Execution:
  1. Mints a unique ERC-721 NFT for the creator (token ID auto-increments, e.g., ID=1)
  2. Stores metadata (name, category, avatar) via IPFS; NFT tokenURI points to the IPFS metadata JSON
  3. Emits CreatorRegistered event (records creator address and token ID)
- Verification: Check NFT ownership via InfluencerNFT.balanceOf(creatorAddress) (returns 1 if registered)

### 2.2 Influence Score Update

- Permission Control: Only the contract owner (0x0362ef89fDbF54543b7C092e162cB83A3a0e1C02) or authorized oracles (added via ReputationManager.addOracle) can update scores
- Update Process:
  1. Authorized account calls ReputationManager.updateScore(address creator, uint256 points) (e.g., add 50 points to 0x0362...e1C02)
  2. Contract verifies the creator is registered (via InfluencerNFT ownership check)
  3. Updates the score mapping (influencerScores[creator] += points)
  4. Emits InfluenceUpdated event (includes creator address, new score, and current tier)
- Logging: Events are recorded on-chain; exportable as CSV via Etherscan/Blockscout for visualization

### 2.3 Tier Auto-Promotion

- Calculation Logic: Tier is determined in real-time by calling InfluencerNFT.getTier(uint256 score); ReputationManager uses this logic when updating scores
- Tier Rules: See Section 3 below
- Trigger: Tier updates automatically when the score crosses a threshold (e.g., 99 → 100 points triggers Bronze → Silver)

### 2.4 FanToken Functionality

- Token Minting: 1,000,000 FanTokens minted to the owner (0x0362...e1C02) at deployment (tx hash: 0x88c725e7526175f037bf2ef934d5e3d26b09a7bacc6619dc0ae37f09838a4979)
- Score Boost: Fans call FanToken.approveForBoost(ReputationManagerAddress, tokenAmount) to authorize score updates; 1 FanToken = 1 influence point
- Tier-Specific Benefits: Discounts on FanToken usage and NFT airdrops (see Section 3)

## 3. Influence Tier Calculation Rules

| Tier   | Score Threshold | Core Benefits                                                |
| ------ | --------------- | ------------------------------------------------------------ |
| Bronze | 0 – 99          | Basic NFT brand identity; no FanToken discounts or airdrop permissions |
| Silver | 100 – 499       | Eligible for platform recommendation; 5% discount on FanToken-driven score boosts |
| Gold   | ≥ 500           | Eligible for fan NFT airdrops (via InfluencerNFT.airdropNFT); 15% discount on FanToken usage; priority oracle verification for score updates |

- Verification: Check a creator’s tier via InfluencerNFT.getTierByCreator(address creator) (queries ReputationManager for the latest score and returns the tier)