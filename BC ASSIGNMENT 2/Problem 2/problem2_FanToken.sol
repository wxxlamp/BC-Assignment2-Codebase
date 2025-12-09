// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    address public reputationManager;
    
    event BoostUsed(address creator, address fan, uint256 tokens, uint256 points);

    constructor() ERC20("Creator Fan Token", "FAN") Ownable(msg.sender) {
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }

    function setReputationManager(address _manager) external onlyOwner {
        reputationManager = _manager;
    }

    function boostCreator(address creator, uint256 tokenAmount) external {
        require(tokenAmount > 0, "Need tokens");
        require(balanceOf(msg.sender) >= tokenAmount, "Not enough FAN");

        _burn(msg.sender, tokenAmount);
        uint256 points = tokenAmount * 10;

        (bool success, ) = reputationManager.call(
            abi.encodeWithSignature("addPointsFromToken(address,uint256,address)", creator, points, msg.sender)
        );
        require(success, "Boost failed");

        emit BoostUsed(creator, msg.sender, tokenAmount, points);
    }

    function airdrop(address[] calldata recipients, uint256 amount) external onlyOwner {
        for(uint i = 0; i < recipients.length; i++) {
            _mint(recipients[i], amount);
        }
    }
}