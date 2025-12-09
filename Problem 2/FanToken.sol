// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev Simple ERC20 token used to boost influencer reputation.
 */
contract FanToken is ERC20, Ownable {
    constructor() ERC20("FanPower", "FAN") Ownable(msg.sender) {}

    // Function to mint more tokens (simulating a faucet)
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}