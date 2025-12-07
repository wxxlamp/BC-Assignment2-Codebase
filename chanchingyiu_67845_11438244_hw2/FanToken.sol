// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract FanToken is ERC20 {
    address public owner;

    constructor() ERC20("FanToken", "FAN") {
        owner = msg.sender;
        _mint(msg.sender, 1_000_000 * 10 ** decimals()); // Mint 1M tokens to owner
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    function mint(address to, uint256 amount) public onlyOwner {
        _mint(to, amount);
    }
}