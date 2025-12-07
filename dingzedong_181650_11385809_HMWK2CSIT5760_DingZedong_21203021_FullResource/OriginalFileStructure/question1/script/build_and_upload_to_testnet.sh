#!/bin/bash


# Build the project
forge build --via-ir

# goto ..
cd ..

# Upload to Sepolia testnet
# Set your private key and RPC URL as environment variables
# Note: API should have a correct endpoint to the Sepolia testnet
export SEPOLIA_RPC_URL="https://sepolia.infura.io/v3/dc7866ccbe644c51945965f9b071c2d0"
export PRIVATE_KEY="85fed528be618e3c6e9690c71c3c92f76d35d43ab11c6762ea2646dd3f842748"
export ETHERSCAN_API_KEY="4FET85RVSE1637N2IQ131YCBVPVWBIIPTK"


# contract names
contracts=("SupplyChainTracking" "RenewableEnergyCredits" "DecentralizedTreasuryManagement" "ThreePartyEscrowSmartContract")

# loop through problem1.safe.sol to problem4.safe.sol and deploy each contract
forge script script/DeployAll.s.sol:DeployAll \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY


echo "All contracts deployed and verified on Sepolia testnet."