// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract EnergyCreditTrading {
    address public admin;
    uint256 public creditPrice;
    mapping(address => bool) public registeredProducers;
    mapping(address => uint256) public creditBalances;
    uint256 public totalCreditsIssued;
    uint256 public totalCreditsSold; 
    uint256 public totalCreditsRedeemed;
    
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed holder, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }
    
    modifier onlyProducer() {
        require(registeredProducers[msg.sender], "Only registered producers can mint credits");
        _;
    }
    
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be greater than 0");
        admin = msg.sender;
        creditPrice = initialPrice;
    }
    
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer address");
        require(!registeredProducers[producer], "Producer already registered");
        
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }
    
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than 0");
        
        creditBalances[msg.sender] += amount;
        totalCreditsIssued += amount;
        
        emit CreditsMinted(msg.sender, amount);
    }
    
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be greater than 0");
        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient Ether sent");
        
        // Fixed: Follow Checks-Effects-Interaction pattern
        uint256 refundAmount = 0;
        if (msg.value > totalCost) {
            refundAmount = msg.value - totalCost;
        }
        
        // Update state (Effects) before any external calls
        creditBalances[msg.sender] += amount;
        totalCreditsSold += amount;
        
        // Handle interaction (Interaction) after state updates
        if (refundAmount > 0) {
            payable(msg.sender).transfer(refundAmount);
        }
        
        emit CreditsPurchased(msg.sender, amount, totalCost);
    }
    
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than 0");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        
        emit CreditsTransferred(msg.sender, to, amount);
    }
    
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        totalCreditsRedeemed += amount;
        
        emit CreditsRedeemed(msg.sender, amount);
    }
    
    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be greater than 0");
        creditPrice = newPrice;
        
        emit PriceUpdated(newPrice);
    }
    
    function getMarketSummary() external view returns (
        uint256 price, 
        uint256 totalSupply, 
        uint256 totalRedeemed
    ) {
        return (creditPrice, totalCreditsIssued, totalCreditsRedeemed);
    }
    
    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    function withdrawFunds() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");
        payable(admin).transfer(balance);
    }
}