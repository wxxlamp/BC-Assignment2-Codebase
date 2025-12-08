// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IInfluencerNFT
 * @dev Interface for the InfluencerNFT contract that manages creator profiles as NFTs
 * @notice This interface defines the core functionality for minting creator NFTs that represent
 *         influencer profiles on the platform. Each creator gets a unique NFT that stores their
 *         profile information including name, category, and avatar URI.
 */
interface IInfluencerNFT {
    /**
     * @dev Mints a new NFT representing a creator profile
     * @param creator The address of the creator who will own the NFT
     * @param name The display name of the creator
     * @param category The category or niche of the creator (e.g., "gaming", "beauty", "tech")
     * @param avatarUri The URI pointing to the creator's avatar image or metadata
     * @return The token ID of the newly minted NFT
     *
     * Emits a CreatorRegistered event (defined in the implementation)
     *
     * Requirements:
     * - The caller must have the MINTER_ROLE
     * - The creator address must not be already registered
     * - All string parameters must be non-empty
     */
    function mintCreator(address creator, string memory name, string memory category, string memory avatarUri)
        external
        returns (uint256);
}
