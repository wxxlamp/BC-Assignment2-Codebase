#!/bin/bash
# Example: Complete workflow from deployment to visualization
# This demonstrates how to use the visualization tools with real contract data

echo "=========================================="
echo "Complete Visualization Workflow Example"
echo "=========================================="
echo ""

# Step 1: Start Anvil (if not already running)
echo "Step 1: Ensure Anvil is running"
echo "Run in another terminal: anvil"
echo ""
read -p "Press Enter when Anvil is running..."

# Step 2: Deploy contracts
echo ""
echo "Step 2: Deploying contracts..."
forge script script/DeployLocal.s.sol --rpc-url http://127.0.0.1:8545 --broadcast

# Extract contract addresses from deployment
REPUTATION_MANAGER=$(jq -r '.transactions[] | select(.contractName == "ReputationManager") | .contractAddress' broadcast/DeployLocal.s.sol/31337/run-latest.json)
INFLUENCER_NFT=$(jq -r '.transactions[] | select(.contractName == "InfluencerNFT") | .contractAddress' broadcast/DeployLocal.s.sol/31337/run-latest.json)

echo ""
echo "Deployed contracts:"
echo "  ReputationManager: $REPUTATION_MANAGER"
echo "  InfluencerNFT: $INFLUENCER_NFT"

# Step 3: Generate test activity
echo ""
echo "Step 3: Generating test activity..."

# Get default Anvil accounts
ACCOUNT1="0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"
ACCOUNT2="0x70997970C51812dc3A010C7d01b50e0d17dc79C8"
ACCOUNT3="0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC"

PRIVATE_KEY1="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
PRIVATE_KEY2="0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d"
PRIVATE_KEY3="0x5de4111afa1a4b94908f83103eb1f1706367c2e68ca870fc3fb9a804cdab365a"

echo "Registering creators..."

# Register creator 1
cast send $INFLUENCER_NFT "registerCreator(string)" "ipfs://QmExample1" \
  --rpc-url http://127.0.0.1:8545 \
  --private-key $PRIVATE_KEY1

# Register creator 2
cast send $INFLUENCER_NFT "registerCreator(string)" "ipfs://QmExample2" \
  --rpc-url http://127.0.0.1:8545 \
  --private-key $PRIVATE_KEY2

# Register creator 3
cast send $INFLUENCER_NFT "registerCreator(string)" "ipfs://QmExample3" \
  --rpc-url http://127.0.0.1:8545 \
  --private-key $PRIVATE_KEY3

echo ""
echo "Updating influence scores..."

# Update scores multiple times to show growth
for i in {1..5}; do
  echo "  Update round $i..."
  
  # Update creator 1
  cast send $REPUTATION_MANAGER "updateScore(address,uint256)" $ACCOUNT1 50 \
    --rpc-url http://127.0.0.1:8545 \
    --private-key $PRIVATE_KEY1
  
  # Update creator 2
  cast send $REPUTATION_MANAGER "updateScore(address,uint256)" $ACCOUNT2 75 \
    --rpc-url http://127.0.0.1:8545 \
    --private-key $PRIVATE_KEY1
  
  # Update creator 3
  cast send $REPUTATION_MANAGER "updateScore(address,uint256)" $ACCOUNT3 100 \
    --rpc-url http://127.0.0.1:8545 \
    --private-key $PRIVATE_KEY1
  
  sleep 1
done

echo ""
echo "Final scores:"
cast call $REPUTATION_MANAGER "getScore(address)(uint256)" $ACCOUNT1 --rpc-url http://127.0.0.1:8545
cast call $REPUTATION_MANAGER "getScore(address)(uint256)" $ACCOUNT2 --rpc-url http://127.0.0.1:8545
cast call $REPUTATION_MANAGER "getScore(address)(uint256)" $ACCOUNT3 --rpc-url http://127.0.0.1:8545

# Step 4: Extract events
echo ""
echo "Step 4: Extracting events from blockchain..."
export REPUTATION_MANAGER_ADDRESS=$REPUTATION_MANAGER
python3 scripts/extract_events.py

# Step 5: Generate visualizations
echo ""
echo "Step 5: Generating visualizations..."
python3 scripts/visualize_growth.py

echo ""
echo "=========================================="
echo "Workflow Complete!"
echo "=========================================="
echo ""
echo "Check the following directories:"
echo "  - data/ for CSV files"
echo "  - visualizations/ for charts"
echo ""
