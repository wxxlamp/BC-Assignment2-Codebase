// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface IReputationManagerBoost {
    function updateScore(address creator, uint256 points) external;
}

contract FanToken is ERC20, Ownable {
    IReputationManagerBoost public reputationManager;

    uint256 public constant BOOST_COST = 100 * 10**18; // 100 FAN = 1 point
    uint256 public constant POINTS_PER_BOOST = 1;

    constructor(address _reputationManager) ERC20("Fan Token", "FAN") Ownable(msg.sender) {
        reputationManager = IReputationManagerBoost(_reputationManager);
        _mint(msg.sender, 1_000_000 * 10**18);
    }

    function boostCreator(address creator) external {
        require(balanceOf(msg.sender) >= BOOST_COST, "Insufficient FAN tokens");
        _burn(msg.sender, BOOST_COST);
        reputationManager.updateScore(creator, POINTS_PER_BOOST);
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}