// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/token/ERC20/ERC20.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/access/Ownable.sol";

interface IReputationManager {
    function updateScore(address creator, uint256 points) external;
}

contract FanToken is ERC20, Ownable {
    IReputationManager public rep;

    uint256 public constant BOOST_RATE = 1; 
    // 1 FAN token burned => +1 influence point

    error ZeroAmount();

    constructor(address _rep)
        ERC20("Fan Token", "FAN")
        Ownable(msg.sender)
    {
        rep = IReputationManager(_rep);
        _mint(msg.sender, 1_000_000 * 10 ** decimals()); // initial supply to deployer
    }

    function setReputationManager(address _rep) external onlyOwner {
        rep = IReputationManager(_rep);
    }

    /// @notice fans burn tokens to boost a creator's influence
    function boostCreator(address creator, uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        _burn(msg.sender, amount);
        rep.updateScore(creator, amount * BOOST_RATE);
    }
}
