// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface ICreatorNft {
    function profileIdByUser(address user) external view returns (uint256);
}

/// @notice Very simple reputation board that keeps track of scores and tiers.
contract RepBoard is Ownable(msg.sender) {
    ICreatorNft public creatorNft;  // link to profile nft
    IERC20 public fanToken;         // optional fan token

    // creator => score
    mapping(address => uint256) public scoreByUser;

    // who is allowed to call addScore besides owner
    mapping(address => bool) public oracleList;

    // tier borders, just some numbers, can be tuned
    uint256 public silverBorder = 100;
    uint256 public goldBorder = 500;

    // how many score points per 1 fan token
    uint256 public scorePerToken = 10;

    event InfluenceChanged(
        address indexed creator,
        uint256 newScore,
        string newTier
    );

    event OracleStatusChanged(address indexed oracle, bool allowed);
    event FanTokenUpdated(address indexed newToken);
    event TierConfigChanged(uint256 silverBorder, uint256 goldBorder);
    event ScorePerTokenChanged(uint256 newValue);

    constructor(address nftAddress) {
        require(nftAddress != address(0), "nft address is zero");
        creatorNft = ICreatorNft(nftAddress);
    }

    modifier onlyOracleOrOwner() {
        require(
            oracleList[msg.sender] || msg.sender == owner(),
            "not allowed to change score"
        );
        _;
    }

    /// @notice set the fan token contract (optional feature)
    function setFanToken(address tokenAddress) external onlyOwner {
        fanToken = IERC20(tokenAddress);
        emit FanTokenUpdated(tokenAddress);
    }

    /// @notice mark some address as oracle (backend/bot account)
    function setOracle(address who, bool allowed) external onlyOwner {
        oracleList[who] = allowed;
        emit OracleStatusChanged(who, allowed);
    }

    /// @notice change tier borders (Bronze/Silver/Gold ranges)
    function setTierBorders(uint256 newSilver, uint256 newGold) external onlyOwner {
        require(newSilver > 0, "silver must be > 0");
        require(newGold > newSilver, "gold must be > silver");
        silverBorder = newSilver;
        goldBorder = newGold;
        emit TierConfigChanged(newSilver, newGold);
    }

    /// @notice change how much score 1 fan token gives
    function setScorePerToken(uint256 newValue) external onlyOwner {
        require(newValue > 0, "bad value");
        scorePerToken = newValue;
        emit ScorePerTokenChanged(newValue);
    }

    /// @notice basic score update, used by oracle/owner to simulate likes/shares/etc
    function updateScore(address creator, uint256 points)
        external
        onlyOracleOrOwner
    {
        _innerAddScore(creator, points);
    }

    /// @notice user spends fan tokens to boost their own score
    /// user needs to approve this contract on fanToken first
    function useFanTokenToBoost(address creator, uint256 amount) external {
        require(address(fanToken) != address(0), "fan token not set");
        require(amount > 0, "amount is zero");

        // target must be a registered creator (has a profile NFT)
        uint256 profileId = creatorNft.profileIdByUser(creator);
        require(profileId != 0, "creator has no profile");

        // transfer fan tokens from the fan (msg.sender) to this contract
        fanToken.transferFrom(msg.sender, address(this), amount);

        // convert tokens into points and apply to the creator
        uint256 points = amount * scorePerToken;
        _innerAddScore(creator, points);
    }

    /// @notice helper to read tier from outside
    function getTier(address creator) external view returns (string memory) {
        return _calcTier(scoreByUser[creator]);
    }

    /// @dev internal score update logic
    function _innerAddScore(address creator, uint256 points) internal {
        require(points > 0, "points must be > 0");
        // only addresses with profile nft can get score
        require(
            creatorNft.profileIdByUser(creator) != 0,
            "creator has no profile"
        );

        uint256 newScore = scoreByUser[creator] + points;
        scoreByUser[creator] = newScore;

        string memory tier = _calcTier(newScore);
        emit InfluenceChanged(creator, newScore, tier);
    }

    /// @dev map score to tier string
    function _calcTier(uint256 score) internal view returns (string memory) {
        if (score < silverBorder) {
            return "Bronze";
        }
        if (score < goldBorder) {
            return "Silver";
        }
        return "Gold";
    }
}
