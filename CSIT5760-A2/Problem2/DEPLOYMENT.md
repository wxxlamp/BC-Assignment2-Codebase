# Deploying to Testnet

This guide outlines the steps to deploy the InfluencerNFT contracts to an Ethereum testnet using Foundry.

## Prerequisites

- Install Foundry (forge, cast, anvil, chisel). See [Foundry documentation](https://book.getfoundry.sh/getting-started/installation).
- Obtain a private key for an account with testnet ETH.
- Choose a testnet (e.g., Sepolia) and get its RPC URL from providers like Infura, Alchemy, or official endpoints.

## Setup

1. Set environment variables in your terminal or `.env` file:

```bash
export RPC_URL=https://eth-sepolia.g.alchemy.com/v2/demo
export PRIVATE_KEY=<your testnet private key>
export ETHERSCAN_API_KEY=<your etherscan api key>
```

2. Ensure your account has sufficient testnet ETH for deployment. Get testnet ETH from faucets like [Sepolia Faucet](https://sepoliafaucet.com/).

## Deployment

Run the deployment script:

```bash
forge script ./scripts/Deploy.s.sol \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  --broadcast --verify
```

- `--broadcast`: Sends transactions to the network.
- `--verify`: Automatically verifies the contract on Etherscan (requires ETHERSCAN_API_KEY).

The script will output the deployed contract addresses for InfluencerNFT and ReputationManager.

# Security Considerations

Expose your private key in the env is **BAD PRACTICE**. Consider using secure vaults or secret management tools for production deployments.
