#!/bin/bash

# Smart Contract Testing Automation Pipeline
# This script runs all tests, generates coverage, and performs static analysis

set -e  # Exit on any error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Create reports directory if it doesn't exist
mkdir -p reports/slither

# Start pipeline
echo ""
print_status "=========================================="
print_status "Smart Contract Testing Automation Pipeline"
print_status "=========================================="
echo ""

# Step 1: Compile contracts
print_status "Step 1/5: Compiling contracts..."
if npx hardhat compile; then
    print_success "Contracts compiled successfully"
else
    print_error "Contract compilation failed"
    exit 1
fi
echo ""

# Step 2: Run unit tests
print_status "Step 2/5: Running unit tests..."
if npx hardhat test test/unit/*.js; then
    print_success "All unit tests passed"
else
    print_error "Unit tests failed"
    exit 1
fi
echo ""

# Step 3: Run integration tests
print_status "Step 3/5: Running integration tests..."
if npx hardhat test test/integration/*.js; then
    print_success "All integration tests passed"
else
    print_error "Integration tests failed"
    exit 1
fi
echo ""

# Step 4: Generate coverage report
print_status "Step 4/5: Generating coverage report..."
if npx hardhat coverage; then
    print_success "Coverage report generated"
    
    # Check if coverage meets minimum threshold (50%)
    if [ -f "coverage.json" ]; then
        print_status "Checking coverage threshold..."
        # Note: This is a simple check. For production, use a proper coverage parser
        print_warning "Manual verification required: Ensure line coverage exceeds 50%"
    fi
else
    print_error "Coverage report generation failed"
    exit 1
fi
echo ""

# Step 5: Run Slither static analysis
print_status "Step 5/5: Running Slither static analysis..."
if command_exists slither; then
    print_status "Running Slither on all contracts..."
    
    # Run Slither on each contract and save output
    contracts=("SupplyChainTracker" "EnergyCreditTrading" "TreasuryManagement" "MultiSigEscrow")
    
    for contract in "${contracts[@]}"; do
        print_status "Analyzing $contract..."
        if slither contracts/${contract}.sol --print human-summary > reports/slither/${contract}.txt 2>&1; then
            print_success "$contract analysis complete"
        else
            # Slither may return non-zero even with warnings, so we don't exit
            print_warning "$contract analysis completed with findings (see reports/slither/${contract}.txt)"
        fi
    done
    
    # Run comprehensive analysis on all contracts
    print_status "Running comprehensive analysis..."
    if slither . > reports/slither/all-contracts.txt 2>&1; then
        print_success "Comprehensive analysis complete"
    else
        print_warning "Comprehensive analysis completed with findings (see reports/slither/all-contracts.txt)"
    fi
else
    print_warning "Slither not found. Skipping static analysis."
    print_warning "To install Slither: pip3 install slither-analyzer"
fi
echo ""

# Final summary
print_status "=========================================="
print_success "Pipeline completed successfully!"
print_status "=========================================="
echo ""
print_status "Summary:"
print_status "  ✓ Contracts compiled"
print_status "  ✓ Unit tests passed"
print_status "  ✓ Integration tests passed"
print_status "  ✓ Coverage report generated (see coverage/ directory)"
if command_exists slither; then
    print_status "  ✓ Static analysis completed (see reports/slither/ directory)"
else
    print_status "  ⚠ Static analysis skipped (Slither not installed)"
fi
echo ""
print_status "Next steps:"
print_status "  1. Review coverage report: open coverage/index.html"
print_status "  2. Review Slither findings: check reports/slither/"
print_status "  3. Address any vulnerabilities found"
print_status "  4. Deploy to testnet when ready"
echo ""
