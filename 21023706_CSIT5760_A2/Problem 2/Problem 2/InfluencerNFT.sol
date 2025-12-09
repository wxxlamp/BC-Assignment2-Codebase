// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.0/contracts/token/ERC721/ERC721.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.0/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.9.0/contracts/access/Ownable.sol";

contract InfluencerNFT is ERC721URIStorage, Ownable {

    enum Tier { Bronze, Silver, Gold }

    struct CreatorProfile {
        string name;
        string category;
        uint256 influenceScore;
        Tier tier;
        uint256 tokenId;
    }

    uint256 private _tokenIdCounter;
    mapping(address => CreatorProfile) private creators;
    mapping(address => bool) private isCreator;

    uint256 private constant SILVER_THRESHOLD = 10000;
    uint256 private constant GOLD_THRESHOLD  = 50000;

    // Manager address - NOT immutable anymore, so we can set it later
    address public manager;

    event CreatorRegistered(address indexed creator, uint256 tokenId, string name);
    event InfluenceUpdated(address indexed creator, uint256 newScore, string tier);
    event TierUpgraded(address indexed creator, string newTier);

    // Constructor: No manager arg needed initially
    constructor() ERC721("InfluencerNFT", "INFT") Ownable() {
        // Manager is initially empty (address(0)) or the deployer
    }

    // --- MANUAL LINKING FUNCTION ---
    function setManager(address _manager) external onlyOwner {
        manager = _manager;
    }

    modifier onlyManagerContract() {
        require(msg.sender == manager, "Caller is not the manager contract");
        _;
    }

    function registerCreator(string memory name, string memory category, string memory tokenURI) external {
        require(!isCreator[msg.sender], "Already registered");
        // Remove the check preventing manager from registering if you want easier testing
        // require(msg.sender != manager, "Manager cannot register"); 

        uint256 tokenId = _tokenIdCounter++;
        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);

        creators[msg.sender] = CreatorProfile({
            name: name,
            category: category,
            influenceScore: 0,
            tier: Tier.Bronze,
            tokenId: tokenId
        });
        isCreator[msg.sender] = true;
        emit CreatorRegistered(msg.sender, tokenId, name);
    }

    function updateInfluenceScore(address creator, uint256 points) external {
        require(isCreator[creator], "Not a creator");
        require(points > 0, "Points must be > 0");

        CreatorProfile storage profile = creators[creator];
        profile.influenceScore += points;

        Tier oldTier = profile.tier;
        Tier newTier = _calculateTier(profile.influenceScore);

        if (newTier > oldTier) {
            profile.tier = newTier;
            emit TierUpgraded(creator, _tierToString(newTier));
        }
        emit InfluenceUpdated(creator, profile.influenceScore, _tierToString(newTier));
    }

    function _calculateTier(uint256 score) internal pure returns (Tier) {
        if (score >= GOLD_THRESHOLD)  return Tier.Gold;
        if (score >= SILVER_THRESHOLD) return Tier.Silver;
        return Tier.Bronze;
    }

    function _tierToString(Tier tier) internal pure returns (string memory) {
        if (tier == Tier.Gold)   return "Gold";
        if (tier == Tier.Silver) return "Silver";
        return "Bronze";
    }

    // Views
    function getCreatorProfile(address creator) external view returns (string memory, string memory, uint256, string memory, uint256) {
        CreatorProfile memory p = creators[creator];
        return (p.name, p.category, p.influenceScore, _tierToString(p.tier), p.tokenId);
    }
    
    function checkIsCreator(address addr) external view returns (bool) { return isCreator[addr]; }
}
