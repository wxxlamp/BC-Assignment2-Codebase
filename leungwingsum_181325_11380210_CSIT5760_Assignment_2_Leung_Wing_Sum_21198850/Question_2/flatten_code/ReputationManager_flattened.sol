
// File: @openzeppelin/contracts/utils/Context.sol


// OpenZeppelin Contracts (last updated v5.0.1) (utils/Context.sol)

pragma solidity ^0.8.20;

/**
 * @dev Provides information about the current execution context, including the
 * sender of the transaction and its data. While these are generally available
 * via msg.sender and msg.data, they should not be accessed in such a direct
 * manner, since when dealing with meta-transactions the account sending and
 * paying for execution may not be the actual sender (as far as an application
 * is concerned).
 *
 * This contract is only required for intermediate, library-like contracts.
 */
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }

    function _contextSuffixLength() internal view virtual returns (uint256) {
        return 0;
    }
}

// File: @openzeppelin/contracts/access/Ownable.sol


// OpenZeppelin Contracts (last updated v5.0.0) (access/Ownable.sol)

pragma solidity ^0.8.20;


/**
 * @dev Contract module which provides a basic access control mechanism, where
 * there is an account (an owner) that can be granted exclusive access to
 * specific functions.
 *
 * The initial owner is set to the address provided by the deployer. This can
 * later be changed with {transferOwnership}.
 *
 * This module is used through inheritance. It will make available the modifier
 * `onlyOwner`, which can be applied to your functions to restrict their use to
 * the owner.
 */
abstract contract Ownable is Context {
    address private _owner;

    /**
     * @dev The caller account is not authorized to perform an operation.
     */
    error OwnableUnauthorizedAccount(address account);

    /**
     * @dev The owner is not a valid owner account. (eg. `address(0)`)
     */
    error OwnableInvalidOwner(address owner);

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /**
     * @dev Initializes the contract setting the address provided by the deployer as the initial owner.
     */
    constructor(address initialOwner) {
        if (initialOwner == address(0)) {
            revert OwnableInvalidOwner(address(0));
        }
        _transferOwnership(initialOwner);
    }

    /**
     * @dev Throws if called by any account other than the owner.
     */
    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    /**
     * @dev Returns the address of the current owner.
     */
    function owner() public view virtual returns (address) {
        return _owner;
    }

    /**
     * @dev Throws if the sender is not the owner.
     */
    function _checkOwner() internal view virtual {
        if (owner() != _msgSender()) {
            revert OwnableUnauthorizedAccount(_msgSender());
        }
    }

    /**
     * @dev Leaves the contract without owner. It will not be possible to call
     * `onlyOwner` functions. Can only be called by the current owner.
     *
     * NOTE: Renouncing ownership will leave the contract without an owner,
     * thereby disabling any functionality that is only available to the owner.
     */
    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    /**
     * @dev Transfers ownership of the contract to a new account (`newOwner`).
     * Can only be called by the current owner.
     */
    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) {
            revert OwnableInvalidOwner(address(0));
        }
        _transferOwnership(newOwner);
    }

    /**
     * @dev Transfers ownership of the contract to a new account (`newOwner`).
     * Internal function without access restriction.
     */
    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

// File: Question_2/ReputationManager.sol


pragma solidity ^0.8.20;


/**
 * @title IInfluencerNFT
 * @dev Interface to interact with InfluencerNFT contract
 */
interface IInfluencerNFT {
    function influencers(uint256 tokenId) external view returns (
        string memory name,
        string memory category,
        string memory avatarURI,
        uint256 reputationScore,
        uint256 endorsementCount,
        uint256 contentQualityScore,
        uint256 engagementScore,
        bool isActive,
        uint256 registrationTime
    );
    function incrementEndorsementCount(uint256 tokenId) external;
    function updateReputationScore(uint256 tokenId, uint256 newScore, string memory reason) external;
    function updateContentQuality(uint256 tokenId, uint256 score) external;
    function updateEngagementScore(uint256 tokenId, uint256 score) external;
    function isInfluencerActive(uint256 tokenId) external view returns (bool);
    function getTotalInfluencers() external view returns (uint256);
    function influencerTokenId(address influencer) external view returns (uint256);
}

/**
 * @title ReputationManager
 * @dev Handles influence score updates, tier promotion, and endorsement logic
 */
contract ReputationManager is Ownable {

    IInfluencerNFT public influencerNFT;

    // Score calculation weights
    uint256 public constant ENDORSEMENT_WEIGHT = 10;
    uint256 public constant CONTENT_WEIGHT = 5; // Divided by 10 in calculation (0.5)
    uint256 public constant ENGAGEMENT_WEIGHT = 3; // Divided by 10 in calculation (0.3)
    uint256 public constant MAX_REPUTATION_SCORE = 1000;

    // Mapping to track endorsements between influencers
    mapping(uint256 => mapping(uint256 => bool)) public endorsements;

    // Events
    event EndorsementGiven(
        uint256 indexed fromTokenId, 
        uint256 indexed toTokenId,
        uint256 timestamp
    );
    event ContentQualityUpdated(
        uint256 indexed tokenId, 
        uint256 oldScore,
        uint256 newScore,
        uint256 timestamp
    );
    event EngagementScoreUpdated(
        uint256 indexed tokenId, 
        uint256 oldScore,
        uint256 newScore,
        uint256 timestamp
    );

    constructor(address _influencerNFT) Ownable(msg.sender) {
        require(_influencerNFT != address(0), "Invalid NFT contract address");
        influencerNFT = IInfluencerNFT(_influencerNFT);
    }

    /**
     * @dev Update InfluencerNFT contract address (only owner)
     */
    function setInfluencerNFT(address _influencerNFT) external onlyOwner {
        require(_influencerNFT != address(0), "Invalid address");
        influencerNFT = IInfluencerNFT(_influencerNFT);
    }

    /**
     * @dev Endorse another influencer
     * @param _toTokenId Token ID of influencer to endorse
     */
    function endorseInfluencer(uint256 _toTokenId) external {
        uint256 fromTokenId = influencerNFT.influencerTokenId(msg.sender);
        require(fromTokenId != 0, "Must be registered influencer");
        require(_toTokenId != 0 && _toTokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(fromTokenId != _toTokenId, "Cannot endorse yourself");
        require(!endorsements[fromTokenId][_toTokenId], "Already endorsed");
        require(influencerNFT.isInfluencerActive(fromTokenId), "Endorser must be active");
        require(influencerNFT.isInfluencerActive(_toTokenId), "Endorsee must be active");

        // Record endorsement
        endorsements[fromTokenId][_toTokenId] = true;
        
        // Increment endorsement count in NFT contract
        influencerNFT.incrementEndorsementCount(_toTokenId);
        
        // Recalculate and update reputation score
        _calculateAndUpdateScore(_toTokenId, "Endorsement received");

        emit EndorsementGiven(fromTokenId, _toTokenId, block.timestamp);
    }

    /**
     * @dev Update content quality score (only owner or automated oracle)
     * @param _tokenId Token ID
     * @param _score New content quality score (0-100)
     */
    function setContentQuality(uint256 _tokenId, uint256 _score) external onlyOwner {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(_score <= 100, "Score must be 0-100");
        
        (, , , , , uint256 oldContentScore, , , ) = influencerNFT.influencers(_tokenId);
        
        // Update in NFT contract
        influencerNFT.updateContentQuality(_tokenId, _score);
        
        // Recalculate reputation
        _calculateAndUpdateScore(_tokenId, "Content quality updated");

        emit ContentQualityUpdated(_tokenId, oldContentScore, _score, block.timestamp);
    }

    /**
     * @dev Update engagement score (only owner or automated oracle)
     * @param _tokenId Token ID
     * @param _score New engagement score (0-100)
     */
    function setEngagementScore(uint256 _tokenId, uint256 _score) external onlyOwner {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(_score <= 100, "Score must be 0-100");
        
        (, , , , , , uint256 oldEngagementScore, , ) = influencerNFT.influencers(_tokenId);
        
        // Update in NFT contract
        influencerNFT.updateEngagementScore(_tokenId, _score);
        
        // Recalculate reputation
        _calculateAndUpdateScore(_tokenId, "Engagement score updated");

        emit EngagementScoreUpdated(_tokenId, oldEngagementScore, _score, block.timestamp);
    }

    /**
     * @dev Simulate social interaction boost (for testing/demo purposes)
     * @param _tokenId Token ID
     * @param _engagementBoost Additional engagement points (0-20)
     */
    function simulateSocialInteraction(uint256 _tokenId, uint256 _engagementBoost) external {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        require(_engagementBoost <= 20, "Boost too high");
        
        (, , , , , , uint256 currentEngagement, , ) = influencerNFT.influencers(_tokenId);
        
        uint256 newEngagement = currentEngagement + _engagementBoost;
        if (newEngagement > 100) {
            newEngagement = 100;
        }
        
        influencerNFT.updateEngagementScore(_tokenId, newEngagement);
        _calculateAndUpdateScore(_tokenId, "Social interaction boost");
    }

    /**
     * @dev Internal function to calculate and update reputation score
     * @param _tokenId Token ID
     * @param _reason Reason for update (logged in event)
     */
    function _calculateAndUpdateScore(uint256 _tokenId, string memory _reason) internal {
        (
            ,
            ,
            ,
            ,
            uint256 endorsementCount,
            uint256 contentQualityScore,
            uint256 engagementScore,
            ,
        ) = influencerNFT.influencers(_tokenId);
        
        // Formula: (endorsements × 10) + (contentQuality × 0.5) + (engagement × 0.3)
        uint256 endorsementScore = endorsementCount * ENDORSEMENT_WEIGHT;
        uint256 contentScore = contentQualityScore * CONTENT_WEIGHT / 10;
        uint256 engagementScoreWeighted = engagementScore * ENGAGEMENT_WEIGHT / 10;
        
        uint256 totalScore = endorsementScore + contentScore + engagementScoreWeighted;
        
        // Cap at maximum score
        if (totalScore > MAX_REPUTATION_SCORE) {
            totalScore = MAX_REPUTATION_SCORE;
        }
        
        // Update in NFT contract (will emit events and check tier promotion)
        influencerNFT.updateReputationScore(_tokenId, totalScore, _reason);
    }

    /**
     * @dev Check if an endorsement exists
     */
    function hasEndorsed(uint256 _fromTokenId, uint256 _toTokenId) external view returns (bool) {
        return endorsements[_fromTokenId][_toTokenId];
    }

    /**
     * @dev Get current reputation score calculation breakdown
     */
    function getScoreBreakdown(uint256 _tokenId) external view returns (
        uint256 endorsementPoints,
        uint256 contentPoints,
        uint256 engagementPoints,
        uint256 totalScore
    ) {
        require(_tokenId != 0 && _tokenId <= influencerNFT.getTotalInfluencers(), "Invalid token ID");
        
        (
            ,
            ,
            ,
            ,
            uint256 endorsementCount,
            uint256 contentQualityScore,
            uint256 engagementScore,
            ,
        ) = influencerNFT.influencers(_tokenId);
        
        endorsementPoints = endorsementCount * ENDORSEMENT_WEIGHT;
        contentPoints = contentQualityScore * CONTENT_WEIGHT / 10;
        engagementPoints = engagementScore * ENGAGEMENT_WEIGHT / 10;
        totalScore = endorsementPoints + contentPoints + engagementPoints;
        
        if (totalScore > MAX_REPUTATION_SCORE) {
            totalScore = MAX_REPUTATION_SCORE;
        }
        
        return (endorsementPoints, contentPoints, engagementPoints, totalScore);
    }
}
