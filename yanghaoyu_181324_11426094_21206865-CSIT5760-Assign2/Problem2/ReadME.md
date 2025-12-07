# Influencer Reputation Platform Business Logic
## 1. Core Mechanism
- **Creator Registration**: Creators mint a unique ERC-721 NFT (InfluencerIdentity) to set up their profile, storing name, category, and IPFS avatar URI.
- **Influence Score Calculation**: Scores increase by 1 point per verified social interaction (like/share) or 10 points per 1 FanToken (IFT) spent by fans.
- **Tier System**:
  - Bronze: 0 ≤ Score < 1000
  - Silver: 1000 ≤ Score < 5000
  - Gold: Score ≥ 5000
- **Reputation Log**: All score updates are recorded on-chain via `InfluenceUpdated` events, enabling external analytics.

## 2. Key Rules
- One creator can only mint one identity NFT (unique profile).
- Score updates are restricted to authorized oracles (to prevent fake interactions).
- Fans can spend IFT to boost creators' scores (1 IFT = 10 points) or claim NFT airdrops from Gold-tier creators.
- Large metadata (e.g., high-res avatars) is stored on IPFS to minimize on-chain gas costs.