// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    uint256 public boostPower = 10;

    event BoostRequested(address indexed fan, address indexed creator, uint256 tokensUsed, uint256 points);
    event BoostPowerChanged(uint256 newValue);

    constructor(uint256 initialSupply)
        ERC20("FanToken", "FAN")
        Ownable(msg.sender)
    {
        _mint(msg.sender, initialSupply);
    }

    function setBoostPower(uint256 _power) external onlyOwner {
        require(_power > 0, "Invalid power");
        boostPower = _power;
        emit BoostPowerChanged(_power);
    }

    /** 粉丝为创作者加分，但只记录事件，不直接更新 ReputationManager **/
    function boostCreator(address creator, uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        _transfer(msg.sender, address(this), amount);

        uint256 points = amount * boostPower;
        emit BoostRequested(msg.sender, creator, amount, points);
    }

    function faucet(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}