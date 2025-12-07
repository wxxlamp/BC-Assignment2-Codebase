// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/access/Ownable.sol";

contract ReputationManager is Ownable {
    // --- State Variables ---
    mapping(address => uint256) public influenceScores;
    mapping(address => string) public creatorTier;
    
    // Whitelist for contracts allowed to update scores (FanToken, SimpleNFT)
    mapping(address => bool) public authorizedCallers;

    // Constants
    uint256 public constant SILVER_THRESHOLD = 3;
    uint256 public constant GOLD_THRESHOLD = 5;

    // --- Events ---
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event AuthorizationUpdated(address indexed contractAddress, bool isAuthorized);

    constructor() Ownable(msg.sender) {}

    // --- Modifiers ---
    modifier onlyAuthorized() {
        require(
            authorizedCallers[msg.sender] || msg.sender == owner(), 
            "Caller is not authorized to update scores"
        );
        _;
    }

    // --- Admin Functions ---
    
    // Call this after deploying FanToken and SimpleNFT to grant them permission
    function setAuthorizedCaller(address _contract, bool _status) external onlyOwner {
        authorizedCallers[_contract] = _status;
        emit AuthorizationUpdated(_contract, _status);
    }

    // --- Core Logic ---

    function updateScore(address creator, uint256 points) external onlyAuthorized {
        influenceScores[creator] += points;
        _updateTier(creator);
        
        emit InfluenceUpdated(
            creator, 
            influenceScores[creator], 
            creatorTier[creator]
        );
    }

    function _updateTier(address creator) private {
        uint256 score = influenceScores[creator];
        
        if (score >= GOLD_THRESHOLD) {
            creatorTier[creator] = "Gold";
        } else if (score >= SILVER_THRESHOLD) {
            creatorTier[creator] = "Silver";
        } else {
            creatorTier[creator] = "Bronze";
        }
    }
}
