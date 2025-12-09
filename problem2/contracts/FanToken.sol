// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

//interface to update scores in Reputation manager
interface IReputationUpdater {
    function updateScore(address creator, uint256 points) external;
}

//inherit ERC20
contract FanToken is ERC20Burnable, AccessControl {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    IReputationUpdater public reputation;

    uint256 points_per_token;

    event BoostSpent(address indexed fan, address indexed creator, uint256 tokensBurned, uint256 pointsAdded);

    constructor(address admin, address reputationManager, uint256 _points_per_token) ERC20("Fan Token", "FAN") {
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        reputation = IReputationUpdater(reputationManager);
        _mint(admin, 1_000_000 * 10 ** decimals()); // initial campaign supply

        points_per_token = _points_per_token;
    }

    function setReputationManager(address reputationManager) external onlyRole(DEFAULT_ADMIN_ROLE) {
        reputation = IReputationUpdater(reputationManager);
    }

    function _calculatePoints(uint256 amountToBurn) internal view returns(uint256){
        return amountToBurn * points_per_token;
    }

    //used for users, fans to burn tokens to boost influence
    function boostInfluence(address creator, uint256 amountToBurn) external {
        require(creator != address(0), "Invalid creator");
        require(balanceOf(msg.sender) >= amountToBurn, "Insufficient balance");

        _burn(msg.sender, amountToBurn); 

        uint256 scores = _calculatePoints(amountToBurn);
        reputation.updateScore(creator, scores);
        emit BoostSpent(msg.sender, creator, amountToBurn, scores);
    }


    function mint(address to, uint256 amount) external onlyRole(ADMIN_ROLE) {
        _mint(to, amount);
    }
}
