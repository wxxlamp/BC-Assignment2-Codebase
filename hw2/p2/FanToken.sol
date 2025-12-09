// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {

    /**
     * @notice Deploys the ERC-20 Fan Token with an initial supply minted to the deployer.
     * @param initialSupply The total amount of tokens to mint upon deployment.
     */
    constructor(uint256 initialSupply) ERC20("Fan Rep Token", "FRT") Ownable(msg.sender) {
        // Mints the initial supply to the contract owner
        _mint(msg.sender, initialSupply);
    }

    /**
     * @notice Allows the contract owner to mint new tokens and distribute them to a specified address.
     * @dev This simulates token distribution for fan rewards or platform operations.
     * @param to The address receiving the new tokens.
     * @param amount The quantity of tokens to mint.
     */
    function mint(address to, uint256 amount) public onlyOwner {
        _mint(to, amount);
    }

    /**
     * @notice Allows any user to destroy (burn) tokens they hold.
     * @dev Burning can be used to simulate token spending mechanisms.
     * @param amount The quantity of tokens to burn.
     */
    function burn(uint256 amount) public {
        _burn(msg.sender, amount);
    }
}