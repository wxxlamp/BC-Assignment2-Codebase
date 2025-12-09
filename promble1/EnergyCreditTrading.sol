// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract EnergyCreditTrading {
    // Admin address with special privileges
    address public admin;
    
    // Mapping to track registered energy producers
    mapping(address => bool) public registeredProducers;
    
    // Mapping to track credit balances of all users
    mapping(address => uint256) public creditBalances;
    
    // Current price per credit in Wei
    uint256 public creditPrice;
    
    // Total credits ever minted
    uint256 public totalSupply;
    
    // Total credits redeemed (burned)
    uint256 public totalRedeemed;
    
    // Event emitted when a new producer is registered
    event ProducerRegistered(address indexed producer);
    
    // Event emitted when new credits are minted
    event CreditsMinted(address indexed producer, uint256 amount);
    
    // Event emitted when credits are purchased
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    
    // Event emitted when credits are transferred
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    
    // Event emitted when credits are redeemed
    event CreditsRedeemed(address indexed redeemer, uint256 amount);

    // Modifier to restrict access to admin only
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }
    
    // Modifier to restrict access to registered producers only
    modifier onlyProducer() {
        require(registeredProducers[msg.sender], "Only registered producers can perform this action");
        _;
    }
    
    // Constructor: sets initial price and assigns admin role to deployer
    constructor(uint256 initialPrice) {
        admin = msg.sender;
        creditPrice = initialPrice;
    }
    
    // Register a new energy producer (admin only)
    function registerProducer(address producer) external onlyAdmin {
        require(!registeredProducers[producer], "Producer is already registered");
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }
    
    // Mint new energy credits (registered producers only)
    function mintCredits(uint256 amount) external onlyProducer {
        creditBalances[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsMinted(msg.sender, amount);
    }
    
    // Purchase credits by sending Ether
    function buyCredits(uint256 amount) external payable {
        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient Ether sent");
        
        // Transfer credits to buyer
        creditBalances[msg.sender] += amount;
        
        // Refund any excess Ether
        if (msg.value > totalCost) {
            payable(msg.sender).transfer(msg.value - totalCost);
        }
        
        emit CreditsPurchased(msg.sender, amount, totalCost);
    }
    
    // Transfer credits to another account
    function transferCredits(address to, uint256 amount) external {
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }
    
    // Redeem (burn) credits for carbon offsets
    function redeemCredits(uint256 amount) external {
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        creditBalances[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }
    
    // Get market summary for dashboard queries
    function getMarketSummary() external view returns (uint256 price, uint256 supply, uint256 redeemed) {
        return (creditPrice, totalSupply, totalRedeemed);
    }
    
    // Optional: Admin function to update credit price
    function updateCreditPrice(uint256 newPrice) external onlyAdmin {
        creditPrice = newPrice;
    }
    
    // Allow contract to receive Ether
    receive() external payable {}
}