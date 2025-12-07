import pandas as pd
from web3 import Web3
import time

# =====================================================
# CONFIGURATION
# =====================================================
RPC_URL = "https://ethereum-sepolia-rpc.publicnode.com"
CONTRACT_ADDRESS = Web3.to_checksum_address("0xd268169dbdd7cf72021416a670aaa1230ca21817")

CONTRACT_ABI = [
    {
        "anonymous": False,
        "inputs": [
            {"indexed": True, "internalType": "address", "name": "creator", "type": "address"},
            {"indexed": False, "internalType": "uint256", "name": "newScore", "type": "uint256"},
            {"indexed": False, "internalType": "string", "name": "tier", "type": "string"}
        ],
        "name": "InfluenceUpdated",
        "type": "event"
    }
]

# =====================================================
# MAIN LOGIC
# =====================================================
def fetch_logs():
    print(f"Connecting to Sepolia via {RPC_URL}...")
    w3 = Web3(Web3.HTTPProvider(RPC_URL))
    
    if not w3.is_connected():
        print("❌ Connection failed! Check your RPC URL.")
        return

    print("✅ Connected! Fetching logs...")

    contract = w3.eth.contract(address=CONTRACT_ADDRESS, abi=CONTRACT_ABI)

    try:
        latest_block = w3.eth.block_number
        # Scan last 500,000 blocks
        start_block = latest_block - 500000 

        print(f"Scanning from block {start_block} to {latest_block}...")

        # --- START OF UPDATED LOGIC ---
        all_events = []
        chunk_size = 10000  # 10k blocks per request is safe for public RPCs
        
        for i in range(start_block, latest_block, chunk_size):
            # Define the range for this chunk
            current_from = i
            current_to = min(i + chunk_size, latest_block)
            
            print(f"  Fetching batch: {current_from} to {current_to}...")
            
            # Use get_logs with snake_case arguments (from_block, to_block)
            batch_events = contract.events.InfluenceUpdated.get_logs(
                from_block=current_from,
                to_block=current_to
            )
            
            all_events.extend(batch_events)
            time.sleep(0.2) # Small pause to be polite to the public RPC
            
        events = all_events
        # --- END OF UPDATED LOGIC ---

    except Exception as e:
        print(f"❌ Error fetching logs: {e}")
        return

    print(f"Found {len(events)} events. Processing...")

    data = []
    for event in events:
        # Get block timestamp
        block = w3.eth.get_block(event['blockNumber'])
        timestamp = block['timestamp']
        
        # Extract args
        args = event['args']
        
        data.append({
            "timestamp": timestamp,
            "creator": args['creator'],
            "score": args['newScore'],
            "tier": args['tier'],
            "tx_hash": event['transactionHash'].hex()
        })

    df = pd.DataFrame(data)
    
    if not df.empty:
        df['timestamp'] = pd.to_datetime(df['timestamp'], unit='s')
        filename = "problem2_data.csv"
        df.to_csv(filename, index=False)
        print(f"✅ Success! Data saved to {filename}")
        print(df.head())
    else:
        print("⚠️ No events found. Did you run any transactions yet?")

if __name__ == "__main__":
    fetch_logs()
