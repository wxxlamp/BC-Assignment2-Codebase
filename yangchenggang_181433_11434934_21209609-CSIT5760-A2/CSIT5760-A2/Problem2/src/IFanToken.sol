// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IFanToken
 * @dev Interface for the FanToken ERC20 contract used in the influencer ecosystem
 * @notice This interface defines the essential functions of the FanToken contract that enables
 *         fans to support creators. The token operates as a utility token within the platform
 *         and can be transferred, burned, and used to boost creator reputation scores.
 *
 *         Key functionality:
 *         - Standard ERC20 token operations
 *         - Controlled burning mechanism (requires BURNER_ROLE)
 *         - Integration with the reputation system for creator support
 */
interface IFanToken {
    /**
     * @dev Transfers tokens from one address to another
     * @param from The address to transfer tokens from
     * @param to The address to transfer tokens to
     * @param amount The amount of tokens to transfer
     * @return True if the transfer was successful
     *
     * Requirements:
     * - The caller must have allowance to spend tokens from the 'from' address
     * - The 'from' address must have sufficient balance
     * - The 'to' address cannot be the zero address
     */
    function transferFrom(address from, address to, uint256 amount) external returns (bool);

    /**
     * @dev Burns (destroys) a specific amount of tokens from an address
     * @param from The address to burn tokens from
     * @param amount The amount of tokens to burn
     *
     * Requirements:
     * - The caller must have the BURNER_ROLE
     * - The 'from' address cannot be the zero address
     * - The 'from' address must have sufficient balance
     *
     * Emits a TokensBurned event (defined in the implementation)
     */
    function burn(address from, uint256 amount) external;

    /**
     * @dev Returns the token balance of a specific account
     * @param account The address to query the balance of
     * @return The amount of tokens held by the account
     */
    function balanceOf(address account) external view returns (uint256);
}
