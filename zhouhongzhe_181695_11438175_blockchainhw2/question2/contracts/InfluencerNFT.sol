// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title InfluencerNFT - ERC721 profile NFTs for creators
/// @author
/// @notice Each creator mints a unique profile NFT containing metadata (name, category, avatar URI).
/// @dev Uses OpenZeppelin ERC721URIStorage for token URIs and AccessControl for admin/oracle roles.

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Counters} from "@openzeppelin/contracts/utils/Counters.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

contract InfluencerNFT is ERC721URIStorage, AccessControl {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    /// @notice Maps creator address => tokenId (profile NFT)
    mapping(address => uint256) public creatorTokenId;




    /// @notice Information snapshot for easier off-chain indexing (redundant small fields to save gas vs large JSON)
    struct Profile {
        string name;
        string category;
        string avatarURI; // points to off-chain JSON or image
        uint256 tokenId;
    }
    mapping(uint256 => Profile) public profiles;//creator_addr ->profile

    /// Emitted when a creator mints a profile NFT
    event ProfileCreated(address indexed creator, uint256 indexed tokenId, string name, string category, string avatarURI);

    /// admin initial admin for the collection and role grantor
    constructor(address admin) ERC721("InfluencerProfile", "IFPRO") {
        require(admin != address(0), "admin-zero");
        _grantRole(DEFAULT_ADMIN_ROLE, admin);//default admin initialization
        _grantRole(ADMIN_ROLE, admin);
    }


    //need overriden !!!!
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721URIStorage, AccessControl) returns (bool)
     {
    return ERC721URIStorage.supportsInterface(interfaceId) || AccessControl.supportsInterface(interfaceId);
}


    function mintProfile(string calldata name, string calldata category, string calldata tokenURI) external {
        require(creatorTokenId[msg.sender] == 0, "already-has-profile");
        _tokenIdCounter.increment();
        uint256 newId = _tokenIdCounter.current();

        _safeMint(msg.sender, newId);
        _setTokenURI(newId, tokenURI);

        // store light on-chain snapshot
        profiles[newId] = Profile({
            name: name,
            category: category,
            avatarURI: tokenURI,
            tokenId: newId
        });

        creatorTokenId[msg.sender] = newId;//maintain mapping

        emit ProfileCreated(msg.sender, newId, name, category, tokenURI);
    }


    function adminUpdateTokenURI(uint256 tokenId, string calldata newUri) external onlyRole(ADMIN_ROLE) {
        require(ownerOf(tokenId)!=address(0), "token-not-exist");
        _setTokenURI(tokenId, newUri);
        // Also update snapshot
        profiles[tokenId].avatarURI = newUri;
    }


    function tokenOfCreator(address creator) external view returns (uint256) {
        return creatorTokenId[creator];
    }
}
