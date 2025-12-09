// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "./InfluencerNFT.sol"; 
import "./FanToken.sol";

contract ReputationManager {
    InfluencerNFT public immutable influencerNFT;
    FanToken public immutable fanToken;

    address public admin;
    mapping(address => bool) public isOracle;

    event InfluenceUpdated(
        address indexed creator,
        uint256 indexed tokenId,
        uint256 newScore,
        uint256 newTier
    );

    event InfluenceIncreased(
        uint256 indexed tokenId,
        uint256 newScore
    );

    event OracleAdded(address indexed oracle);

    modifier onlyAdmin() {
        require(msg.sender == admin, "ReputationManager: admin only");
        _;
    }

    modifier onlyAdminOrOracle() {
        require(
            msg.sender == admin || isOracle[msg.sender],
            "ReputationManager: not authorized"
        );
        _;
    }

    constructor(address _nftContract, address payable _fanToken) {
        require(_nftContract != address(0) && _fanToken != address(0), "Zero NFT address");
        influencerNFT = InfluencerNFT(_nftContract);
        fanToken = FanToken(_fanToken);
        admin = msg.sender;
    }

    function addOracle(address oracle) external onlyAdmin {
        require(oracle != address(0), "Zero address");
        isOracle[oracle] = true;
        emit OracleAdded(oracle);
    }

    /**
     * @dev Record a social interaction: +5 to influence score.
     */
    function recordInteraction(uint256 tokenId) external onlyAdminOrOracle {
        _requireTokenExists(tokenId);
        uint256 score = influencerNFT.increaseScore(tokenId, 5);
        uint256 tierOld = (score - 5) / 20;
        uint256 tierNew = score / 20;
        if (tierOld != tierNew) {
            influencerNFT.increaseTier(tokenId);
        }
        emit InfluenceIncreased(tokenId, score);
    }

    /**
     * @dev Fans use FanToken to buy score to someone.
     */
    function buyScoreTo(uint256 amount, uint256 toTokenId) external {
        require(amount <= 20, "amount can not larger than 20");
        require(fanToken.balanceOf(msg.sender) >= amount, "You do not have enough fan token.");
        _requireTokenExists(toTokenId);
        fanToken.deduct(msg.sender, amount);
        uint256 score = influencerNFT.increaseScore(toTokenId, amount);
        uint256 tierOld = (score - 5) / 20;
        uint256 tierNew = score / 20;
        if (tierOld != tierNew) {
            influencerNFT.increaseTier(toTokenId);
        }
        emit InfluenceIncreased(toTokenId, score);
    }

    /**
     * @dev Set an arbitrary score. Tier = score / 20.
     *      This works because we don't need to read old value.
     */
    function updateScore(uint256 tokenId, uint256 newScore) external onlyAdminOrOracle {
        _requireTokenExists(tokenId);

        uint256 newTier = newScore / 20;

        // Call NFT's admin-only functions
        influencerNFT.updateScore(tokenId, newScore);
        influencerNFT.updateTier(tokenId, newTier);

        address creator = influencerNFT.ownerOf(tokenId);
        emit InfluenceUpdated(creator, tokenId, newScore, newTier);
    }

    /**
     * @dev Helper to check token existence.
     */
    function _requireTokenExists(uint256 tokenId) private view {
        try influencerNFT.ownerOf(tokenId) returns (address owner) {
            require(owner != address(0), "Invalid token");
        } catch {
            revert("Token does not exist");
        }
    }

}