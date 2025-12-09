// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/token/ERC721/ERC721.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/access/Ownable.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v5.0.2/contracts/utils/Strings.sol";

interface IReputationManager {
    function scoreOf(address creator) external view returns (uint256);
    function tierOf(address creator) external view returns (string memory);
}

contract InfluencerNFT is ERC721, Ownable {
    using Strings for uint256;

    struct Profile {
        string creatorName;   
        string category;      
        string avatarURI;     
        bool exists;
    }

    // one NFT per creator address
    mapping(address => uint256) public tokenIdOf;
    mapping(uint256 => Profile) private profiles;

    uint256 private nextId = 1;

    IReputationManager public repManager;

    error AlreadyRegistered();
    error NotRegistered();
    error ZeroAddress();
    error EmptyField();

    constructor(address _repManager)
        ERC721("Influencer Profile NFT", "INFLU")
        Ownable(msg.sender)
    {
        if (_repManager == address(0)) revert ZeroAddress();
        repManager = IReputationManager(_repManager);
    }

    /// @notice Register as creator and mint one profile NFT.
    function registerCreator(
        string calldata creatorName,
        string calldata category,
        string calldata avatarURI
    ) external {
        if (tokenIdOf[msg.sender] != 0) revert AlreadyRegistered();
        if (
            bytes(creatorName).length == 0 ||
            bytes(category).length == 0 ||
            bytes(avatarURI).length == 0
        ) revert EmptyField();

        uint256 id = nextId++;
        tokenIdOf[msg.sender] = id;
        profiles[id] = Profile({
            creatorName: creatorName,
            category: category,
            avatarURI: avatarURI,
            exists: true
        });

        _safeMint(msg.sender, id);
    }

    /// @notice Update avatar/category/name (only owner of NFT).
    function updateProfile(
        string calldata creatorName,
        string calldata category,
        string calldata avatarURI
    ) external {
        uint256 id = tokenIdOf[msg.sender];
        if (id == 0) revert NotRegistered();
        if (ownerOf(id) != msg.sender) revert NotRegistered();

        if (
            bytes(creatorName).length == 0 ||
            bytes(category).length == 0 ||
            bytes(avatarURI).length == 0
        ) revert EmptyField();

        Profile storage p = profiles[id];
        p.creatorName = creatorName;
        p.category = category;
        p.avatarURI = avatarURI;
    }

    /// @notice Read profile metadata by creator address.
    function getProfile(address creator) external view returns (Profile memory) {
        uint256 id = tokenIdOf[creator];
        if (id == 0) revert NotRegistered();
        return profiles[id];
    }

    /// @notice Convenience getters for score/tier from manager.
    function getScore(address creator) external view returns (uint256) {
        return repManager.scoreOf(creator);
    }

    function getTier(address creator) external view returns (string memory) {
        return repManager.tierOf(creator);
    }

    /// @dev tokenURI returns avatarURI (could be IPFS JSON)
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
    _requireOwned(tokenId);  

    return profiles[tokenId].avatarURI;
}

}

library AddressLib {
    function isZero(address a) internal pure returns (bool) {
        return a == address(0);
    }
}
