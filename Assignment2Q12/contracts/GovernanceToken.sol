// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract GovernanceToken {
    string public name = "GovernanceToken";
    string public symbol = "GOV";
    uint8 public decimals = 18;
    mapping(address => uint256) public balances;
    uint256 public totalSupply;
    address public admin;

    event Transfer(address indexed from, address indexed to, uint256 value);

    constructor() {
        admin = msg.sender;
    }

    function mint(address to, uint256 amount) external {
        require(msg.sender == admin, "Only admin");
        balances[to] += amount;
        totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    function balanceOf(address who) external view returns (uint256) {
        return balances[who];
    }
}

