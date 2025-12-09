// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/v4.9.6/contracts/token/ERC20/ERC20.sol";
import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/v4.9.6/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev A simple ERC-20 utility token ("FAN") used by fans to support creators.
 *      Initial supply: 1,000,000 FAN, fully allocated to the deployer.
 *      The owner can mint additional tokens for rewards, airdrops, or incentives.
 */
contract FanToken is ERC20, Ownable {
    /**
     * @dev Constructor that sets the token name to "FanToken" and symbol to "FAN",
     *      then mints the initial supply (1,000,000 tokens) to the deployer.
     */
    constructor() ERC20("FanToken", "FAN") {
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

    /**
     * @notice Mints new FanTokens to a specified address (owner-only)
     * @param to The recipient address
     * @param amount The amount of tokens to mint (in smallest unit, i.e., wei equivalent)
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}