// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";
import "./FanToken.sol";

contract ReputationManager is Ownable {

    InfluencerNFT public nft;

    // Operators allowed to update influence scores manually
    mapping(address => bool) public isOperator;

    // FAN Token (ERC-20)
    FanToken public fanToken;

    event OperatorUpdated(address indexed operator, bool active);
    event ScoreUpdated(address indexed operatorOrFan, address indexed creator, uint256 points);

    error NotOperator();

    constructor(address nftAddress) Ownable(msg.sender) {
        nft = InfluencerNFT(nftAddress);
    }

    // ------------------------------------------------------------
    // Normal operator-based influence update
    // ------------------------------------------------------------

    modifier onlyOperator() {
        if (!isOperator[msg.sender]) revert NotOperator();
        _;
    }

    /// @notice Owner designates which addresses can update scores (backend/oracle)
    function setOperator(address op, bool active) external onlyOwner {
        isOperator[op] = active;
        emit OperatorUpdated(op, active);
    }

    /// @notice Operators increase influencer score
    function updateScore(address creator, uint256 points) external onlyOperator {
        nft.updateInfluence(creator, points);
        emit ScoreUpdated(msg.sender, creator, points);
    }

    // ------------------------------------------------------------
    // BONUS PART — FanToken Boost
    // ------------------------------------------------------------

    /// @notice Assign the FAN ERC-20 token address (set once by owner)
    function setFanToken(address tokenAddress) external onlyOwner {
        fanToken = FanToken(tokenAddress);
    }

    /// @notice Fans spend FAN tokens to increase a creator's score
    /// @dev Example: 1 FAN token = +1 influence point
    /// Steps for user:
    /// 1. FAN.approve(ReputationManager, amount)
    /// 2. boostWithToken(creator, amount)
    function boostWithToken(address creator, uint256 amount) external {
        require(address(fanToken) != address(0), "Fan token not set");
        require(amount > 0, "amount must be > 0");
        require(fanToken.balanceOf(msg.sender) >= amount, "not enough FAN tokens");

        // Pull FAN tokens from fan
        fanToken.transferFrom(msg.sender, address(this), amount);

        // Increase influence score (1 FAN = 1 point)
        nft.updateInfluence(creator, amount);

        emit ScoreUpdated(msg.sender, creator, amount);
    }
}
