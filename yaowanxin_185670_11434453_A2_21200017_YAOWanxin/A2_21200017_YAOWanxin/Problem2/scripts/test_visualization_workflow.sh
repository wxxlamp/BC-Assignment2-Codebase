#!/bin/bash
# Integration test for the visualization workflow
# This script demonstrates the complete process from contract deployment to visualization

set -e

echo "=========================================="
echo "Visualization Workflow Integration Test"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo -e "${BLUE}Checking prerequisites...${NC}"

if ! command -v forge &> /dev/null; then
    echo "ERROR: Foundry (forge) is not installed"
    echo "Install from: https://book.getfoundry.sh/getting-started/installation"
    exit 1
fi

if ! command -v python3 &> /dev/null; then
    echo "ERROR: Python 3 is not installed"
    exit 1
fi

echo -e "${GREEN}✓ Prerequisites satisfied${NC}"
echo ""

# Check if Anvil is running
echo -e "${BLUE}Checking for local blockchain...${NC}"
if ! curl -s -X POST http://127.0.0.1:8545 \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' > /dev/null 2>&1; then
    echo -e "${YELLOW}WARNING: Anvil is not running${NC}"
    echo "Please start Anvil in another terminal:"
    echo "  anvil"
    echo ""
    echo "Then run this script again."
    exit 1
fi
echo -e "${GREEN}✓ Local blockchain is running${NC}"
echo ""

# Deploy contracts if not already deployed
echo -e "${BLUE}Step 1: Deploying contracts...${NC}"
if [ ! -d "broadcast/DeployLocal.s.sol" ]; then
    forge script script/DeployLocal.s.sol --rpc-url http://127.0.0.1:8545 --broadcast
    echo -e "${GREEN}✓ Contracts deployed${NC}"
else
    echo -e "${YELLOW}Contracts already deployed, skipping...${NC}"
fi
echo ""

# Generate some test activity
echo -e "${BLUE}Step 2: Generating test activity...${NC}"
echo "This would normally involve:"
echo "  - Registering creators"
echo "  - Updating influence scores"
echo "  - Triggering tier changes"
echo ""
echo -e "${YELLOW}For this demo, we'll use sample data instead${NC}"
echo ""

# Generate sample data
echo -e "${BLUE}Step 3: Generating sample event data...${NC}"
python3 scripts/generate_sample_data.py
echo ""

# Create visualizations
echo -e "${BLUE}Step 4: Creating visualizations...${NC}"
python3 scripts/visualize_growth.py
echo ""

# Summary
echo "=========================================="
echo -e "${GREEN}Integration Test Complete!${NC}"
echo "=========================================="
echo ""
echo "Generated files:"
echo "  📊 data/influence_updates.csv"
echo "  📊 data/tier_changes.csv"
echo "  📈 visualizations/overall_growth.png"
echo "  📈 visualizations/individual_creators.png"
echo "  📈 visualizations/score_distribution.png"
echo "  📈 visualizations/tier_progression.png"
echo "  📈 visualizations/activity_timeline.png"
echo ""
echo "Next steps:"
echo "  1. Open the visualizations/ directory to view charts"
echo "  2. Review the CSV files in data/ for raw event data"
echo "  3. Customize scripts in scripts/ for your needs"
echo ""
echo "To extract real blockchain data:"
echo "  export REPUTATION_MANAGER_ADDRESS=<your_address>"
echo "  python3 scripts/extract_events.py"
echo ""
