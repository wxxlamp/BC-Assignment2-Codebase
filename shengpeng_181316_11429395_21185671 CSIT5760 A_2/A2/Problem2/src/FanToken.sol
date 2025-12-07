// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title FanToken
 * @dev Simple ERC-20 token used as a "Fan Token" in the reputation system.
 *
 * Assignment optional requirement:
 * - Reward Token (Optional +5 pts): Integrate a simple ERC-20 "Fan Token"
 *   that fans spend to boost influence or claim creator NFT airdrops.
 */

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    /**
     * @notice Deploy the FanToken contract.
     * @dev Initial supply is 0; the owner can mint tokens as needed.
     */
    constructor() ERC20("Fan Token", "FAN") Ownable(msg.sender) {}


    /**
     * @notice Mint new FAN tokens to a recipient.
     * @dev Only the owner (e.g. platform admin) can mint.
     * @param to      Recipient address.
     * @param amount  Amount of tokens to mint (18 decimals).
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
