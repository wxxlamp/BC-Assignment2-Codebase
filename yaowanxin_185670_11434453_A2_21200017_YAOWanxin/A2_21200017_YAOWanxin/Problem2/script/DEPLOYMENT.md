# Deployment Guide

This guide explains how to deploy the Influencer Reputation Platform contracts.

## Deployment Order

The contracts must be deployed in the following order:

1. **ReputationManager** - Manages influence scores and tier calculations
2. **InfluencerNFT** - Requires ReputationManager address
3. **FanToken** - Independent ERC-20 token

## Scripts

### Deploy.s.sol
Main deployment script for testnet/mainnet deployment.

**Requirements:**
- Set `PRIVATE_KEY` environment variable with your deployer private key
- Ensure deployer account has sufficient ETH for gas fees

**Usage:**

```bash
# Deploy to Sepolia testnet
forge script script/Deploy.s.sol \
  --rpc-url https://sepolia.infura.io/v3/YOUR_INFURA_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key YOUR_ETHERSCAN_KEY

# Deploy to Goerli testnet
forge script script/Deploy.s.sol \
  --rpc-url https://goerli.infura.io/v3/YOUR_INFURA_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key YOUR_ETHERSCAN_KEY

# Deploy to local node
forge script script/Deploy.s.sol \
  --rpc-url http://localhost:8545 \
  --broadcast
```

### DeployLocal.s.sol
Simplified deployment script for local testing (no environment variables required).

**Usage:**

```bash
# Start local Anvil node (in separate terminal)
anvil

# Deploy to local node
forge script script/DeployLocal.s.sol \
  --rpc-url http://localhost:8545 \
  --broadcast
```

## Deployment Configuration

### ReputationManager
- **Default Thresholds:**
  - Bronze: 100
  - Silver: 500
  - Gold: 1000
- **Roles:** Deployer receives both `DEFAULT_ADMIN_ROLE` and `OPERATOR_ROLE`

### InfluencerNFT
- **Name:** "InfluencerNFT"
- **Symbol:** "INFT"
- **ReputationManager:** Set during deployment

### FanToken
- **Name:** "FanToken"
- **Symbol:** "FAN"
- **Initial Supply:** 1,000,000 tokens (with 18 decimals)
- **Owner:** Deployer address

## Post-Deployment Steps

After deployment, you may want to:

1. **Grant Additional Operator Roles** (if needed):
   ```solidity
   reputationManager.grantRole(OPERATOR_ROLE, operatorAddress);
   ```

2. **Test Basic Functionality:**
   - Register a creator with InfluencerNFT
   - Update scores with ReputationManager
   - Query tiers and scores
   - Transfer FanTokens

3. **Verify Contracts on Etherscan:**
   - Use the `--verify` flag during deployment, or
   - Manually verify using `forge verify-contract`

## Environment Variables

Create a `.env` file in the project root:

```bash
# Deployer private key (without 0x prefix)
PRIVATE_KEY=your_private_key_here

# RPC URLs
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY
GOERLI_RPC_URL=https://goerli.infura.io/v3/YOUR_INFURA_KEY

# Etherscan API key for contract verification
ETHERSCAN_API_KEY=your_etherscan_api_key
```

Load environment variables:
```bash
source .env
```

## Deployment Output

The deployment script outputs:
- Contract addresses
- Transaction hashes (in broadcast folder)
- Configuration details (thresholds, roles, balances)
- Verification status

Deployment artifacts are saved in:
- `broadcast/Deploy.s.sol/` - Deployment transactions and receipts
- `out/` - Compiled contract artifacts

## Troubleshooting

**Issue:** "PRIVATE_KEY not found"
- **Solution:** Set the `PRIVATE_KEY` environment variable or use `DeployLocal.s.sol`

**Issue:** "Insufficient funds for gas"
- **Solution:** Ensure deployer account has enough ETH

**Issue:** "Contract verification failed"
- **Solution:** Manually verify using `forge verify-contract` with the deployed address

**Issue:** "ReputationManager address is zero"
- **Solution:** Ensure ReputationManager deploys successfully before InfluencerNFT

## Security Notes

- **Never commit private keys** to version control
- Use `.env` files and add them to `.gitignore`
- For production deployments, use hardware wallets or secure key management
- Verify all contract addresses after deployment
- Test thoroughly on testnet before mainnet deployment
