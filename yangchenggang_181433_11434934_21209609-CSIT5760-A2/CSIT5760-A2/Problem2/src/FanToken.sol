// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title FanToken
 * @dev ERC20 utility token for the influencer ecosystem with role-based minting and burning
 * @notice This contract implements the FAN token that serves as the primary utility token within
 *         the influencer platform. Fans can use these tokens to support creators, and creators
 *         can earn reputation through token burns.
 *
 *         Token Utility:
 *         - Creator Support: Fans burn tokens to boost creator reputation scores
 *         - Rewards: Can be distributed to fans for platform engagement
 *         - Governance: Future potential for voting and platform decisions
 *
 *         Key Features:
 *         - Role-based access control for minting and burning operations
 *         - Controlled token supply through authorized minters
 *         - Deflationary mechanism through burning for creator support
 *         - Full ERC20 compatibility for exchange integration
 *
 *         Architecture:
 *         - Inherits from OpenZeppelin's ERC20 for standard token functionality
 *         - Uses AccessControl for secure role management
 *         - MINTER_ROLE: Authorized addresses that can create new tokens
 *         - BURNER_ROLE: Authorized addresses that can destroy tokens
 */
contract FanToken is ERC20, AccessControl {
    /**
     * @dev Role identifier for addresses authorized to mint new tokens
     *      Only addresses with this role can call the mint() function
     */
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    /**
     * @dev Role identifier for addresses authorized to burn tokens
     *      Only addresses with this role can call the burn() function
     *      This role is typically granted to the ReputationManager contract
     */
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");

    /**
     * @dev Emitted when new tokens are minted
     * @param to The address that receives the newly minted tokens
     * @param amount The amount of tokens minted
     */
    event TokensMinted(address indexed to, uint256 amount);

    /**
     * @dev Emitted when tokens are burned
     * @param from The address whose tokens are burned
     * @param amount The amount of tokens burned
     */
    event TokensBurned(address indexed from, uint256 amount);

    /**
     * @dev Constructor initializes the ERC20 token and sets up access control
     * @param initialSupply The initial supply of tokens to mint to the deployer
     *
     * Sets up the token with name "Fan Token" and symbol "FAN"
     * Grants the deployer all roles for initial contract management
     * Optionally mints an initial supply if provided
     */
    constructor(uint256 initialSupply) ERC20("Fan Token", "FAN") AccessControl() {
        // Grant the deployer full administrative control
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        _grantRole(BURNER_ROLE, msg.sender);

        // Mint initial supply if specified
        if (initialSupply > 0) {
            _mint(msg.sender, initialSupply);
            emit TokensMinted(msg.sender, initialSupply);
        }
    }

    /**
     * @dev Overrides the supportsInterface function to handle both ERC20 and AccessControl interfaces
     * @param interfaceId The interface identifier to check
     * @return True if the interface is supported, false otherwise
     */
    function supportsInterface(bytes4 interfaceId) public view override(AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    /**
     * @dev Mints new tokens to a specified address
     * @param to The address that will receive the minted tokens
     * @param amount The amount of tokens to mint
     *
     * Requirements:
     * - The caller must have the MINTER_ROLE
     * - The recipient address cannot be the zero address
     *
     * Emits a TokensMinted event
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        require(to != address(0), "Cannot mint to zero address");
        _mint(to, amount);
        emit TokensMinted(to, amount);
    }

    /**
     * @dev Burns a specific amount of tokens from a specified address
     * @param from The address to burn tokens from
     * @param amount The amount of tokens to burn
     *
     * Requirements:
     * - The caller must have the BURNER_ROLE
     * - The source address cannot be the zero address
     * - The source address must have sufficient balance
     *
     * Emits a TokensBurned event
     *
     * Note: This function is typically called by the ReputationManager when fans
     *       support creators by burning their tokens
     */
    function burn(address from, uint256 amount) external onlyRole(BURNER_ROLE) {
        require(from != address(0), "Cannot burn from zero address");
        require(balanceOf(from) >= amount, "Insufficient balance to burn");
        _burn(from, amount);
        emit TokensBurned(from, amount);
    }
}
