// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @notice Just a simple ERC20 token for fans to play with.
contract FanTokenSimple is ERC20, Ownable(msg.sender) {
    constructor(uint256 initialSupply) ERC20("FanTokenSimple", "FAN") {
        // initialSupply should already include decimals (e.g. 1e24 = 1_000_000 * 1e18)
        _mint(msg.sender, initialSupply);
    }

    /// @notice owner can mint more tokens if needed
    function mintMore(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
