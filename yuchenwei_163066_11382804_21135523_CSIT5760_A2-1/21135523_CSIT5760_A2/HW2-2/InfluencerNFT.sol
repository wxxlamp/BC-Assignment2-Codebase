// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol"; // Import Counters for token ID management

/**
 * @title InfluencerNFT
 * @dev An ERC721 NFT contract that represents a creator's profile and tracks their influence score and tier.
 * Each creator mint an NFT that acts as their unique, verifiable profile on the blockchain.
 * The influence score and tier (Bronze, Silver, Gold) are dynamically updated based on community interaction.
 */
contract InfluencerNFT is ERC721, ERC721URIStorage, Ownable {
    // Tier levels representing the creator's influence
    enum Tier { None, Bronze, Silver, Gold }
    
    // Use OpenZeppelin's Counters to manage token IDs
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter; // Counter to generate unique token IDs

    /**
     * @dev Structure to hold creator's profile data.
     * @param name The creator's display name.
     * @param category The category of content the creator produces (e.g., Music, Gaming, Art).
     * @param score The creator's influence score, which increases with fan support.
     * @param currentTier The current tier level based on the influence score.
     */
    struct CreatorProfile {
        string name;
        string category;
        uint256 score;
        Tier currentTier;
    }

    // Mapping from creator's address to their profile data
    mapping(address => CreatorProfile) private _creatorProfiles;
    // Mapping from token ID to the address of the creator who owns it
    mapping(uint256 => address) private _tokenIdToCreator;
    // Mapping from creator's address to their NFT token ID (for efficient lookup)
    mapping(address => uint256) private _creatorToTokenId;  
    
    // Threshold scores required to reach each tier
    uint256 public bronzeThreshold = 1000;
    uint256 public silverThreshold = 5000;
    uint256 public goldThreshold = 10000;
    
    // Mapping to track addresses authorized to update scores (e.g., ReputationManager)
    mapping(address => bool) public trustedCallers;

    // Events
    /**
     * @dev Emitted when a new creator registers and mints their profile NFT.
     * @param creator The address of the creator.
     * @param tokenId The ID of the minted NFT.
     * @param name The creator's display name.
     * @param category The creator's content category.
     */
    event CreatorRegistered(
        address indexed creator,
        uint256 tokenId,
        string name,
        string category
    );

    /**
     * @dev Emitted when a creator's tier level is updated.
     * @param creator The address of the creator.
     * @param tokenId The ID of the creator's NFT.
     * @param newTier The new tier level achieved.
     */
    event TierUpdated(address indexed creator, uint256 tokenId, Tier newTier);

    /**
     * @dev Constructor initializes the NFT collection with a name and symbol.
     * Sets the contract deployer as the initial owner and starts the token ID counter at 1.
     */
    constructor() ERC721("InfluencerNFT", "iNFT") Ownable(msg.sender) {
        _tokenIdCounter.increment(); // Start token IDs from 1 instead of 0
    }

    /**
     * @dev Overrides the supportsInterface function to include ERC721URIStorage.
     * This is required to correctly implement the EIP-165 standard for interface detection.
     * @param interfaceId The ID of the interface to check.
     * @return True if the contract supports the interface, false otherwise.
     */
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721, ERC721URIStorage) returns (bool) {
        return ERC721.supportsInterface(interfaceId) || ERC721URIStorage.supportsInterface(interfaceId);
    }

    /**
     * @dev Allows the contract owner to add or remove trusted callers.
     * Trusted callers (e.g., the ReputationManager contract) are authorized to update creator scores.
     * @param caller The address to set as trusted or untrusted.
     * @param trusted Boolean indicating if the address should be trusted (true) or not (false).
     */
    function setTrustedCaller(address caller, bool trusted) external onlyOwner {
        trustedCallers[caller] = trusted;
    }

    /**
     * @dev Allows a trusted caller to update a creator's influence score.
     * This function is the entry point for score updates from external systems.
     * @param creator The address of the creator whose score is being updated.
     * @param newScore The new influence score (must be higher than the current score).
     */
    function updateScore(address creator, uint256 newScore) external {
        require(trustedCallers[msg.sender], "InfluencerNFT: caller is not trusted");
        _updateScore(creator, newScore);
    }

    /**
     * @dev Overrides the tokenURI function from ERC721 to use the implementation from ERC721URIStorage.
     * This function returns the metadata URI associated with a token ID.
     * @param tokenId The ID of the token to get the URI for.
     * @return The metadata URI string.
     */
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId); // Delegate to ERC721URIStorage's implementation
    }

    /**
     * @dev Allows a new creator to register by minting their unique profile NFT.
     * The creator must provide a name, category, and a URI pointing to their off-chain metadata.
     * @param name The creator's display name.
     * @param category The creator's content category.
     * @param metadataURI The URI (e.g., IPFS hash) pointing to the creator's profile metadata.
     * @return The ID of the newly minted NFT.
     */
    function registerCreator(
        string memory name,
        string memory category,
        string memory metadataURI  
    ) external returns (uint256) {
        require(bytes(name).length > 0, "InfluencerNFT: name cannot be empty");
        require(bytes(category).length > 0, "InfluencerNFT: category cannot be empty");

        uint256 tokenId = _tokenIdCounter.current();
        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, metadataURI);

        // Initialize the creator's profile with default values (score = 0, tier = None)
        _creatorProfiles[msg.sender] = CreatorProfile({
            name: name,
            category: category,
            score: 0,
            currentTier: Tier.None
        });

        // Update the mappings for quick lookup
        _tokenIdToCreator[tokenId] = msg.sender;
        _creatorToTokenId[msg.sender] = tokenId;  
        
        emit CreatorRegistered(msg.sender, tokenId, name, category);
        
        _tokenIdCounter.increment(); // Increment counter for next mint
        return tokenId;
    }

    /**
     * @dev Internal function that actually updates the creator's score and checks for tier changes.
     * This function ensures the score can only increase, preventing score manipulation.
     * @param creator The address of the creator.
     * @param newScore The new influence score.
     */
    function _updateScore(address creator, uint256 newScore) internal {
        CreatorProfile storage profile = _creatorProfiles[creator];
        require(profile.score <= newScore, "InfluencerNFT: score can only increase");

        profile.score = newScore;
        _updateTier(creator); // Check if the new score qualifies for a tier upgrade
    }

    /**
     * @dev Private helper function that updates a creator's tier based on their current score.
     * Compares the score against the tier thresholds and updates the tier if necessary.
     * Emits a TierUpdated event if the tier changes.
     * @param creator The address of the creator.
     */
    function _updateTier(address creator) private {
        CreatorProfile storage profile = _creatorProfiles[creator];
        Tier oldTier = profile.currentTier;

        // Determine the new tier based on the current score
        if (profile.score >= goldThreshold) {
            profile.currentTier = Tier.Gold;
        } else if (profile.score >= silverThreshold) {
            profile.currentTier = Tier.Silver;
        } else if (profile.score >= bronzeThreshold) {
            profile.currentTier = Tier.Bronze;
        } else {
            profile.currentTier = Tier.None;
        }

        // If the tier has changed, emit an event
        if (oldTier != profile.currentTier) {
            uint256 tokenId = _getTokenIdForCreator(creator);
            emit TierUpdated(creator, tokenId, profile.currentTier);
        }
    }

    /**
     * @dev Private helper function to get the NFT token ID associated with a creator.
     * Uses the _creatorToTokenId mapping for O(1) lookup efficiency.
     * @param creator The address of the creator.
     * @return The token ID of the creator's NFT.
     */
    function _getTokenIdForCreator(address creator) private view returns (uint256) {
        require(_creatorToTokenId[creator] != 0, "InfluencerNFT: creator not found");
        return _creatorToTokenId[creator];  // Efficient O(1) lookup
    }

    // Query Functions
    /**
     * @dev Public function to get a creator's full profile data.
     * @param creator The address of the creator.
     * @return The CreatorProfile struct containing the creator's data.
     */
    function getCreatorProfile(address creator)
        external
        view
        returns (CreatorProfile memory)
    {
        return _creatorProfiles[creator];
    }

    /**
     * @dev Public function to get the NFT token ID associated with a creator.
     * @param creator The address of the creator.
     * @return The token ID of the creator's NFT.
     */
    function getTokenIdForCreator(address creator)
        external
        view
        returns (uint256)
    {
        return _getTokenIdForCreator(creator);
    }

    /**
     * @dev Allows the contract owner to update the tier thresholds.
     * Thresholds must be set in increasing order (Bronze < Silver < Gold).
     * @param newBronze The new threshold for Bronze tier.
     * @param newSilver The new threshold for Silver tier.
     * @param newGold The new threshold for Gold tier.
     */
    function setThresholds(
        uint256 newBronze,
        uint256 newSilver,
        uint256 newGold
    ) external onlyOwner {
        require(
            newBronze < newSilver && newSilver < newGold,
            "InfluencerNFT: invalid threshold order"
        );
        bronzeThreshold = newBronze;
        silverThreshold = newSilver;
        goldThreshold = newGold;
    }
}