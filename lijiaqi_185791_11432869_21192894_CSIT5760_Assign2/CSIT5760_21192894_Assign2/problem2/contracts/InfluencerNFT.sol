// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "./FanToken.sol";

// This contract is used for creator registration, creation, and fan application for airdrops, as well as level update display
contract InfluencerNFT is ERC721, Ownable {
    using Strings for uint256;

    // Tier levels for creators
    enum Tier { Bronze, Silver, Gold, Platinum, Diamond }

    // Creator management mappings
    mapping(uint256 => address) public tokenIdToCreator;        // Maps NFT token ID to creator address
    mapping(address => bool) public creators;                   // Tracks if an address is a registered creator
    mapping(address => uint256) public creatorToTokenId;        // Maps creator address to their NFT token ID
    mapping(uint256 => string) private _tokenURIs;              // Stores metadata URI for each token

    // Tier status storage
    mapping(address => Tier) public creatorTiers;               // Current tier of each creator
    

    // Airdrop structure: supports multiple airdrops per creator
    struct Airdrop {
        bool active;                // Whether the airdrop is active
        uint16 supply;              // Total number of NFTs available in this airdrop
        uint16 claimed;             // Number of NFTs already claimed
        uint256 cost;               // Cost in FanToken required to claim (0 = free)
        string metadataURI;         // Metadata URI for the airdropped NFT
        uint256 createdTime;        // Timestamp when the airdrop was created
    }

    // Stores all airdrops for each creator (indexed by creator's token ID)
    mapping(uint256 => Airdrop[]) public creatorAirdrops;

    // Tracks whether a fan has claimed a specific airdrop
    // Format: hasClaimedAirdrop[creatorTokenId][airdropIndex][fanAddress]
    mapping(uint256 => mapping(uint256 => mapping(address => bool))) public hasClaimedAirdrop;

    // Reference to the FanToken contract
    FanToken public fanToken;
    uint256 private _nextTokenId;  // Next available token ID for minting

    // Events
    event CreatorRegistered(address creator, uint256 tokenId, string metadataURI, uint256 timestamp);
    event NFTAirdropped(address creator, address fan, uint256 tokenId, uint256 airdropIndex, uint256 timestamp);
    event AirdropCreated(uint256 creatorTokenId, uint256 airdropIndex, uint16 supply, string metadataURI, uint256 cost, uint256 timestamp);
    event AirdropClaimed(address fan, uint256 creatorTokenId, uint256 airdropIndex, uint256 airdropTokenId, uint256 timestamp);
    event TierUpdated(address creator, Tier oldTier, Tier newTier, uint256 timestamp);
    event FanTokenUpdated(address oldToken, address newToken, uint256 timestamp);

    // Modifier to restrict access to registered creators only
    modifier onlyCreator() {
        require(creators[msg.sender], "InfluencerNFT: address is not a registered creator");
        _;
    }

    
    constructor() ERC721("InfluencerNFT", "INF") Ownable(msg.sender) {
        _nextTokenId = 1;
    }

    function setFanToken(address fanToken_) external onlyOwner {
        require(fanToken_ != address(0), "InfluencerNFT: fanToken cannot be zero address");
        address oldToken = address(fanToken);
        fanToken = FanToken(fanToken_);
        emit FanTokenUpdated(oldToken, fanToken_, block.timestamp);
    }

    // Register a new creator with a unique NFT and metadata
    function registerCreator(string memory metadataURI) external {
        require(!creators[msg.sender], "InfluencerNFT: creator already registered");
        require(bytes(metadataURI).length > 0, "InfluencerNFT: metadataURI cannot be empty");

        uint256 tokenId = _nextTokenId;
        _nextTokenId++;

        tokenIdToCreator[tokenId] = msg.sender;
        creatorToTokenId[msg.sender] = tokenId;
        creators[msg.sender] = true;
        _tokenURIs[tokenId] = metadataURI;
        creatorTiers[msg.sender] = Tier.Bronze;

        _mint(msg.sender, tokenId);
        emit CreatorRegistered(msg.sender, tokenId, metadataURI, block.timestamp);
    }


    // Create a new NFT airdrop campaign for fans
    // @return airdropIndex Index of the newly created airdrop
    function createAirdrop(uint16 supply, string memory metadataURI, uint256 cost) external onlyCreator returns (uint256) {
        require(supply > 0, "InfluencerNFT: supply must be greater than 0");
        require(bytes(metadataURI).length > 0, "InfluencerNFT: metadataURI cannot be empty");

        uint256 creatorTokenId = creatorToTokenId[msg.sender];

        Airdrop memory newAirdrop = Airdrop({
            active: true,
            supply: supply,
            claimed: 0,
            cost: cost,
            metadataURI: metadataURI,
            createdTime: block.timestamp
        });

        uint256 airdropIndex = creatorAirdrops[creatorTokenId].length;
        creatorAirdrops[creatorTokenId].push(newAirdrop);

        emit AirdropCreated(creatorTokenId, airdropIndex, supply, metadataURI, cost, block.timestamp);
        return airdropIndex;
    }

    // Allow a fan to claim an NFT from a specific airdrop
    // @param creatorTokenId Token ID of the creator who launched the airdrop
    // @param airdropIndex Index of the airdrop within the creator's list
    function claimNFTAirdrop(uint256 creatorTokenId, uint256 airdropIndex) external {
        require(creatorAirdrops[creatorTokenId].length > airdropIndex, "InfluencerNFT: airdrop does not exist");

        Airdrop storage airdrop = creatorAirdrops[creatorTokenId][airdropIndex];
        require(airdrop.active, "InfluencerNFT: airdrop not active");
        require(!hasClaimedAirdrop[creatorTokenId][airdropIndex][msg.sender], "InfluencerNFT: already claimed airdrop");
        require(airdrop.claimed < airdrop.supply, "InfluencerNFT: airdrop supply exhausted");

        address creator = tokenIdToCreator[creatorTokenId];
        require(creator != address(0), "InfluencerNFT: invalid creator token ID");

        // Transfer FanToken payment to creator (if cost > 0)
        if (airdrop.cost > 0) {
            require(fanToken.transferFrom(msg.sender, creator, airdrop.cost), "FanToken payment failed");
        }

        hasClaimedAirdrop[creatorTokenId][airdropIndex][msg.sender] = true;
        airdrop.claimed++;
        uint256 airdropTokenId = _nextTokenId;
        _nextTokenId++;
        _tokenURIs[airdropTokenId] = airdrop.metadataURI;
        _mint(msg.sender, airdropTokenId);

        emit AirdropClaimed(msg.sender, creatorTokenId, airdropIndex, airdropTokenId, block.timestamp);
        emit NFTAirdropped(creator, msg.sender, airdropTokenId, airdropIndex, block.timestamp);
    }

    // Get the total number of airdrops created by a specific creator
    function getAirdropCount(uint256 creatorTokenId) external view returns (uint256) {
        return creatorAirdrops[creatorTokenId].length;
    }

    // Retrieve detailed info about a specific airdrop
    function getAirdropInfo(uint256 creatorTokenId, uint256 airdropIndex) external view returns (
        bool active,
        uint16 supply,
        uint16 claimed,
        uint256 cost,
        string memory metadataURI,
        uint256 createdTime
    ) {
        require(creatorAirdrops[creatorTokenId].length > airdropIndex, "InfluencerNFT: airdrop does not exist");

        Airdrop storage airdrop = creatorAirdrops[creatorTokenId][airdropIndex];
        active = airdrop.active;
        supply = airdrop.supply;
        claimed = airdrop.claimed;
        cost = airdrop.cost;
        metadataURI = airdrop.metadataURI;
        createdTime = airdrop.createdTime;
    }

    // Get info for all airdrops of a creator
    function getAllAirdrops(uint256 creatorTokenId) external view returns (
        uint256[] memory indices,
        bool[] memory activeStatus,
        uint16[] memory supplies,
        uint16[] memory claimedCounts,
        uint256[] memory costs
    ) {
        uint256 count = creatorAirdrops[creatorTokenId].length;
        indices = new uint256[](count);
        activeStatus = new bool[](count);
        supplies = new uint16[](count);
        claimedCounts = new uint16[](count);
        costs = new uint256[](count);

        for (uint256 i = 0; i < count; i++) {
            Airdrop storage airdrop = creatorAirdrops[creatorTokenId][i];
            indices[i] = i;
            activeStatus[i] = airdrop.active;
            supplies[i] = airdrop.supply;
            claimedCounts[i] = airdrop.claimed;
            costs[i] = airdrop.cost;
        }
    }

    // Convert Tier enum to human-readable string
    function getTierName(Tier tier) public pure returns (string memory) {
        if (tier == Tier.Diamond) return "Diamond";
        if (tier == Tier.Platinum) return "Platinum";
        if (tier == Tier.Gold) return "Gold";
        if (tier == Tier.Silver) return "Silver";
        return "Bronze";
    }

    // Update a creator's tier level (admin or off-chain system call)
    function updateCreatorTier(address creator, Tier newTier) external {
        require(creators[creator], "InfluencerNFT: creator not registered");

        Tier oldTier = creatorTiers[creator];
        if (oldTier != newTier) {
            creatorTiers[creator] = newTier;
            emit TierUpdated(creator, oldTier, newTier, block.timestamp);
        }
    }

    // Get complete basic info of a registered creator
    function getCreatorBasicInfo(address creator) external view returns (
        uint256 tokenId,
        string memory metadataURI,
        Tier tier,
        string memory tierName
    ) {
        require(creators[creator], "InfluencerNFT: creator not registered");
        tokenId = creatorToTokenId[creator];
        metadataURI = _tokenURIs[tokenId];
        tier = creatorTiers[creator];
        tierName = getTierName(tier);
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        return _tokenURIs[tokenId];
    }

}