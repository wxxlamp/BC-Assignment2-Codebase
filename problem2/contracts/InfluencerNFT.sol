// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

// Interface to interact with ReputationManager contract
interface IReputationManager {
    function getScore(address creator) external view returns (uint256);
    function getTier(address creator) external view returns (string memory);
}

//inherit ERC721URIStorage to store data on IPFS
contract InfluencerNFT is ERC721URIStorage, AccessControl {
    // Define role identifiers using keccak256 hashes
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    // Struct to hold lightweight creator profile data
    struct Profile {
        string name;        //name
        string category;    //Category/genre of creator
        string avatarURI;   // IPFS URI pointing to avatar image or metadata
        uint256 tokenId;   // NFT token ID associated with this profile
    }

    // Mapping from creator address to their profile struct
    mapping(address => Profile) public profiles;
    // Mapping from tokenId to creator address
    mapping(uint256 => address) public tokenCreator;

    //ReputationManager contract -- reputation manager
    IReputationManager public reputation;

    //token IDs
    uint256 private _globalTokenId = 1;

    // Events for off-chain analytics and dashboards
    event ProfileMinted(address indexed creator, uint256 indexed tokenId, string name, string category, string avatarURI);
    event TierSynced(address indexed creator, uint256 indexed tokenId, string tier, uint256 score);

    constructor(address admin, address reputationManager) ERC721("Influencer Profile", "INF"){    
        // set admin roles and address to ReputationManager
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(MINTER_ROLE, admin);
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        reputation = IReputationManager(reputationManager);
    }
    // Allow admin to update the ReputationManager contract address
    function setReputationManager(address reputationManager) external onlyRole(DEFAULT_ADMIN_ROLE){
        reputation = IReputationManager(reputationManager);
    }

    //need to be a minter before mint profile, need to be granted by default admin
    //mint a NFT profile for oneself, only minter can mint 
    function mintProfile(   address creator,
                            string calldata name,
                            string calldata category,
                            string calldata avatarURI,
                            string calldata tokenURI) external onlyRole(MINTER_ROLE) returns (uint256 tokenId) {
        require(profiles[creator].tokenId == 0, "Profile exists");

        tokenId = _globalTokenId++;
        //mint
        _safeMint(creator, tokenId);
        _setTokenURI(tokenId, tokenURI);
        //record in struct
        profiles[creator] = Profile({
            name: name,
            category: category,
            avatarURI: avatarURI,
            tokenId: tokenId});

        tokenCreator[tokenId] = creator;

        emit ProfileMinted(creator, tokenId, name, category, avatarURI);
        _syncTier(creator);

        return tokenId;
    }
  // Update avatar URI (IPFS pointer) — allowed by creator or admin
    function updateAvatarURI(address creator, string calldata newAvatarURI) external{
        require(msg.sender == creator || hasRole(ADMIN_ROLE, msg.sender),"Not authorized");
        require(profiles[creator].tokenId != 0, "No profile");
        profiles[creator].avatarURI = newAvatarURI;
    }

    //used for updators to publish their tier
    function syncTier() external {
        _syncTier(msg.sender);
    }
    
    //query ReputationManager and emit TierSynced event
    function _syncTier(address creator) internal {
        uint256 tokenId = profiles[creator].tokenId;
        if (tokenId == 0) return;
        uint256 score = reputation.getScore(creator);
        string memory tier = reputation.getTier(creator);
        emit TierSynced(creator, tokenId, tier, score);
    }

    // Soulbound-style: block transfers (from != 0 and to != 0), allow mint/burn
    // not allowed to transfer Profile to others
    function _update(address to, uint256 tokenId, address auth) internal virtual override returns (address from) {
        from = super._update(to, tokenId, auth);
        if (from != address(0) && to != address(0)) {
            revert("Profile NFTs are non-transferable");
        }
        return from;
    }

    // Resolve multiple inheritance for ERC165
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721URIStorage, AccessControl) returns (bool){
        return super.supportsInterface(interfaceId);
    }
}
