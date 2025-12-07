// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

interface IInfluencerNFT {
    function creatorToken(address creator) external view returns (uint256);
    function updateTier(uint256 tokenId, uint8 newTier) external;
}

contract ReputationManager is Ownable {

    IInfluencerNFT public influencerNFT;
    mapping(address => uint256) public scores;
    mapping(address => bool) public oracles;

    uint256 public silverThreshold;
    uint256 public goldThreshold;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event OracleUpdated(address indexed oracle, bool allowed);
    event ThresholdsUpdated(uint256 silver, uint256 gold);

    modifier onlyOracle() {
        require(oracles[msg.sender] || msg.sender == owner(), "Not authorized");
        _;
    }

    constructor(
        address nftAddress,
        uint256 _silver,
        uint256 _gold
    )
        Ownable(msg.sender)   // ⭐ v5 requirement
    {
        require(nftAddress != address(0));
        require(_silver < _gold);

        influencerNFT = IInfluencerNFT(nftAddress);
        silverThreshold = _silver;
        goldThreshold = _gold;
    }

    function setOracle(address oracle, bool allowed) external onlyOwner {
        require(oracle != address(0));
        oracles[oracle] = allowed;
        emit OracleUpdated(oracle, allowed);
    }

    function setThresholds(uint256 _silver, uint256 _gold) external onlyOwner {
        require(_silver < _gold);
        silverThreshold = _silver;
        goldThreshold = _gold;
        emit ThresholdsUpdated(_silver, _gold);
    }

    function updateScore(address creator, uint256 points) external onlyOracle {
        require(points > 0);

        scores[creator] += points;
        uint256 newScore = scores[creator];

        uint8 tier = _tierForScore(newScore);

        uint256 tokenId = influencerNFT.creatorToken(creator);
        if (tokenId != 0) {
            influencerNFT.updateTier(tokenId, tier);
        }

        emit InfluenceUpdated(creator, newScore, _tierName(tier));
    }

    function _tierForScore(uint256 score) internal view returns (uint8) {
        if (score >= goldThreshold) return 2;
        if (score >= silverThreshold) return 1;
        return 0;
    }

    function _tierName(uint8 tier) internal pure returns (string memory) {
        if (tier == 2) return "Gold";
        if (tier == 1) return "Silver";
        return "Bronze";
    }
}
