// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title FanToken
 * @dev ERC20 token for fans to support creators and boost influence scores
 * Standalone version without OpenZeppelin dependencies
 */
contract FanToken {
    string public name;
    string public symbol;
    uint8 public decimals;
    uint256 public totalSupply;
    
    address public owner;
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event TokensUsedForBoost(address indexed fan, address indexed creator, uint256 amount);
    
    /**
     * @dev Modifier to restrict function access to owner only
     */
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    /**
     * @dev Constructor that mints initial supply to contract deployer
     */
    constructor() {
        name = "FanToken";
        symbol = "FAN";
        decimals = 18;
        owner = msg.sender;
        totalSupply = 1000000 * 10 ** decimals; // Mint 1,000,000 FAN tokens
        balanceOf[msg.sender] = totalSupply;
        emit Transfer(address(0), msg.sender, totalSupply);
    }
    
    /**
     * @dev Transfer tokens to specified address
     * @param to The recipient address
     * @param value The amount of tokens to transfer
     */
    function transfer(address to, uint256 value) external returns (bool) {
        require(balanceOf[msg.sender] >= value, "Insufficient balance");
        require(to != address(0), "Transfer to zero address");
        
        balanceOf[msg.sender] -= value;
        balanceOf[to] += value;
        
        emit Transfer(msg.sender, to, value);
        return true;
    }
    
    /**
     * @dev Approve spender to transfer tokens on behalf of owner
     * @param spender The address allowed to spend
     * @param value The amount of tokens allowed to spend
     */
    function approve(address spender, uint256 value) external returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }
    
    /**
     * @dev Transfer tokens from one address to another using allowance
     * @param from The source address
     * @param to The recipient address
     * @param value The amount of tokens to transfer
     */
    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        require(balanceOf[from] >= value, "Insufficient balance");
        require(allowance[from][msg.sender] >= value, "Allowance exceeded");
        require(to != address(0), "Transfer to zero address");
        
        balanceOf[from] -= value;
        balanceOf[to] += value;
        allowance[from][msg.sender] -= value;
        
        emit Transfer(from, to, value);
        return true;
    }
    
    /**
     * @dev Mint new tokens (only owner)
     * @param to The address to receive new tokens
     * @param amount The amount of tokens to mint
     */
    function mint(address to, uint256 amount) public onlyOwner {
        require(to != address(0), "Mint to zero address");
        
        balanceOf[to] += amount;
        totalSupply += amount;
        
        emit Transfer(address(0), to, amount);
    }
    
    /**
     * @dev Burn tokens from caller's balance
     * @param amount The amount of tokens to burn
     */
    function burn(uint256 amount) external {
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");
        
        balanceOf[msg.sender] -= amount;
        totalSupply -= amount;
        
        emit Transfer(msg.sender, address(0), amount);
    }
    
    /**
     * @dev Function for fans to spend tokens to boost creator influence
     * @param creator The address of the creator to boost
     * @param amount The amount of FAN tokens to spend
     * @param reputationManager The address of the ReputationManager contract
     */
    function boostInfluence(
        address creator, 
        uint256 amount, 
        address reputationManager
    ) external {
        require(balanceOf[msg.sender] >= amount, "Insufficient FAN tokens");
        require(creator != address(0), "Invalid creator address");
        require(reputationManager != address(0), "Invalid reputation manager address");
        
        // Burn the tokens spent for boosting
        balanceOf[msg.sender] -= amount;
        totalSupply -= amount;
        emit Transfer(msg.sender, address(0), amount);
        
        // Calculate influence points (1 FAN token = 10 influence points)
        uint256 influencePoints = amount / (10 ** 17); // Simplified calculation for demo
        
        // Call ReputationManager to update score
        (bool success, ) = reputationManager.call(
            abi.encodeWithSignature("updateScore(address,uint256)", creator, influencePoints)
        );
        require(success, "Boost influence failed");
        
        emit TokensUsedForBoost(msg.sender, creator, amount);
    }
    
    /**
     * @dev Transfer ownership to new address
     * @param newOwner Address of the new owner
     */
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid new owner address");
        owner = newOwner;
    }
}