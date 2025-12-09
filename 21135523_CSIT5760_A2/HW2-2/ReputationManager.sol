// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./InfluencerNFT.sol";

/**
 * @title ReputationManager
 * @dev A contract that manages creators' reputation scores in the InfluencerNFT system.
 * It handles score updates from approved sources, tracks tier changes, and maintains trusted entities for score updates.
 */
contract ReputationManager is Ownable {
    // Instance of the InfluencerNFT contract this manager interacts with
    InfluencerNFT public influencerNFT;

    // Mapping to track which addresses are approved to update creator scores
    mapping(address => bool) public approvedSources;

    // Events
    /**
     * @dev Emitted when a creator's influence score is updated, along with their new tier.
     * @param creator The address of the creator whose score was updated.
     * @param newScore The creator's new influence score.
     * @param tier The creator's new tier (Gold, Silver, Bronze, or None).
     */
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        string tier
    );

    /**
     * @dev Emitted when an address is approved or unapproved as a source for score updates.
     * @param source The address of the source being approved or unapproved.
     * @param approved Boolean indicating if the source is now approved (true) or unapproved (false).
     */
    event SourceApproved(address indexed source, bool approved);

    /**
     * @dev Constructor initializes the ReputationManager with a reference to the InfluencerNFT contract.
     * It also authorizes itself as a trusted caller to the InfluencerNFT contract.
     * @param _influencerNFTAddress The address of the deployed InfluencerNFT contract.
     */
    constructor(address _influencerNFTAddress) Ownable(msg.sender) {
        influencerNFT = InfluencerNFT(_influencerNFTAddress);
        influencerNFT.setTrustedCaller(address(this), true);  // Authorize itself to update scores in InfluencerNFT
    }

    /**
     * @dev Updates a creator's influence score. Only callable by approved sources.
     * Retrieves the current score, calculates the new score, updates it in InfluencerNFT,
     * determines the new tier, and emits an event.
     * @param creator The address of the creator whose score is being updated.
     * @param points The number of points to add to the creator's current score.
     */
    function updateScore(address creator, uint256 points) external {
        require(approvedSources[msg.sender], "ReputationManager: Not an approved source");

        InfluencerNFT.CreatorProfile memory profile =
            influencerNFT.getCreatorProfile(creator);

        uint256 newScore = profile.score + points;

        // Update the score in the InfluencerNFT contract
        influencerNFT.updateScore(creator, newScore);

        // Determine the new tier based on the updated score
        string memory tier;
        if (newScore >= influencerNFT.goldThreshold()) {
            tier = "Gold";
        } else if (newScore >= influencerNFT.silverThreshold()) {
            tier = "Silver";
        } else if (newScore >= influencerNFT.bronzeThreshold()) {
            tier = "Bronze";
        } else {
            tier = "None";
        }

        emit InfluenceUpdated(creator, newScore, tier);
    }

    /**
     * @dev Manages which addresses are approved to update scores. Only callable by the contract owner.
     * @param source The address to approve or unapprove.
     * @param approved Boolean indicating if the address should be approved (true) or unapproved (false).
     */
    function setApprovedSource(address source, bool approved) external onlyOwner {
        approvedSources[source] = approved;
        emit SourceApproved(source, approved);
    }

    /**
     * @dev Batch updates the scores of multiple creators. Optimized for gas efficiency when updating multiple creators at once.
     * Only callable by approved sources.
     * @param creators An array of creator addresses whose scores will be updated.
     * @param points An array of point values to add to each corresponding creator's score.
     * @notice The length of `creators` and `points` arrays must be equal.
     */
    function batchUpdateScore(
        address[] calldata creators,
        uint256[] calldata points
    ) external {
        require(approvedSources[msg.sender], "ReputationManager: Not an approved source");
        require(creators.length == points.length, "ReputationManager: Array length mismatch");

        for (uint256 i = 0; i < creators.length; i++) {
            address creator = creators[i];
            uint256 pointsToAdd = points[i];

            // Inline score update logic
            InfluencerNFT.CreatorProfile memory profile =
                influencerNFT.getCreatorProfile(creator);
            uint256 newScore = profile.score + pointsToAdd;
            influencerNFT.updateScore(creator, newScore);

            // Determine and emit tier information
            string memory tier;
            if (newScore >= influencerNFT.goldThreshold()) {
                tier = "Gold";
            } else if (newScore >= influencerNFT.silverThreshold()) {
                tier = "Silver";
            } else if (newScore >= influencerNFT.bronzeThreshold()) {
                tier = "Bronze";
            } else {
                tier = "None";
            }
            emit InfluenceUpdated(creator, newScore, tier);
        }
    }
}