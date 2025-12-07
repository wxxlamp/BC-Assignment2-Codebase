// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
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

// File: Problem2_ReputationManager.sol


pragma solidity ^0.8.20;


contract ReputationManager is Ownable {
    struct CreatorStats {
        uint256 score;
        string tier;
        uint256 lastUpdate;
        uint256 totalBoosts;
    }

    mapping(address => CreatorStats) public creators;
    mapping(address => bool) public authorizedCallers;

    uint256 public constant BRONZE_MIN = 100;
    uint256 public constant SILVER_MIN = 500;
    uint256 public constant GOLD_MIN = 2000;
    uint256 public constant PLATINUM_MIN = 5000;

    event ScoreUpdated(address indexed creator, uint256 newScore, string newTier, string action);
    event TierUpgraded(address indexed creator, string oldTier, string newTier);
    event TokenBoostUsed(address indexed creator, address indexed fan, uint256 points);

    constructor() Ownable(msg.sender) {
        authorizedCallers[msg.sender] = true;
    }

    modifier onlyAuthorized() {
        require(authorizedCallers[msg.sender] || msg.sender == owner(), "Not authorized");
        _;
    }

    function authorizeCaller(address caller, bool status) external onlyOwner {
        authorizedCallers[caller] = status;
    }

    function addPoints(address creator, uint256 points, string calldata action) external onlyAuthorized {
        _addPointsInternal(creator, points, action);
    }

    function addPointsFromToken(address creator, uint256 points, address fan) external {
        require(msg.sender == tx.origin, "Only EOA");

        CreatorStats storage stats = creators[creator];
        string memory oldTier = stats.tier;

        stats.score += points;
        stats.totalBoosts += points;
        stats.lastUpdate = block.timestamp;

        string memory newTier = getTier(stats.score);
        if (!stringsEqual(oldTier, newTier)) {
            stats.tier = newTier;
            emit TierUpgraded(creator, oldTier, newTier);
        }

        emit ScoreUpdated(creator, stats.score, newTier, "token_boost");
        emit TokenBoostUsed(creator, fan, points);
    }

    function batchUpdateScores(
        address[] calldata creatorList,
        uint256[] calldata pointsList,
        string calldata action
    ) external onlyAuthorized {
        require(creatorList.length == pointsList.length, "Length mismatch");

        for(uint i = 0; i < creatorList.length; i++) {
            if (pointsList[i] > 0 && creatorList[i] != address(0)) {
                _addPointsInternal(creatorList[i], pointsList[i], action);
            }
        }
    }

    function _addPointsInternal(address creator, uint256 points, string memory action) internal {
        require(points > 0, "Need points");
        require(creator != address(0), "Bad address");

        CreatorStats storage stats = creators[creator];
        string memory oldTier = stats.tier;

        stats.score += points;
        stats.lastUpdate = block.timestamp;

        string memory newTier = getTier(stats.score);
        if (!stringsEqual(oldTier, newTier)) {
            stats.tier = newTier;
            emit TierUpgraded(creator, oldTier, newTier);
        }

        emit ScoreUpdated(creator, stats.score, newTier, action);
    }

    function getTier(uint256 score) public pure returns (string memory) {
        if (score >= PLATINUM_MIN) return "Platinum";
        if (score >= GOLD_MIN) return "Gold";
        if (score >= SILVER_MIN) return "Silver";
        if (score >= BRONZE_MIN) return "Bronze";
        return "Newcomer";
    }

    function getCreatorStats(address creator) external view returns (CreatorStats memory) {
        return creators[creator];
    }

    function stringsEqual(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(bytes(a)) == keccak256(bytes(b));
    }
}