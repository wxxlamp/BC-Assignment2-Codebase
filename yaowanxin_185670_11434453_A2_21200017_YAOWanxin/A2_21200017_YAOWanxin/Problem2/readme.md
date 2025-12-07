# Influencer Reputation Platform

A blockchain-based reputation system for content creators.

## Overview

This project implements a platform where creators can build reputation through NFTs and influence scores. The system includes tier progression (Newbie → Bronze → Silver → Gold) based on activity.

## Components

- **ReputationManager**: Manages influence scores and tier calculations
- **InfluencerNFT**: ERC-721 tokens for creator identities  
- **FanToken**: ERC-20 token for platform economy
- **Visualization Tools**: Python scripts for data analysis

## Setup

### Prerequisites

- Foundry
- Python 3.8+

### Installation

```bash
forge install
pip install -r scripts/requirements.txt
```

### Build and Test

```bash
forge build
forge test
```

### Local Deployment

```bash
# Start local node
anvil

# Deploy (in another terminal)
forge script script/DeployLocal.s.sol --rpc-url http://127.0.0.1:8545 --broadcast
```

## Visualization

Generate sample data and visualizations:

```bash
python3 scripts/generate_sample_data.py
python3 scripts/visualize_growth.py
```

Extract from blockchain:

```bash
export REPUTATION_MANAGER_ADDRESS="0xYourAddress"
python3 scripts/extract_events.py
python3 scripts/visualize_growth.py
```

## Project Structure

```
├── src/                    # Smart contracts
├── test/                   # Tests
├── script/                 # Deployment scripts
├── scripts/                # Python tools
└── metadata/               # NFT metadata
```
