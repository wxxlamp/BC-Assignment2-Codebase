# Visualization Scripts

Python scripts for extracting and visualizing creator influence data.

## Scripts

- **extract_events.py** - Extract event data from blockchain to CSV
- **visualize_growth.py** - Generate charts from CSV data

## Setup

```bash
pip install -r requirements.txt
```

## Usage

### Extract Events

```bash
python scripts/extract_events.py
```

Environment variables:
- `RPC_URL` - RPC endpoint (default: http://127.0.0.1:8545)
- `REPUTATION_MANAGER_ADDRESS` - Contract address
- `START_BLOCK` - Starting block (default: 0)
- `END_BLOCK` - Ending block (default: latest)

Output: Creates `data/` directory with CSV files

### Generate Visualizations

```bash
python scripts/visualize_growth.py
```

Output: Creates `visualizations/` directory with charts

## Example

```bash
# Local development
anvil
forge script script/DeployLocal.s.sol --rpc-url http://127.0.0.1:8545 --broadcast
python scripts/extract_events.py
python scripts/visualize_growth.py
```
