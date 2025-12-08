// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title InfluencerNFT
 * @dev ERC721 NFT contract representing creator profiles in the influencer ecosystem
 * @notice This contract mints unique NFTs for each creator, storing their profile information
 *         and serving as the foundation for the reputation and token economy system.
 *
 *         Key Features:
 *         - Each creator gets exactly one NFT representing their profile
 *         - Profile data includes name, category, and avatar URI
 *         - Role-based access control for secure minting operations
 *         - Integration with the reputation system through token IDs
 *
 *         Architecture:
 *         - Inherits from OpenZeppelin's ERC721 for standard NFT functionality
 *         - Uses AccessControl for role-based permissions
 *         - Maps creator addresses to token IDs for efficient lookup
 *         - Stores creator profile metadata on-chain
 */
contract InfluencerNFT is ERC721, AccessControl {
    /**
     * @dev Overrides the supportsInterface function to handle both ERC721 and AccessControl interfaces
     * @param interfaceId The interface identifier to check
     * @return True if the interface is supported, false otherwise
     */
    function supportsInterface(bytes4 interfaceId) public view override(ERC721, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    // Role for minting NFTs
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    /**
     * @notice OpenZeppelin v5 removed the Counters utility, so we implement our own counter
     * @dev We start token IDs at 1 so that `0` can be used as the "not-registered" sentinel value
     *      This allows for efficient checks on whether an address has been registered
     */
    uint256 private _tokenIdCounter = 1;

    /**
     * @dev Struct storing creator profile information
     * @param name The display name of the creator
     * @param category The content category or niche (e.g., "gaming", "beauty", "tech")
     * @param avatarURI The URI pointing to the creator's avatar image or metadata
     */
    struct CreatorProfile {
        string name;
        string category;
        string avatarURI;
    }

    /**
     * @dev Mapping from token ID to creator profile information
     *      Allows retrieval of complete profile data given an NFT token ID
     */
    mapping(uint256 => CreatorProfile) public tokenIdToProfile;

    /**
     * @dev Mapping from creator address to their token ID
     *      Uses 0 as the "not-registered" sentinel value for efficiency
     *      Enables quick lookup to check if a creator is registered
     */
    mapping(address => uint256) public addressToTokenId;

    /**
     * @dev Emitted when a new creator is registered and an NFT is minted
     * @param creator The address of the newly registered creator
     * @param tokenId The token ID of the newly minted NFT
     * @param name The creator's display name
     * @param category The creator's content category
     * @param avatarURI The URI pointing to the creator's avatar
     */
    event CreatorRegistered(
        address indexed creator, uint256 indexed tokenId, string name, string category, string avatarURI
    );

    /**
     * @dev Internal function to safely mint an NFT to a receiver
     * @param receiver The address that will receive the minted NFT
     * @return The token ID of the newly minted NFT
     *
     * Uses the internal counter to assign sequential token IDs
     */
    function safeMint(address receiver) internal returns (uint256) {
        uint256 tokenId = _tokenIdCounter;
        _safeMint(receiver, tokenId);
        _tokenIdCounter += 1;
        return tokenId;
    }

    /**
     * @dev Constructor initializes the ERC721 and AccessControl contracts
     *      Sets up the contract with name "InfluencerNFT" and symbol "INFT"
     *      Grants the deployer the default admin role for contract management
     */
    constructor()
        ERC721("InfluencerNFT", "INFT") // ERC721 constructor
        AccessControl()
    {
        // Grant the deployer the default admin role
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    /**
     * @dev Mints a new creator NFT with profile information
     * @param creator The address that will own the NFT and represent the creator
     * @param name The display name of the creator
     * @param category The content category or niche of the creator
     * @param avatarUri The URI pointing to the creator's avatar image or metadata
     * @return The token ID of the newly minted NFT
     *
     * Requirements:
     * - The caller must have the MINTER_ROLE
     * - The creator address must not be already registered (addressToTokenId[creator] == 0)
     *
     * Emits a CreatorRegistered event
     */
    function mintCreator(address creator, string memory name, string memory category, string memory avatarUri)
        external
        onlyRole(MINTER_ROLE)
        returns (uint256)
    {
        require(addressToTokenId[creator] == 0, "Creator already registered");

        uint256 tokenId = safeMint(creator);
        addressToTokenId[creator] = tokenId;
        tokenIdToProfile[tokenId] = CreatorProfile({name: name, category: category, avatarURI: avatarUri});

        emit CreatorRegistered(creator, tokenId, name, category, avatarUri);
        return tokenId;
    }
}
