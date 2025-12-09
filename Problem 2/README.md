Problem 2: NFT-Based Influencer Reputation Platform
Chen Changyue

- a) Solidity Contracts Code:
  - InfluencerNFT.sol
  - ReputationManager.sol
  - FanToken.sol


- b) Deployed Testnet Address Links:
  - InfluencerNFT: https://sepolia.etherscan.io/address/0x3a03612594aee62425930931ac253b499d1145b0 (verified at #code)
  - ReputationManager: https://sepolia.etherscan.io/address/0x14f42a5c0dfc903a19277ba653796f2f8a7da37e (verified at #code)
  - FanToken: https://sepolia.etherscan.io/address/0x2069f2E18A7282BC742DDE1301a9A2C168C4983B (verified at #code)
  - Sample Metadata JSON: See /Problem2/metadata_500.json (dynamic example with score 200, Silver tier), and /Problem2/metadata_500.json (dynamic example with score 500, Gold tier).

- c) Short Document: See /Problem2/business_logic_document.pdf (outlining business logic and tier computation).

- d) Bonus (+5 points): Matplotlib Chart
  - CSV Logs: /Problem2/influence_logs.csv
  - Python Code: /Problem2/growth.ipynb
  - Generated Chart: /Problem2/growth.png (showing influence growth from events).

Notes:
- All contracts deployed on Sepolia testnet.
- Bonus uses events from Etherscan logs for real data.