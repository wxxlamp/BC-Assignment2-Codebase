// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./InfluencerNFT.sol";

contract ReputationManager {
    InfluencerNFT public nftContract;
    address public admin;
    
    event EngagementRecorded(address indexed creator, string actionType, uint256 points);
    event DonationReceived(address indexed creator, address indexed fan, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can call this");
        _;
    }

    constructor(address _nftContract) {
        admin = msg.sender;
        nftContract = InfluencerNFT(_nftContract);
    }

    function recordEngagement(address creator, string memory actionType) external onlyAdmin {
        uint256 points = getPointsForAction(actionType);
        nftContract.updateInfluenceScore(creator, points);
        emit EngagementRecorded(creator, actionType, points);
    }

    function receiveDonation(address creator) external payable {
        require(msg.value > 0, "Donation must be greater than 0");
        uint256 points = msg.value / 0.001 ether;
        nftContract.updateInfluenceScore(creator, points);
        emit DonationReceived(creator, msg.sender, msg.value);
    }

    function getPointsForAction(string memory actionType) private pure returns (uint256) {
        if (keccak256(abi.encodePacked(actionType)) == keccak256(abi.encodePacked("like"))) return 1;
        if (keccak256(abi.encodePacked(actionType)) == keccak256(abi.encodePacked("share"))) return 5;
        if (keccak256(abi.encodePacked(actionType)) == keccak256(abi.encodePacked("comment"))) return 3;
        if (keccak256(abi.encodePacked(actionType)) == keccak256(abi.encodePacked("purchase"))) return 10;
        return 1;
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function withdrawFunds() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");
        payable(admin).transfer(balance);
    }
}