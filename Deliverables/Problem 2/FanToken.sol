// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    constructor() ERC20("Fan Token", "FAN") Ownable(msg.sender) {
        _mint(msg.sender, 10000000 * 10**decimals());
    }

    // owner mint func
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}