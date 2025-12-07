// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev Simple ERC-20 token that can be minted by the owner (deployer).
 * Fans hold this token to boost creators via `ReputationManager.boostWithToken`.
 */
contract FanToken is ERC20, Ownable {
    uint8 tokenDecimal;
    constructor(
        string memory name_,
        string memory symbol_,
        uint256 initialSupply,
        uint8 _tokenDecimal
    ) ERC20(name_, symbol_) Ownable(msg.sender) {
        if (initialSupply > 0) {
            _mint(msg.sender, initialSupply);
        }
        tokenDecimal = _tokenDecimal;
    }

    function getTokenDecimal() external view returns (uint8) {
        return tokenDecimal;
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
