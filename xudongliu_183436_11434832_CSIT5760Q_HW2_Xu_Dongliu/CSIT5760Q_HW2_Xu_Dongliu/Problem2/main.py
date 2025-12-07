from web3 import Web3
import matplotlib.pyplot as plt
from collections import defaultdict

import matplotlib
matplotlib.use('TkAgg')

INFURA_URL = "https://sepolia.infura.io/v3/77e393cac1534d10b81e6633d4188d6c"
w3 = Web3(Web3.HTTPProvider(INFURA_URL))
if not w3.is_connected():
    raise Exception("Failed to connect to Ethereum node")

CONTRACT_ADDRESS = "0x186c8Ba3eDA4F9378c13406A52E60453ca278138"
CHECK_SUM_ADDR = Web3.to_checksum_address(CONTRACT_ADDRESS)
ABI = [
    {
        "anonymous": False,
        "inputs": [
            {
                "indexed": True,
                "internalType": "uint256",
                "name": "tokenId",
                "type": "uint256"
            },
            {
                "indexed": False,
                "internalType": "uint256",
                "name": "newScore",
                "type": "uint256"
            }
        ],
        "name": "InfluenceIncreased",
        "type": "event"
    }]

contract = w3.eth.contract(address=CHECK_SUM_ADDR, abi=ABI)
transfer_filter = contract.events.InfluenceIncreased.create_filter(
    from_block=9737597,
    to_block=w3.eth.block_number
)

logs = transfer_filter.get_all_entries()
print(logs)

token_scores = defaultdict(list)
for log in logs:
    token_id = log.args.tokenId
    score = log.args.newScore
    block = log.blockNumber
    token_scores[token_id].append((block, score))

for tid in token_scores:
    token_scores[tid].sort(key=lambda x: x[0])

plt.figure(figsize=(10, 6))

for token_id, records in token_scores.items():
    scores = [r[1] for r in records]
    steps = list(range(1, len(scores) + 1))
    plt.plot(steps, scores, marker='o', label=f'Token {token_id}')

plt.xlabel('Update Count (Event Index)')
plt.ylabel('Score')
plt.title('Influence Score Evolution per Token')
plt.legend()
plt.grid(True)
plt.tight_layout()

plt.savefig("token_score_evolution.png", dpi=150)
print("Plot saved as 'token_score_evolution.png'")
