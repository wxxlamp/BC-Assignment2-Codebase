// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./IERC20.sol";

contract MockERC20 is IERC20 {
    string public name = "MockToken";
    string public symbol = "MKT";
    uint8 public decimals = 18;

    uint256 private _totalSupply;

    // balances
    mapping(address => uint256) private _balances;

    // allowances: owner → (spender → amount)
    mapping(address => mapping(address => uint256)) private _allowances;
    constructor(uint256 initialSupply) {
        _totalSupply = initialSupply * 10 ** uint256(decimals);
    }
    // -----------------------------
    // Helpers for testing
    // -----------------------------
    function mint(address to, uint256 amount) external {
        require(to != address(0), "mint to zero");

        _totalSupply += amount;
        _balances[to] += amount;
    }

    function burn(address from, uint256 amount) external {
        require(from != address(0), "burn zero");
        require(_balances[from] >= amount, "burn > balance");

        _balances[from] -= amount;
        _totalSupply -= amount;
    }

    // -----------------------------
    // ERC20 STANDARD FUNCTIONS
    // -----------------------------

    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account)
        external
        view
        override
        returns (uint256)
    {
        return _balances[account];
    }

    function allowance(address owner, address spender)
        external
        view
        override
        returns (uint256)
    {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount)
        external
        override
        returns (bool)
    {
        require(spender != address(0), "approve zero");

        _allowances[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address recipient, uint256 amount)
        external
        override
        returns (bool)
    {
        require(recipient != address(0), "transfer to zero");
        require(_balances[msg.sender] >= amount, "insufficient balance");

        _balances[msg.sender] -= amount;
        _balances[recipient] += amount;

        return true;
    }

    function transferFrom(address sender, address recipient, uint256 amount)
        external
        override
        returns (bool)
    {
        require(sender != address(0), "sender zero");
        require(recipient != address(0), "recipient zero");
        require(_balances[sender] >= amount, "insufficient balance");
        require(_allowances[sender][msg.sender] >= amount, "allowance low");

        _balances[sender] -= amount;
        _balances[recipient] += amount;

        _allowances[sender][msg.sender] -= amount;

        return true;
    }
}
