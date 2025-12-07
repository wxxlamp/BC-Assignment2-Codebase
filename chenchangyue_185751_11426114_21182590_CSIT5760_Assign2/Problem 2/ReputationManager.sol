// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "./InfluencerNFT.sol";

contract ReputationManager is AccessControl {
    bytes32 public constant UPDATER_ROLE = keccak256("UPDATER_ROLE");

    InfluencerNFT public nftContract;
    mapping(address => uint256) public influenceScores;

    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);

    constructor(address _nftAddress) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(UPDATER_ROLE, msg.sender); // For testing; in production, assign to oracle or approved callers
        nftContract = InfluencerNFT(_nftAddress);
    }

    function updateScore(address creator, uint256 points) public onlyRole(UPDATER_ROLE) {
        require(nftContract.getTokenId(creator) != 0, "Creator has no NFT");

        uint256 oldScore = influenceScores[creator];
        uint256 newScore = oldScore + points;
        influenceScores[creator] = newScore;

        string memory newTier = nftContract.computeTier(newScore);
        emit InfluenceUpdated(creator, newScore, newTier);
    }

    function getScore(address creator) public view returns (uint256) {
        return influenceScores[creator];
    }

    function getTier(address creator) public view returns (string memory) {
        uint256 score = getScore(creator);
        return nftContract.computeTier(score);
    }
}