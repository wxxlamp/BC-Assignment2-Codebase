// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title FanToken
 * @dev A token contract designed to allow fans to support content creators.
 * Fans can spend these tokens to boost a creator's reputation or influence score.
 * This contract is part of a larger reputation system and interacts with a ReputationManager contract.
 */
contract FanToken is ERC20, Ownable {
    // Address of the ReputationManager contract that this token will interact with
    address public reputationManager;

    // Events
    // Emitted when tokens are spent to boost a creator's score
    event TokensSpent(address indexed spender, address indexed creator, uint256 amount);

    /**
     * @dev Constructor sets the name, symbol, and initial owner of the token.
     * It also mints an initial supply of tokens to the contract deployer (owner)
     * and sets the address of the ReputationManager contract.
     * @param _reputationManager The address of the ReputationManager contract.
     */
    constructor(address _reputationManager)
        ERC20("FanToken", "FAN")
        Ownable(msg.sender)
    {
        reputationManager = _reputationManager;
        // Initially mint 1,000,000 tokens to the Owner (deployer)
        // The decimals() function is inherited from ERC20 and defaults to 18
        _mint(msg.sender, 1_000_000 * 10**decimals());
    }

    /**
     * @dev Allows a fan (token holder) to spend their tokens to boost a creator's influence.
     * The tokens are transferred from the fan to this contract.
     * This contract then calls the ReputationManager to update the creator's score.
     * @param creator The address of the content creator to be boosted.
     * @param amount The amount of FanToken to spend on boosting the creator.
     */
    function boostCreator(
        address creator,
        uint256 amount
    ) external {
        // Ensure the creator address is valid (not the zero address)
        require(creator != address(0), "Invalid creator address");

        // Transfer tokens from the message sender (fan) to this contract
        _transfer(msg.sender, address(this), amount);

        // Notify the ReputationManager contract to update the creator's score
        // This is a low-level call to the ReputationManager's updateScore function
        // The ABI encoding specifies the function signature and parameters
        (bool success, ) = reputationManager.call( 
            abi.encodeWithSignature( 
                "updateScore(address,uint256)", 
                creator, 
                amount 
            ) 
        );
        // Revert if the call to ReputationManager fails
        require(success, "Failed to update creator score");

        // Emit an event to log the token spending
        emit TokensSpent(msg.sender, creator, amount);
    }

    /**
     * @dev Allows the contract owner to set a new address for the ReputationManager.
     * This provides flexibility if the ReputationManager contract needs to be upgraded.
     * @param _newManager The new address of the ReputationManager contract.
     */
    function setReputationManager(address _newManager) external onlyOwner {
        reputationManager = _newManager;
    }

    /**
     * @dev Allows the contract owner to mint additional FanTokens.
     * This function is optional and provides a way to increase the token supply if needed.
     * @param to The address that will receive the newly minted tokens.
     * @param amount The amount of tokens to mint.
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}