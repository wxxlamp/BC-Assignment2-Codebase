// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;
//Governance token represents the voting power that everyone holds;
import "./IERC20.sol";

contract Governance_Token is IERC20{

    address public owner;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(
        address indexed owner, address indexed spender, uint256 value
    );
    event Minted(address indexed to, uint256 amount);
    event Burned(address indexed from, uint256 amount);

    uint256 public totalSupply;
    mapping(address => uint256) public balance;
    mapping(address => mapping(address => uint256)) public allowance;

    modifier onlyOwner(){
        require(msg.sender == owner,"only owner can call this func");
        _;
    }

    constructor(uint256 _totalSupply){
        owner = msg.sender;
        _mint(msg.sender, _totalSupply);
    }

     function transfer(address recipient, uint256 amount) external returns (bool){
        require(recipient != address(0), "Transfer to zero address");
        require(amount>0,"amount should be positive");
        require(balance[msg.sender] >= amount, "Insufficient balance");

        balance[msg.sender] -= amount;
        balance[recipient] += amount;
        emit Transfer(msg.sender, recipient, amount);
        return true;
    }
  
    function approve(address spender, uint256 amount) external returns (bool){
        require(spender != address(0), "Approve to zero address");
        require(amount>0,"amount should be positive");
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool){
        require(sender != address(0), "Transfer from zero address");
        require(recipient != address(0), "Transfer to zero address");
        require(amount>0,"amount should be positive");
        require(balance[sender] >= amount, "Insufficient balance");
        require(allowance[sender][msg.sender] >= amount, "Allowance exceeded");

        balance[sender] -= amount;
        balance[recipient] += amount;
        allowance[sender][msg.sender] -= amount;

        emit Transfer(sender, recipient, amount);
        return true;
    }

    function balanceOf(address account) external view returns (uint256){
        return balance[account];
    }

    function mint(address to, uint256 amount) external onlyOwner{
        require(to != address(0), "Mint to zero address");
        require(amount > 0, "Amount must be positive");
        _mint(to, amount);
    }
    //
    function _mint(address to, uint256 amount) internal {
        balance[to] += amount;
        totalSupply += amount;
        emit Minted(to, amount);
    }
    function burn(uint256 amount) external onlyOwner{
        require(balance [msg.sender] >= amount, "Insufficient balance to burn");
        require(amount > 0, "Amount must be positive");
        _burn(msg.sender, amount);
    }
    function _burn(address from, uint256 amount) internal {
        balance[from] -= amount;
        totalSupply -= amount;
        emit Burned(from, amount);
    }

}