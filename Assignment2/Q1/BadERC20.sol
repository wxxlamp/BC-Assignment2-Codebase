// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./IERC20.sol";

/// A broken ERC20: transfer always returns false
/// During construction, assign balance to the tracker address (no mint needed)
contract BadERC20 is IERC20 {
    mapping(address => uint256) private _balances;
    uint256 private _totalSupply;

    constructor(address trackerAddr, uint256 initialBalance) {
        _balances[trackerAddr] = initialBalance;
        _totalSupply = initialBalance;
    }

    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) external view override returns (uint256) {
        return _balances[account];
    }

    /// Intentionally do not transfer; always return false
    function transfer(address to, uint256 amount) external override returns (bool) {
        to; amount;
        return false; 
    }

    function allowance(address, address) external pure override returns (uint256) {
        return 0;
    }

    function approve(address, uint256) external pure override returns (bool) {
        return false;
    }

    function transferFrom(address, address, uint256) external pure override returns (bool) {
        return false;
    }
}
