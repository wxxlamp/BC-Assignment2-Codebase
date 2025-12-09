Business Logic Overview
The platform lets each creator register exactly one on-chain profile by calling registerCreator in InfluencerNFT. This mints a unique ERC-721 NFT that represents the creator's identity and reputation. The NFT stores basic metadata (name, category, avatar URI) and the current influence score and tier. The avatar URI points to an IPFS-hosted metadata JSON file that can include richer off-chain information.

Influence scores are maintained by the ReputationManager contract. Creator scores are stored in a mapping mapping(address => uint256) public scores. Only the contract owner or approved oracle addresses can call increaseScore or decreaseScore, which simulates verified interactions such as likes, shares, donations or sales collected off-chain. Each time the score changes, ReputationManager calls InfluencerNFT.updateInfluence, which updates the on-chain profile and emits an InfluenceUpdated event. This event log creates an immutable reputation history that can be indexed by off-chain dashboards or analytics tools.

Tier Computation
Tiers are derived automatically from the creator's influence score using the following thresholds (defined in _calculateTier inside InfluencerNFT):

- None: score = 0
- Bronze: 1-299 points
- Silver: 300-999 points
- Gold: >= 1000 points

When the score changes, the contract computes the new tier and stores it in the profile struct, then emits an InfluenceUpdated(creator, newScore, tierString) event. Front-end applications can read getProfile(tokenId) or listen to events to display dynamic badges and gamified progress bars.

Fan Token Integration (Bonus)
The optional FanToken contract is a basic ERC-20 token called FAN. Fans can call boostInfluence(creator, amount) which transfers amount FAN from the fan to the token contract and calls ReputationManager.boostFromToken. This increases the creator's score by the same amount and triggers tier recalculation. This models a fan spending mechanism where highly engaged fans can help their favourite creators climb tiers and unlock perks or airdrops handled off-chain.


