# Smart Contract Addresses - NFT Influencer Platform

**Author:** Du Jun Rong  
**Date:** November 1, 2025  
**Network:** Ethereum Sepolia Testnet  
**Chain ID:** 11155111

---

## 📝 Deployed Contract Addresses

### 1. FanToken (ERC-20)

**Contract Address:**
```
0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9
```

**Etherscan Link:**  
https://sepolia.etherscan.io/address/0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9

**Description:**  
ERC-20 utility token that fans use to boost creator influence scores. Tokens are burned when spent to boost creators.

**Key Features:**
- Initial Supply: 1,000,000 FAN tokens
- Burnable mechanism
- Authorization system for ReputationManager
- Mintable by owner

---

### 2. InfluencerNFT (ERC-721)

**Contract Address:**
```
0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144
```

**Etherscan Link:**  
https://sepolia.etherscan.io/address/0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144

**Description:**  
ERC-721 NFT representing creator profiles with dynamic influence scores and automatic tier progression system.

**Key Features:**
- Soulbound NFTs (non-transferable)
- Dynamic metadata with influence scores
- 5-tier system: Bronze → Silver → Gold → Platinum → Diamond
- Stores creator name, category, and metadata URI

**Tier Thresholds:**
- Bronze: 0 points
- Silver: 1,000 points
- Gold: 5,000 points
- Platinum: 10,000 points
- Diamond: 50,000 points

---

### 3. ReputationManager

**Contract Address:**
```
0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D
```

**Etherscan Link:**  
https://sepolia.etherscan.io/address/0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D

**Description:**  
Central reputation management contract that handles all interactions, score calculations, and tier updates.

**Key Features:**
- Processes likes, shares, comments, donations
- Integrates with FanToken for boosts
- Anti-spam cooldown mechanism (1 minute)
- Batch update functionality
- Comprehensive event logging

**Points System:**
- Like: 1 point
- Share: 5 points
- Comment: 3 points
- ETH Donation: 10 points per Wei
- FAN Token Boost: 2 points per token

---

## 📊 Quick Reference Table

| Contract | Type | Address |
|----------|------|---------|
| **FanToken** | ERC-20 | `0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9` |
| **InfluencerNFT** | ERC-721 | `0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144` |
| **ReputationManager** | Custom | `0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D` |

---

## 🔗 Direct Etherscan Links

### View Contracts
- [FanToken on Etherscan](https://sepolia.etherscan.io/address/0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9)
- [InfluencerNFT on Etherscan](https://sepolia.etherscan.io/address/0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144)
- [ReputationManager on Etherscan](https://sepolia.etherscan.io/address/0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D)

### Interact with Contracts
- [FanToken - Write Contract](https://sepolia.etherscan.io/address/0x578A98F9c5D77A369Da6609E5ef9aCB0EeBEE4E9#writeContract)
- [InfluencerNFT - Write Contract](https://sepolia.etherscan.io/address/0x0738f2C602BC1d9a8E9073f3BF1F97122d0b2144#writeContract)
- [ReputationManager - Write Contract](https://sepolia.etherscan.io/address/0x89040184f02CBb106Fc4d1507E4E5dE9cb9A059D#writeContract)

---

## 🌐 Network Information

**Network Details:**
- Network Name: Sepolia Testnet
- Chain ID: 11155111
- Currency Symbol: ETH
- Block Explorer: https://sepolia.etherscan.io/

**Deployer Information:**
- Deployer Address: `0x293B38d10A34eE4CDf1933DEe4F648525aBCa45E`
- View Deployer: https://sepolia.etherscan.io/address/0x293B38d10A34eE4CDf1933DEe4F648525aBCa45E

