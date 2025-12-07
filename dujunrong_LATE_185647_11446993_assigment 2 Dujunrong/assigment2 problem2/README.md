# NFT-Based Influencer Reputation Platform

**Author:** Du Jun Rong

**A decentralized platform for measuring and rewarding digital influence using blockchain technology.**

## Overview

This project implements a comprehensive blockchain-based reputation system for content creators in the Web3 era. The platform leverages ERC-721 NFTs to represent creator identities, dynamic influence scoring to measure engagement, and an optional ERC-20 token economy to enable direct fan-to-creator support.

The system is designed to provide:

- **Transparent Reputation**: All influence metrics are stored on-chain and publicly verifiable
- **Dynamic NFT Metadata**: Creator profiles update in real-time as their influence grows
- **Gamified Engagement**: A tier system (Bronze → Silver → Gold → Platinum → Diamond) motivates creators
- **Immutable History**: Every reputation event is logged permanently via blockchain events
- **Token Economy**: Fans can use FAN tokens to directly boost their favorite creators

## Project Structure

```
nft-influencer-platform/
├── contracts/              # Solidity smart contracts
│   ├── InfluencerNFT.sol   # ERC-721 creator profile NFTs
│   ├── ReputationManager.sol # Reputation logic and scoring
│   └── FanToken.sol        # ERC-20 utility token
├── scripts/                # Deployment and testing scripts
│   ├── deploy.js           # Main deployment script
│   ├── generate-test-data.js # Test data generation
│   └── visualize_influence.py # Data visualization
├── metadata/               # Sample NFT metadata JSON files
├── data/                   # CSV logs and visualizations
├── docs/                   # Documentation
│   └── business-logic.md   # Detailed business logic documentation
├── hardhat.config.js       # Hardhat configuration
├── deployment-info.json    # Deployment addresses and info
└── README.md              # This file
```

## Smart Contracts

### 1. InfluencerNFT.sol (ERC-721)

The core NFT contract representing creator identities. Key features:

- **Soulbound NFTs**: Profile NFTs cannot be transferred, ensuring identity integrity
- **Dynamic Metadata**: Stores creator name, category, influence score, and tier
- **Tier System**: Automatically calculates and updates tier based on score thresholds
- **Access Control**: Only authorized managers (ReputationManager) can update scores

**Tier Thresholds:**

| Tier     | Minimum Score |
|----------|--------------|
| Bronze   | 0            |
| Silver   | 1,000        |
| Gold     | 5,000        |
| Platinum | 10,000       |
| Diamond  | 50,000       |

### 2. ReputationManager.sol

The central logic hub for all reputation-related operations. Key features:

- **Interaction Processing**: Handles likes, shares, comments, donations
- **Score Calculation**: Awards points based on interaction type
- **Token Integration**: Processes FAN token boosts
- **Anti-Spam**: 1-minute cooldown per user per creator for basic interactions
- **Batch Updates**: Admin function for syncing off-chain data

**Points System:**

| Action           | Points Awarded          |
|------------------|------------------------|
| Like             | 1 point                |
| Share            | 5 points               |
| Comment          | 3 points               |
| ETH Donation     | 10 points per Wei      |
| FAN Token Boost  | 2 points per token     |

### 3. FanToken.sol (ERC-20)

An optional utility token for the platform economy. Key features:

- **Standard ERC-20**: Fully compatible with existing wallets and exchanges
- **Burnable**: Tokens are burned when used to boost creators
- **Access Control**: Only authorized contracts can spend tokens on behalf of users
- **Mintable**: Owner can mint new tokens for rewards and airdrops

## Deployment

### Prerequisites

- Node.js v22+
- pnpm package manager
- Hardhat development environment

### Installation

```bash
# Install dependencies
pnpm install

# Compile contracts
pnpm exec hardhat compile
```

### Deploy to Local Network

```bash
# Deploy all contracts
pnpm exec hardhat run scripts/deploy.js --network hardhat
```

### Deploy to Testnet (Sepolia)

```bash
# Set environment variables
export SEPOLIA_RPC_URL="your_rpc_url"
export PRIVATE_KEY="your_private_key"
export ETHERSCAN_API_KEY="your_etherscan_key"

# Deploy
pnpm exec hardhat run scripts/deploy.js --network sepolia

# Verify contracts
pnpm exec hardhat verify --network sepolia <CONTRACT_ADDRESS>
```

## Deployment Information

The contracts have been deployed to the local Hardhat network with the following addresses:

- **FanToken**: `0x5FbDB2315678afecb367f032d93F642f64180aa3`
- **InfluencerNFT**: `0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512`
- **ReputationManager**: `0x9fE46736679d2D9a65F0992F2272dE9f3c7fa6e0`

See `deployment-info.json` for complete deployment details including configuration parameters.

## Usage Examples

### Register as a Creator

```javascript
const tx = await influencerNFT.registerCreator(
  "CreatorName",
  "Category",
  "ipfs://QmHash/metadata.json"
);
await tx.wait();
```

### Like a Creator's Content

```javascript
const tx = await reputationManager.likeContent(creatorAddress);
await tx.wait();
```

### Donate to a Creator

```javascript
const tx = await reputationManager.donateToCreator(creatorAddress, {
  value: ethers.parseEther("0.01")
});
await tx.wait();
```

### Boost with FAN Tokens

```javascript
// Approve tokens first
await fanToken.approve(reputationManagerAddress, amount);

// Boost creator
await reputationManager.boostWithTokens(creatorAddress, amount);
```

## Data Visualization

The platform includes Python scripts to visualize influence growth from CSV logs:

```bash
python3.11 scripts/visualize_influence.py
```

This generates three visualizations:

1. **Influence Growth Over Time**: Line chart showing score progression
2. **Creator Comparison**: Bar chart comparing final scores
3. **Tier Progression**: Step chart showing tier upgrades

## Events

The contracts emit comprehensive events for analytics and dashboards:

- `CreatorRegistered(address creator, uint256 tokenId, ...)`
- `InfluenceUpdated(address creator, uint256 newScore, string tier)`
- `TierUpgraded(address creator, string oldTier, string newTier, ...)`
- `ContentLiked(address fan, address creator, uint256 points)`
- `ContentShared(address fan, address creator, uint256 points)`
- `DonationReceived(address fan, address creator, uint256 amount, ...)`
- `InfluenceBoosted(address fan, address creator, uint256 tokens, ...)`

## Security Considerations

- **Access Control**: OpenZeppelin's `Ownable` for admin functions
- **Reentrancy Protection**: `ReentrancyGuard` on donation functions
- **Soulbound NFTs**: Profile NFTs cannot be transferred
- **Authorization System**: Only approved contracts can update scores
- **Input Validation**: All functions validate inputs and check existence

## Gas Optimization

- **Batch Operations**: `batchUpdateScores` for efficient off-chain sync
- **Minimal Storage**: Large metadata stored off-chain via IPFS
- **Optimized Compiler**: Solidity 0.8.20 with optimizer enabled (200 runs)
- **Event-Driven**: Heavy use of events instead of on-chain storage

## Future Enhancements

- Integration with real social media platforms via oracles
- NFT marketplace for creator profile trading (if made transferable)
- Governance system for platform parameters
- Cross-chain deployment for multi-chain reputation
- Advanced analytics dashboard
- Mobile app integration

## Testing

```bash
# Run tests (to be implemented)
pnpm exec hardhat test

# Check coverage
pnpm exec hardhat coverage
```

## License

MIT License - see LICENSE file for details

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

## Contact

For questions or support, please open an issue on GitHub.

---

**Built with:**
- Solidity 0.8.20
- OpenZeppelin Contracts v5.4.0
- Hardhat v2.27.1
- Ethers.js v6.15.0
