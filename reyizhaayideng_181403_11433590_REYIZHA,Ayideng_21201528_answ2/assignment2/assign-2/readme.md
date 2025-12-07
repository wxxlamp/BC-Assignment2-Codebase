# **Creator Influence System – Full Technical Documentation**
**Version**: 1.0
**Network**: Sepolia Testnet (Chain ID: 11155111)
**Name**: REYIZHA, Ayideng
**Stu_Id**: 21201528

---

## **1. System Overview**
A **decentralized influence tracking system** for creators, consisting of:
1. **InfluencerNFT**: Manages creator profiles and tiers.
2. **ReputationManager**: Tracks actions and updates influence scores.
3. **FanToken**: Enables fan engagement and rewards.
4. **Internet address**:
1)**InfluencerNFT.sol:**
Sourcify verification successful.
https://repo.sourcify.dev/11155111/0x719abEBf1FDFE3696005F68f4995Aa656A6EF901/
Routescan verification successful.
https://testnet.routescan.io/address/0x719abEBf1FDFE3696005F68f4995Aa656A6EF901/contract/11155111/code
Blockscout verification successful.
https://eth-sepolia.blockscout.com/address/0x719abEBf1FDFE3696005F68f4995Aa656A6EF901?tab=contract
2)**ReputationManager.sol:**
Sourcify verification successful.
https://repo.sourcify.dev/11155111/0x41895E9433F3d04CACDacA6A9A15ac6829d1D1E2/
Blockscout verification successful.
Routescan verification successful.
https://eth-sepolia.blockscout.com/address/0x41895E9433F3d04CACDacA6A9A15ac6829d1D1E2?tab=contract
https://testnet.routescan.io/address/0x41895E9433F3d04CACDacA6A9A15ac6829d1D1E2/contract/11155111/code
3)**FanToke.sol:**
Sourcify verification successful.
https://repo.sourcify.dev/11155111/0x323A71268e164CAf992B5aE544a093A21838bC0B/
Blockscout verification successful.
https://eth-sepolia.blockscout.com/address/0x323A71268e164CAf992B5aE544a093A21838bC0B?tab=contract
Routescan verification successful.
https://testnet.routescan.io/address/0x323A71268e164CAf992B5aE544a093A21838bC0B/contract/11155111/code

### **1.1 Architecture Diagram**
```mermaid
graph TD
    A[Fan] -->|Interacts| B[FanToken]
    B -->|Rewards| C[InfluencerNFT]
    C -->|Score Updates| D[ReputationManager]
    D -->|Action Tracking| A
    E[Oracle] -->|Records Actions| D
```
| Action Type      | basic score | Note                     |
|---------------|---------|--------------------------|
| like          | 1       | Fans' Likes              |
| share         | 5       | Content Sharing                 |
| donation      | 10      | For every 1 ETH donated               |
| purchase      | 20      | Purchase Creator Merchandise           |
| collaboration | 50      | Collaborate with other creators         |
Tiered Threshold:
- **Bronze**: 0–1,999 points
- **Silver**: 2,000–4,999 points
- **Gold**: 5,000–7,999 points
- **Platinum**: ≥8,000 points
### **1.2 Contract Address &Verification**
InfluencerNFT:0x719abEBf1FDFE3696005F68f4995Aa656A6EF901.  ReputationManager:0x41895E9433F3d04CACDacA6A9A15ac6829d1D1E2	
FanToken: 0x323A71268e164CAf992B5aE544a093A21838bC0B	

## **2.Contract Details**
### **2.1 InfluencerNFT.sol**
```mermaid
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract InfluencerNFT is Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIds;

    struct Creator {
        uint256 influenceScore;
        string tier;
        string metadataURI;
    }

    mapping(address => Creator) private _creators;

    event CreatorRegistered(address indexed creator, string tier, string metadataURI);
    event ScoreUpdated(address indexed creator, uint256 newScore, string newTier);

    constructor() Ownable(msg.sender) {}

    function registerCreator(
        address creator,
        string memory metadataURI
    ) external onlyOwner {
        require(_creators[creator].influenceScore == 0, "Creator already registered");
        _creators[creator] = Creator({
            influenceScore: 0,
            tier: "Bronze",
            metadataURI: metadataURI
        });
        emit CreatorRegistered(creator, "Bronze", metadataURI);
    }

    function updateInfluenceScore(
        address creator,
        uint256 points
    ) external {
        require(_creators[creator].influenceScore != 0, "Creator not registered");
        _creators[creator].influenceScore += points;
        _creators[creator].tier = _calculateTier(_creators[creator].influenceScore);
        emit ScoreUpdated(creator, _creators[creator].influenceScore, _creators[creator].tier);
    }

    function _calculateTier(uint256 score) private pure returns (string memory) {
        if (score >= 8000) return "Platinum";
        if (score >= 5000) return "Gold";
        if (score >= 2000) return "Silver";
        return "Bronze";
    }

    function getCreatorTier(address creator) external view returns (string memory) {
        return _creators[creator].tier;
    }

    function getInfluenceScore(address creator) external view returns (uint256) {
        return _creators[creator].influenceScore;
    }
}
```
### **Key Functions**
### **2.2 ReputationManager.sol**
```mermaid
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    mapping(address => bool) public approvedOracles;
    mapping(string => uint256) public actionPoints;

    event OracleApproved(address oracle, bool approved);
    event ActionRegistered(string actionType, uint256 points);
    event ScoreUpdated(address indexed creator, string actionType, uint256 pointsAdded);

    constructor(address _influencerNFTAddress) Ownable(msg.sender) {
        influencerNFT = InfluencerNFT(_influencerNFTAddress);
        _registerAction("like", 1);
        _registerAction("share", 5);
        _registerAction("donation", 10);
        _registerAction("purchase", 20);
        _registerAction("collaboration", 50);
    }

    function registerAction(string memory actionType, uint256 points) external onlyOwner {
        _registerAction(actionType, points);
    }

    function setOracleApproval(address oracle, bool approved) external onlyOwner {
        approvedOracles[oracle] = approved;
        emit OracleApproved(oracle, approved);
    }

    function recordAction(
        address creator,
        string memory actionType,
        uint256 multiplier
    ) external {
        require(approvedOracles[msg.sender] || msg.sender == owner(), "Not approved");
        require(_actionExists(actionType), "Invalid action type");
        uint256 points = actionPoints[actionType] * multiplier;
        influencerNFT.updateInfluenceScore(creator, points);
        emit ScoreUpdated(creator, actionType, points);
    }

    function _registerAction(string memory actionType, uint256 points) private {
        require(!_actionExists(actionType), "Action already exists");
        actionPoints[actionType] = points;
        emit ActionRegistered(actionType, points);
    }

    function _actionExists(string memory actionType) private view returns (bool) {
        return actionPoints[actionType] > 0;
    }

    function getPointsForAction(string memory actionType) external view returns (uint256) {
        return actionPoints[actionType];
    }
}
```
### **Default Actions & Points**

### **2.2 ReputationManager.sol**
```mermaid
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    InfluencerNFT public influencerNFT;
    mapping(address => bool) public approvedOracles;
    mapping(string => uint256) public actionPoints;

    event OracleApproved(address oracle, bool approved);
    event ActionRegistered(string actionType, uint256 points);
    event ScoreUpdated(address indexed creator, string actionType, uint256 pointsAdded);

    constructor(address _influencerNFTAddress) Ownable(msg.sender) {
        influencerNFT = InfluencerNFT(_influencerNFTAddress);
        _registerAction("like", 1);
        _registerAction("share", 5);
        _registerAction("donation", 10);
        _registerAction("purchase", 20);
        _registerAction("collaboration", 50);
    }

    function registerAction(string memory actionType, uint256 points) external onlyOwner {
        _registerAction(actionType, points);
    }

    function setOracleApproval(address oracle, bool approved) external onlyOwner {
        approvedOracles[oracle] = approved;
        emit OracleApproved(oracle, approved);
    }

    function recordAction(
        address creator,
        string memory actionType,
        uint256 multiplier
    ) external {
        require(approvedOracles[msg.sender] || msg.sender == owner(), "Not approved");
        require(_actionExists(actionType), "Invalid action type");
        uint256 points = actionPoints[actionType] * multiplier;
        influencerNFT.updateInfluenceScore(creator, points);
        emit ScoreUpdated(creator, actionType, points);
    }

    function _registerAction(string memory actionType, uint256 points) private {
        require(!_actionExists(actionType), "Action already exists");
        actionPoints[actionType] = points;
        emit ActionRegistered(actionType, points);
    }

    function _actionExists(string memory actionType) private view returns (bool) {
        return actionPoints[actionType] > 0;
    }

    function getPointsForAction(string memory actionType) external view returns (uint256) {
        return actionPoints[actionType];
    }
}
```
### **Default Actions & Points**

### **2.3 FanToken.sol**
```mermaid
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    constructor() ERC20("FanToken", "FAN") Ownable(msg.sender) {
        _mint(msg.sender, 1000000 * 10**decimals());
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    function rewardFan(address fan, uint256 amount) external onlyOwner {
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");
        _transfer(msg.sender, fan, amount);
    }
}
```
### **3. Integration Workflows**
### **3.1 Action Recording**
```mermaid
sequenceDiagram
    participant Fan
    participant Oracle
    participant ReputationManager
    participant InfluencerNFT

    Fan->>Oracle: Triggers action (e.g., donation)
    Oracle->>ReputationManager: recordAction(creator, "donation", 3)
    ReputationManager->>InfluencerNFT: updateInfluenceScore(creator, 30)
    InfluencerNFT-->>ReputationManager: Confirm
    ReputationManager-->>Oracle: Emit ScoreUpdated(creator, "donation", 30)
```
### **4. Deployment & Verification**
---
### **4.1 Transaction Hashes**
A fan engagement token for creators to reward supporters.

### **4.2 Verification Status**
Fully Verified on Sourcify, Blockscout, and Routescan.
Compiler: Solidity 0.8.20
License: MIT
### **5. Example Scenarios**
### **5.1 Creator Registration**
```mermaid
InfluencerNFT.registerCreator(
    alice,
    "ipfs://QmXYZ.../metadata.json"
);
```
### **Metadata Example**
```mermaid
{
  "name": "Alice",
  "description": "Music creator with 10K followers",
  "attributes": [
    {"trait_type": "Influence Score", "value": 5800},
    {"trait_type": "Tier", "value": "Gold"},
    {"trait_type": "Category", "value": "Music"}
  ]
}
```








