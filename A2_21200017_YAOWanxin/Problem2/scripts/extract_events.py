#!/usr/bin/env python3
"""
Event Data Extraction Script
Extracts InfluenceUpdated and TierChanged events from the ReputationManager contract
and exports them to CSV format for analysis and visualization.
"""

import json
import csv
from web3 import Web3
from datetime import datetime
import os
from pathlib import Path

# Configuration
RPC_URL = os.getenv('RPC_URL', 'http://127.0.0.1:8545')  # Default to local Anvil
REPUTATION_MANAGER_ADDRESS = os.getenv('REPUTATION_MANAGER_ADDRESS', '')
START_BLOCK = int(os.getenv('START_BLOCK', '0'))
END_BLOCK = os.getenv('END_BLOCK', 'latest')

# Event signatures
INFLUENCE_UPDATED_SIGNATURE = Web3.keccak(text="InfluenceUpdated(address,uint256,address,uint256)").hex()
TIER_CHANGED_SIGNATURE = Web3.keccak(text="TierChanged(address,string,string)").hex()


def load_contract_address():
    """Load contract address from deployment artifacts if not provided via env"""
    if REPUTATION_MANAGER_ADDRESS:
        return REPUTATION_MANAGER_ADDRESS
    
    # Try to load from broadcast directory (Foundry deployment)
    broadcast_dir = Path('broadcast/DeployLocal.s.sol')
    if broadcast_dir.exists():
        for chain_dir in broadcast_dir.iterdir():
            if chain_dir.is_dir():
                run_latest = chain_dir / 'run-latest.json'
                if run_latest.exists():
                    with open(run_latest, 'r') as f:
                        data = json.load(f)
                        # Find ReputationManager deployment
                        for tx in data.get('transactions', []):
                            if tx.get('contractName') == 'ReputationManager':
                                return tx.get('contractAddress')
    
    raise ValueError("ReputationManager address not found. Set REPUTATION_MANAGER_ADDRESS env variable.")


def extract_influence_events(w3, contract_address, start_block, end_block):
    """Extract InfluenceUpdated events from the blockchain"""
    print(f"Extracting InfluenceUpdated events from block {start_block} to {end_block}...")
    
    # Get logs for InfluenceUpdated events
    logs = w3.eth.get_logs({
        'address': contract_address,
        'fromBlock': start_block,
        'toBlock': end_block,
        'topics': [INFLUENCE_UPDATED_SIGNATURE]
    })
    
    events = []
    for log in logs:
        # Decode event data
        creator = '0x' + log['topics'][1].hex()[-40:]
        updater = '0x' + log['topics'][2].hex()[-40:]
        
        # Decode non-indexed parameters from data
        data = log['data'].hex()[2:]  # Remove '0x'
        new_score = int(data[0:64], 16)
        delta = int(data[64:128], 16)
        
        # Get block timestamp
        block = w3.eth.get_block(log['blockNumber'])
        timestamp = datetime.fromtimestamp(block['timestamp'])
        
        events.append({
            'block_number': log['blockNumber'],
            'transaction_hash': log['transactionHash'].hex(),
            'timestamp': timestamp.isoformat(),
            'creator': creator,
            'new_score': new_score,
            'updater': updater,
            'delta': delta
        })
    
    print(f"Found {len(events)} InfluenceUpdated events")
    return events


def extract_tier_events(w3, contract_address, start_block, end_block):
    """Extract TierChanged events from the blockchain"""
    print(f"Extracting TierChanged events from block {start_block} to {end_block}...")
    
    # Get logs for TierChanged events
    logs = w3.eth.get_logs({
        'address': contract_address,
        'fromBlock': start_block,
        'toBlock': end_block,
        'topics': [TIER_CHANGED_SIGNATURE]
    })
    
    events = []
    for log in logs:
        # Decode event data
        creator = '0x' + log['topics'][1].hex()[-40:]
        
        # Decode string parameters from data (simplified - assumes short strings)
        data = log['data'].hex()[2:]
        
        # Get block timestamp
        block = w3.eth.get_block(log['blockNumber'])
        timestamp = datetime.fromtimestamp(block['timestamp'])
        
        # For string decoding, we need to parse the ABI-encoded data
        # This is a simplified version - in production, use web3.py's contract interface
        try:
            # Skip offset pointers and length fields to get actual string data
            old_tier_offset = int(data[0:64], 16) * 2
            new_tier_offset = int(data[64:128], 16) * 2
            
            old_tier_length = int(data[old_tier_offset:old_tier_offset+64], 16)
            old_tier_data = data[old_tier_offset+64:old_tier_offset+64+old_tier_length*2]
            old_tier = bytes.fromhex(old_tier_data).decode('utf-8')
            
            new_tier_length = int(data[new_tier_offset:new_tier_offset+64], 16)
            new_tier_data = data[new_tier_offset+64:new_tier_offset+64+new_tier_length*2]
            new_tier = bytes.fromhex(new_tier_data).decode('utf-8')
        except:
            old_tier = "Unknown"
            new_tier = "Unknown"
        
        events.append({
            'block_number': log['blockNumber'],
            'transaction_hash': log['transactionHash'].hex(),
            'timestamp': timestamp.isoformat(),
            'creator': creator,
            'old_tier': old_tier,
            'new_tier': new_tier
        })
    
    print(f"Found {len(events)} TierChanged events")
    return events


def export_to_csv(events, filename):
    """Export events to CSV file"""
    if not events:
        print(f"No events to export to {filename}")
        return
    
    # Create output directory if it doesn't exist
    output_dir = Path('data')
    output_dir.mkdir(exist_ok=True)
    
    filepath = output_dir / filename
    
    with open(filepath, 'w', newline='') as csvfile:
        writer = csv.DictWriter(csvfile, fieldnames=events[0].keys())
        writer.writeheader()
        writer.writerows(events)
    
    print(f"Exported {len(events)} events to {filepath}")


def main():
    """Main execution function"""
    print("=" * 60)
    print("Influencer Reputation Platform - Event Data Extraction")
    print("=" * 60)
    
    # Connect to blockchain
    print(f"\nConnecting to {RPC_URL}...")
    w3 = Web3(Web3.HTTPProvider(RPC_URL))
    
    if not w3.is_connected():
        print("ERROR: Failed to connect to blockchain")
        return
    
    print(f"Connected! Chain ID: {w3.eth.chain_id}")
    
    # Load contract address
    try:
        contract_address = load_contract_address()
        print(f"ReputationManager address: {contract_address}")
    except ValueError as e:
        print(f"ERROR: {e}")
        return
    
    # Determine end block
    end_block_num = w3.eth.block_number if END_BLOCK == 'latest' else int(END_BLOCK)
    
    # Extract events
    influence_events = extract_influence_events(w3, contract_address, START_BLOCK, end_block_num)
    tier_events = extract_tier_events(w3, contract_address, START_BLOCK, end_block_num)
    
    # Export to CSV
    export_to_csv(influence_events, 'influence_updates.csv')
    export_to_csv(tier_events, 'tier_changes.csv')
    
    print("\n" + "=" * 60)
    print("Extraction complete!")
    print("=" * 60)


if __name__ == '__main__':
    main()
