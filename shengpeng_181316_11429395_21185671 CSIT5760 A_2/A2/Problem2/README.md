# Assignment 2 – Problem 2

**NFT-Based Influencer Reputation System**

## 📁 Project Structure

```
A2/Problem2/
├── src/
│   ├── InfluencerNFT.sol
│   ├── ReputationManager.sol
│   └── FanToken.sol
│
├── metadata/
│   ├── alice.json
│   ├── alice.png
│   ├── bob.json
│   ├── bob.png
│   ├── carol.json
│   └── carol.png
│
├── A2Problem2_Report.pdf
├── InfluencerReputation_BusinessLogic.pdf
└── README.md
```

------

## 📄 File Descriptions

### `src/`

- **InfluencerNFT.sol**
   ERC-721 contract. Each creator is represented by a profile NFT with metadata stored on IPFS.
- **ReputationManager.sol**
   Stores influence scores in `mapping(address => uint)` and calculates the tier (Bronze / Silver / Gold). Emits `InfluenceUpdated` events.
- **FanToken.sol**
   ERC-20 token (bonus). Allows users to boost a creator’s influence by spending tokens.

------

### `metadata/`

Contains NFT metadata and images stored on IPFS.

- **alice.json / bob.json / carol.json**
   Profile metadata used for NFT minting (contains name, category, image URI, tier).
- **alice.png / bob.png / carol.png**
   Avatar images referenced in corresponding JSON files.

------

### `A2Problem2_Report.pdf`

Main project report:

- System design
- Smart contract architecture
- Deployment details (Sepolia)
- IPFS metadata usage
- Matplotlib influence growth visualization

------

### `InfluencerReputation_BusinessLogic.pdf`

Short document explaining:

- Business logic
- Influence score calculation
- Tier rules (Bronze / Silver / Gold)

------

## Network

All contracts are deployed on **Sepolia Testnet**.

| Contract          | Address                                      |
| ----------------- | -------------------------------------------- |
| InfluencerNFT     | `0x7aF905d028A50ad6f654275dFE7c891fe9388B83` |
| ReputationManager | `0x5Ff7699235fd42D1114322441bD98Ed37929db1e` |
| FanToken          | `0x890183cf8a4b19c6Cf31Bb6f7FA3Bc82a7315092` |

------

