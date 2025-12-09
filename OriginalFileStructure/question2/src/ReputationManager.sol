// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;


import {InfluencerNFT} from "./InfluencerNFT.sol";

contract ReputationManager {
    InfluencerNFT private influencerNftContract;

    // --------------- Score Related --------------
    // # Maintain mapping(address => uint) for creator scores
    // Mapping to store user Scores
    mapping(address => uint) private creatorScores;
    // # Define events like InfluenceUpdated(address creator, uint newScore,string tier).
    // Event emitted when reputation is updated
    event InfluenceUpdated(address creator, uint newScore, string tier);

    // AI(Copilot) Suggest add a tier Different Event
    event TierChanged(address creator, string oldTier, string newTier);

    // --------------- Privilege Management ------------------
    // Deployer address as admin
    address private immutable ADMIN_ADDRESS;
    // # (Implement a function updateScore(address creator, uint points))
    // # restricted to system or approved oracles.
    mapping(address => bool) private approvedOraclesForUpdating;


    // # • Tier System / Badges Influence Tier changes automatically 
    // # —  e.g.,Bronze ¡ Silver ¡ Gold — based on score thresholds.
    uint private bronzeThreshold;
    uint private silverThreshold;
    uint private goldThreshold;

    string[4] private tiers = ["No Tier", "Bronze", "Silver", "Gold"];


    /**
     * @notice Threshold requirement checker
     * @param bronzeThresholdInit Initial bronze threshold
     * @param silverThresholdInit Initial silver threshold
     * @param goldThresholdInit Initial gold threshold
     */
    // threthods requirement
    function threshholdRequirements(
        uint bronzeThresholdInit,
        uint silverThresholdInit,
        uint goldThresholdInit
    ) internal pure {
        require(
            bronzeThresholdInit < silverThresholdInit,
            "Bronze threshold must be less than Silver threshold"
        );
        require(
            silverThresholdInit < goldThresholdInit,
            "Silver threshold must be less than Gold threshold"
        );
    }




    constructor(
        address influencerNftContractAddress,
        address adminAddress,
        uint bronzeThresholdInit,
        uint silverThresholdInit,
        uint goldThresholdInit
    ){
        // ---------- Threthold Requirements ---------------
        // bronze < silver < gold
        threshholdRequirements(
            bronzeThresholdInit,
            silverThresholdInit,
            goldThresholdInit
        );

        // ---------- Init Other Contract's Address ---------------
        influencerNftContract = InfluencerNFT(influencerNftContractAddress);

        // ---------- Init Admin ---------------
        ADMIN_ADDRESS = adminAddress;
        // Deployer is also an approved oracle
        approvedOraclesForUpdating[msg.sender] = true;

        // ---------- Init Threshold ---------------
        bronzeThreshold = bronzeThresholdInit;
        silverThreshold = silverThresholdInit;
        goldThreshold = goldThresholdInit;
    }


    // --------------- Privillage Restrictor ---------------
    /**
     * @notice onlyAdmin modifier wrapper function
     */
    function onlyAdminFunction(address sender)
     public view {
        require(
            sender == ADMIN_ADDRESS,
            "Only admin can perform this action"
        );
    }

    /**
     * @notice onlyApproveOracle modifier wrapper function
     * 
     */
    function onlyApprovedOracleFunction(address sender)
        public view {
        require(
            approvedOraclesForUpdating[sender],
            "Only approved oracles can perform this action"
        );
    }

    function requireExistingCreator(address creator) internal view {
        require(
            influencerNftContract.getTokenIdOfCreator(creator) != 0,
            "Creator not registered"
        );
    }

    /**
     * @notice Modifier to restrict function access to only the admin
     */
    modifier onlyAdmin() {
        onlyAdminFunction(msg.sender);
        _;
    }

    /**
     * @notice Modifier to restrict function access to only approved oracles
     */
    modifier onlyApprovedOracle() {
        onlyApprovedOracleFunction(msg.sender);
        _;
    }

    // --------------- Privillage Management ---------------
    /**
     * @notice Admin Management: Add an approved oracle
     * @param oracle The address of the oracle to be approved
     */
    function addApprovedOracle(address oracle)
     external onlyAdmin {
        approvedOraclesForUpdating[oracle] = true;
    }
    
    /**
     * @notice Admin Management: Delete an approved oracle
     * @param oracle The address of the oracle to be removed from approved list
     */
    function removeApprovedOracle(address oracle)
     external onlyAdmin {
        approvedOraclesForUpdating[oracle] = false;
    }

    // ------------------ Score Management / Changing --------------------
    // # Implement a function updateScore(address creator, uint points)
    // # restricted to system or approved oracles
    /**
     * @notice Update the reputation score of a user
     * @param creator The address creator
     * @param points New points to add to the reputation score
     */
    function updateScore(address creator, uint points)
     external onlyApprovedOracle 
     {
        requireExistingCreator(creator);
        
        // Old Score
        uint oldScore = creatorScores[creator];

        // Score After Update
        uint newScore = oldScore + points;

        // Update the Score
        creatorScores[creator] = newScore;
        
        // Classify the Tier
        string memory tier = classifyTierToString(newScore);
        string memory oldTier = classifyTierToString(oldScore);
        uint tierInt = classifyTierToInt(newScore);
        uint oldTierInt = classifyTierToInt(oldScore);


        // # Reputation Immutable Log Emit events
        // # each time influence increases,
        // # enabling external analytics or dashboards.
        //
        // # Define events like 
        // InfluenceUpdated(address creator, uint newScore, string tier).

        emit InfluenceUpdated(creator, newScore, tier);
    
    
        if (tierInt != oldTierInt) {
            emit TierChanged(creator, oldTier, tier);
        }
    }

    // @getter()
    /**
     * @notice Retrieve the reputation score of a user
     * @param user The address of the user whose reputation is to be retrieved
     * @return The reputation score of the specified user
     */
    function getReputation(address user) external view returns (uint256) {
        requireExistingCreator(user);

        return creatorScores[user];
    }


    // ------------------ Tier Classification --------------------
    /**
     * @notice Classify the tier based on reputation score and return tier index
     * @param score The reputation score to classify
     */
    function classifyTierToInt(uint score)
    public view
    returns (uint) {
        if (score >= goldThreshold) {
            return 3; // "Gold"
        } else if (score >= silverThreshold) {
            return 2; // "Silver"
        } else if (score >= bronzeThreshold) {
            return 1; // "Bronze"
        } else {
            return 0; // "No Tier"
        }
    }

    /**
     * @notice Classify the tier based on reputation score
     * @param score The reputation score to classify
     */
    function classifyTierToString(uint score)
    public view
    returns (string memory) {
        if (score >= goldThreshold) {
            return tiers[3]; // "Gold"
        } else if (score >= silverThreshold) {
            return tiers[2]; // "Silver"
        } else if (score >= bronzeThreshold) {
            return tiers[1]; // "Bronze"
        } else {
            return tiers[0]; // "No Tier"
        }
    }

    /**
     * @notice Classify the tier of a user based on their reputation score
     * @param user The address of the user whose tier is to be classified
     * @return The tier of the specified user as a string
     */
    function classifyTierToString(address user) public view returns (string memory) {
        requireExistingCreator(user);
        
        uint score = creatorScores[user];
        return classifyTierToString(score);
    }

    /**
     * @notice Get the current thresholds for Bronze, Silver, and Gold tiers
     * @return The thresholds for Bronze, Silver, and Gold tiers In Order
     */
    function getThresholds()
    public view
    returns (uint, uint, uint) {
        return (bronzeThreshold, silverThreshold, goldThreshold);
    }


}