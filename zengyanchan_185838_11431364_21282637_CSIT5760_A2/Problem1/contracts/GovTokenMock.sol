// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title GovTokenMock
/// @notice Minimal ERC20-like mock governance token for testing TreasuryDAO
contract GovTokenMock {
    mapping(address => uint256) private _balances;
    uint256 private _totalSupply;

    event Transfer(address indexed from, address indexed to, uint256 amount);

    constructor() {
        // Mint 100 tokens to the deployer for testing
        _mint(msg.sender, 100);
    }

    /// @notice Internal mint helper
    function _mint(address to, uint256 amount) internal {
        require(to != address(0), "zero address");
        _balances[to] += amount;
        _totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    /// @notice Transfer tokens to another address
    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0), "zero address");
        require(_balances[msg.sender] >= amount, "insufficient balance");
        _balances[msg.sender] -= amount;
        _balances[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    /// @notice Get balance of an account
    function balanceOf(address account) external view returns (uint256) {
        return _balances[account];
    }

    /// @notice Get total token supply
    function totalSupply() external view returns (uint256) {
        return _totalSupply;
    }
}
