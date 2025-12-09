// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "./ReputationManager.sol";

contract FanToken is ERC20 {
    ReputationManager public reputationManager;

    event TokensBurnedForReputation(address indexed burner, address indexed creator, uint256 amount);

    constructor(
        string memory _name, 
        string memory _symbol, 
        ReputationManager _reputationManager
    ) ERC20(_name, _symbol) {
        reputationManager = _reputationManager;
        
        // Mint initial supply to the deployer (e.g., 1 million tokens)
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }

    /**
     * @notice Burns tokens from msg.sender to increase a creator's score.
     * @param creator The address of the creator to boost.
     * @param amount The amount of tokens to burn.
     */
    function boostCreator(address creator, uint256 amount) external {
        // OpenZeppelin's _burn checks balance and updates totalSupply automatically
        _burn(msg.sender, amount);
        
        // Call the reputation manager to update the score
        reputationManager.updateScore(creator, amount);
        
        emit TokensBurnedForReputation(msg.sender, creator, amount);
    }
}
