#!/bin/bash
# Demo script to showcase the visualization workflow
# This script extracts events and generates visualizations in one go

set -e  # Exit on error

echo "=========================================="
echo "Influence Growth Visualization Demo"
echo "=========================================="
echo ""

# Check if Python is available
if ! command -v python3 &> /dev/null; then
    echo "ERROR: Python 3 is not installed"
    exit 1
fi

# Check if required packages are installed
echo "Checking Python dependencies..."
python3 -c "import web3, pandas, matplotlib" 2>/dev/null || {
    echo "Installing required Python packages..."
    pip install -r scripts/requirements.txt
}

echo ""
echo "Step 1: Extracting event data from blockchain..."
echo "----------------------------------------"
python3 scripts/extract_events.py

if [ $? -ne 0 ]; then
    echo ""
    echo "ERROR: Event extraction failed"
    echo "Please ensure:"
    echo "  1. Blockchain node is running (e.g., anvil)"
    echo "  2. Contracts are deployed"
    echo "  3. REPUTATION_MANAGER_ADDRESS is set or deployment artifacts exist"
    exit 1
fi

echo ""
echo "Step 2: Generating visualizations..."
echo "----------------------------------------"
python3 scripts/visualize_growth.py

if [ $? -ne 0 ]; then
    echo ""
    echo "ERROR: Visualization generation failed"
    exit 1
fi

echo ""
echo "=========================================="
echo "Demo Complete!"
echo "=========================================="
echo ""
echo "Generated files:"
echo "  - data/influence_updates.csv"
echo "  - data/tier_changes.csv"
echo "  - visualizations/*.png"
echo ""
echo "Open the visualizations/ directory to view the charts!"
