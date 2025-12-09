// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/access/Ownable.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/utils/ReentrancyGuard.sol";

interface IInfluencerNFT {
    function tokenIdOf(address creator) external view returns (uint256);
}

contract ReputationManager is Ownable, ReentrancyGuard {
    mapping(address => uint256) private scores;
    mapping(address => bool) public oracles;

    uint256 public bronzeThreshold = 0;
    uint256 public silverThreshold = 100;
    uint256 public goldThreshold   = 500;

    IInfluencerNFT public nft;

    error NotOracleOrOwner();
    error NotCreator();
    error ZeroPoints();

    /// @notice Each time influence increases, emit an immutable log event.
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    constructor(address _nft) Ownable(msg.sender) {
        nft = IInfluencerNFT(_nft);
    }

    function setNFT(address _nft) external onlyOwner {
        nft = IInfluencerNFT(_nft);
    }

    function setOracle(address oracle, bool approved) external onlyOwner {
        oracles[oracle] = approved;
    }

    function setThresholds(uint256 silverT, uint256 goldT) external onlyOwner {
        silverThreshold = silverT;
        goldThreshold = goldT;
    }

    /// @notice Restricted score update (simulate likes/shares/donations).
    function updateScore(address creator, uint256 points) external nonReentrant {
        if (!(msg.sender == owner() || oracles[msg.sender])) revert NotOracleOrOwner();
        if (points == 0) revert ZeroPoints();

        // Must be a registered creator (owns profile NFT)
        if (address(nft) != address(0) && nft.tokenIdOf(creator) == 0) {
            revert NotCreator();
        }

        scores[creator] += points;

        emit InfluenceUpdated(creator, scores[creator], tierOf(creator));
    }

    function scoreOf(address creator) external view returns (uint256) {
        return scores[creator];
    }

    function tierOf(address creator) public view returns (string memory) {
        uint256 s = scores[creator];
        if (s >= goldThreshold) return "Gold";
        if (s >= silverThreshold) return "Silver";
        return "Bronze";
    }
}
