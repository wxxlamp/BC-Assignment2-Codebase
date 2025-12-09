// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title Fan Token (ERC-20)
/// @notice Simple token fans can use to boost creator influence score
contract FanToken is ERC20, Ownable {

    constructor() ERC20("Fan Token", "FAN") Ownable(msg.sender) {
        // Mint initial supply to the owner (platform)
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

    /// @notice Owner can mint more tokens if needed
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
