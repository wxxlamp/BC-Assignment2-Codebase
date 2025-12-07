// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/access/AccessControl.sol";

interface IFanToken {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IInfluencerNFT {
    function recordScoreUpdate(address creator) external;
}

contract ReputationManager is AccessControl {
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");

    mapping(address => uint256) public influenceScore;
    uint256 public constant SILVER   = 5000;
    uint256 public constant GOLD     = 20000;
    uint256 public constant PLATINUM = 100000;

    IFanToken public fanToken;
    IInfluencerNFT public influencerNFT;

    event InfluenceUpdated(
        address indexed creator,
        uint256 addedPoints,
        uint256 newScore,
        string newTier
    );

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ORACLE_ROLE, msg.sender);
    }

    function setFanToken(address _fanToken) external onlyRole(DEFAULT_ADMIN_ROLE) {
        fanToken = IFanToken(_fanToken);
    }

    function setInfluencerNFT(address _nft) external onlyRole(DEFAULT_ADMIN_ROLE) {
        influencerNFT = IInfluencerNFT(_nft);
    }

    function getScore(address creator) external view returns (uint256) {
        return influenceScore[creator];
    }

    function getTier(address creator) public view returns (string memory) {
        uint256 score = influenceScore[creator];
        if (score >= PLATINUM) return "Platinum";
        if (score >= GOLD)     return "Gold";
        if (score >= SILVER)   return "Silver";
        return "Bronze";
    }

    function updateScore(address creator, uint256 points) external onlyRole(ORACLE_ROLE) {
        require(points > 0, "points > 0");
        influenceScore[creator] += points;
        emit InfluenceUpdated(creator, points, influenceScore[creator], getTier(creator));
        if (address(influencerNFT) != address(0)) {
            try influencerNFT.recordScoreUpdate(creator) {} catch {}
        }
    }

    function boostWithToken(address creator, uint256 tokenAmount) external {
        require(address(fanToken) != address(0), "FanToken not set");
        require(tokenAmount > 0, "amount > 0");
        uint256 points = tokenAmount * 100;
        require(
            fanToken.transferFrom(msg.sender, address(this), tokenAmount),
            "FAN transfer failed"
        );
        influenceScore[creator] += points;
        emit InfluenceUpdated(creator, points, influenceScore[creator], getTier(creator));
        if (address(influencerNFT) != address(0)) {
            try influencerNFT.recordScoreUpdate(creator) {} catch {}
        }
    }
}