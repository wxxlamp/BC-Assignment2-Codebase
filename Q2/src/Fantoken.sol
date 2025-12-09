// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";

contract FanToken is ERC20, Ownable {
    ReputationManager public reputationManager;

    // Add initialOwner here as input, propagate to Ownable
    constructor(address _reputationManager, address initialOwner)
        ERC20("FanToken", "FAN")
        Ownable(initialOwner)
    {
        reputationManager = ReputationManager(_reputationManager);
        _mint(initialOwner, 1000000 * 10 ** decimals()); // Mint supply to owner
    }

    // Spend FAN tokens to boost creator's influence
    function boostInfluence(address creator, uint256 Amount) external {
        require(balanceOf(msg.sender) >= Amount, "Insufficient FAN balance");
        require(Amount%100 == 0,"The amount must be a multiple of 100.");
        _transfer(msg.sender, creator, Amount);
        reputationManager.updateScore(creator, Amount / 100); // 100 FanToken = +1 influence
    }
}