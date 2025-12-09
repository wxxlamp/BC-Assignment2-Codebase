# Sepolia Testnet Deployment - NFT Influencer Platform

**Deployment Date:** November 1, 2025  
**Author:** Du Jun Rong  
**Network:** Ethereum Sepolia Testnet  
**Chain ID:** 11155111  
**Deployer Address:** `0x293B38d10A34eE4CDf1933DEe4F648525aBCa45E`

---

## 📝 Deployed Contract Addresses

### 1. FanToken (ERC-20)
**Contract Address:** `0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9`

**Etherscan Link:**  
🔗 https://sepolia.etherscan.io/address/0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9

**Features:**
- Standard ERC-20 token
- Initial supply: 1,000,000 FAN tokens
- Burnable mechanism for influence boosts
- Authorization system for ReputationManager

---

### 2. InfluencerNFT (ERC-721)
**Contract Address:** `0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144`

**Etherscan Link:**  
🔗 https://sepolia.etherscan.io/address/0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144

**Features:**
- Soulbound creator profile NFTs
- Dynamic metadata with influence scores
- Automatic tier calculation (Bronze → Silver → Gold → Platinum → Diamond)
- Event logging for all reputation changes

---

### 3. ReputationManager
**Contract Address:** `0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D`

**Etherscan Link:**  
🔗 https://sepolia.etherscan.io/address/0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D

**Features:**
- Central reputation logic hub
- Multiple interaction types (like, share, comment, donate, boost)
- Anti-spam cooldown mechanism (1 minute)
- Batch update functionality
- Integration with FanToken economy

---

## 🎯 System Configuration

### Tier Thresholds

| Tier     | Minimum Score | Description |
|----------|--------------|-------------|
| Bronze   | 0            | Starting tier for all creators |
| Silver   | 1,000        | Active creators with growing influence |
| Gold     | 5,000        | Established creators with strong engagement |
| Platinum | 10,000       | Top-tier influencers |
| Diamond  | 50,000       | Elite creators with massive influence |

### Points System

| Action           | Points Awarded          |
|------------------|------------------------|
| Like             | 1 point                |
| Share            | 5 points               |
| Comment          | 3 points               |
| ETH Donation     | 10 points per Wei      |
| FAN Token Boost  | 2 points per token     |

---

## 🔗 Quick Links

### View on Etherscan

**All Contracts:**
- FanToken: https://sepolia.etherscan.io/address/0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9
- InfluencerNFT: https://sepolia.etherscan.io/address/0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144
- ReputationManager: https://sepolia.etherscan.io/address/0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D

**Deployer Account:**
- https://sepolia.etherscan.io/address/0x293B38d10A34eE4CDf1933DEe4F648525aBCa45E

---

## 💡 How to Interact with the Contracts

### Using Etherscan (No Code Required)

1. **Visit the contract page** on Etherscan
2. Click the **"Contract"** tab
3. Click **"Write Contract"** to send transactions
4. Click **"Read Contract"** to query data
5. Connect your MetaMask wallet

### Example: Register as a Creator

1. Go to InfluencerNFT contract: https://sepolia.etherscan.io/address/0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144#writeContract
2. Connect MetaMask (switch to Sepolia network)
3. Find function `registerCreator`
4. Fill in:
   - `name`: Your creator name (e.g., "CryptoGuru")
   - `category`: Your category (e.g., "Blockchain")
   - `metadataURI`: IPFS URI (e.g., "ipfs://QmExample/metadata.json")
5. Click "Write" and confirm transaction

### Example: Like a Creator's Content

1. Go to ReputationManager contract: https://sepolia.etherscan.io/address/0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D#writeContract
2. Connect MetaMask
3. Find function `likeContent`
4. Fill in:
   - `creator`: Creator's address (e.g., "0x...")
5. Click "Write" and confirm transaction

### Example: Donate to a Creator

1. Go to ReputationManager contract (Write Contract tab)
2. Find function `donateToCreator`
3. Fill in:
   - `payableAmount`: Amount in ETH (e.g., 0.001)
   - `creator`: Creator's address
4. Click "Write" and confirm transaction

---

## 🧪 Testing with Hardhat Scripts

### Register Test Creators

```bash
cd /home/ubuntu/nft-influencer-platform
pnpm exec hardhat run scripts/generate-test-data.js --network sepolia
```

### Check Creator Profile

```javascript
// In Hardhat console
const influencerNFT = await ethers.getContractAt(
  "InfluencerNFT",
  "0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144"
);

const profile = await influencerNFT.creatorProfiles("CREATOR_ADDRESS");
console.log("Name:", profile.name);
console.log("Score:", profile.influenceScore.toString());
console.log("Tier:", profile.currentTier);
```

---

## 📊 Deployment Statistics

**Total Gas Used:** ~3,500,000 gas  
**Deployment Cost:** ~0.01 ETH (on Sepolia testnet)  
**Contracts Deployed:** 3  
**Total Lines of Solidity Code:** 540+  

---

## 🔒 Security Features

✅ **OpenZeppelin Contracts** - Industry-standard security  
✅ **Access Control** - Ownable pattern for admin functions  
✅ **Reentrancy Protection** - ReentrancyGuard on donation functions  
✅ **Soulbound NFTs** - Profile NFTs cannot be transferred  
✅ **Authorization System** - Multi-level permission structure  

---

## 📈 Next Steps

### 1. Verify Contracts on Etherscan (Recommended)

This allows users to read the source code directly on Etherscan.

**Get Etherscan API Key:**
1. Visit https://etherscan.io/
2. Register and create API key
3. Add to `.env` file

**Verify Commands:**
```bash
# Verify FanToken
pnpm exec hardhat verify --network sepolia \
  0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9 \
  1000000

# Verify InfluencerNFT
pnpm exec hardhat verify --network sepolia \
  0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144

# Verify ReputationManager
pnpm exec hardhat verify --network sepolia \
  0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D \
  0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144 \
  0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9
```

### 2. Create Test Data

Register some test creators and simulate interactions to demonstrate the platform functionality.

### 3. Build Frontend Interface

Create a web interface to interact with the contracts:
- Creator registration page
- Influence dashboard
- Donation interface
- Token boost functionality

### 4. Monitor Events

Use Etherscan or The Graph to monitor contract events:
- CreatorRegistered
- InfluenceUpdated
- TierUpgraded
- DonationReceived

---

## 🎓 Educational Value

This deployment demonstrates:

✅ **ERC-721 NFT Implementation** - Dynamic metadata and soulbound tokens  
✅ **ERC-20 Token Economy** - Utility tokens for platform engagement  
✅ **Smart Contract Interaction** - Multiple contracts working together  
✅ **Event-Driven Architecture** - Comprehensive logging for analytics  
✅ **Access Control Patterns** - Secure authorization mechanisms  
✅ **Gas Optimization** - Efficient storage and batch operations  

---

## 📞 Support

**Etherscan Support:** https://etherscan.io/contactus  
**Sepolia Faucets:** https://sepoliafaucet.com/  
**Hardhat Documentation:** https://hardhat.org/docs  

---

## 📜 License

MIT License - See LICENSE file for details

---

**Deployed by:** Manus AI  
**Date:** November 30, 2025  
**Network:** Ethereum Sepolia Testnet
