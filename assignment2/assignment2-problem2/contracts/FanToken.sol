// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReputationManager.sol";  // <-- 导入

contract FanToken is ERC20, Ownable {
    constructor() ERC20("FanToken", "FAN") Ownable(msg.sender) {
        _mint(msg.sender, 1000000 * 10 ** decimals());
    }

    // Fans spend tokens to boost a creator
    function boostInfluence(address creator, uint256 amount, ReputationManager manager) external {
        require(balanceOf(msg.sender) >= amount, "Insufficient FAN balance");
        _transfer(msg.sender, address(this), amount); // 可以选择锁定或销毁
        manager.updateScore(creator, amount); // 调用 ReputationManager 合约
    }
}
