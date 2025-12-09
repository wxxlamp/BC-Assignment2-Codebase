// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract EnergyCreditTrader {
    address public immutable admin;
    mapping(address => bool) public isRegisteredProducer;
    mapping(address => uint256) public creditBalance;
    
    uint256 public totalSupply;      // Total issued credits
    uint256 public totalRedeemed;    // Total redeemed credits
    uint256 public creditPrice;      // Price per credit (Wei)
    
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed user, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }
    
    modifier onlyProducer() {
        require(isRegisteredProducer[msg.sender], "Only registered producers");
        _;
    }
    
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be > 0");
        admin = msg.sender;
        creditPrice = initialPrice;
    }
    
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Zero address invalid");
        require(!isRegisteredProducer[producer], "Already registered");
        isRegisteredProducer[producer] = true;
        emit ProducerRegistered(producer);
    }
    
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be > 0");
        creditBalance[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsMinted(msg.sender, amount);
    }
    
    /**
     * Fix: Adjust execution order: first verify → then update balance → then emit event → finally refund
     * Reason: External call (refund transfer) is placed last to ensure state (balance, event) has been updated, avoiding state tampering via reentrancy
     */
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be > 0");
        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient Ether");
        
        // Step 1: Update state (update balance first, state updated first)
        creditBalance[msg.sender] += amount;
        // Step 2: Emit event (emit event first)
        emit CreditsBought(msg.sender, amount, totalCost);
        // Step 3: Handle refund (execute external call last, refund)
        if (msg.value > totalCost) {
            payable(msg.sender).transfer(msg.value - totalCost);
        }
    }
    
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Zero address invalid");
        require(amount > 0, "Amount must be > 0");
        require(creditBalance[msg.sender] >= amount, "Insufficient balance");
        
        creditBalance[msg.sender] -= amount;
        creditBalance[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }
    
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        require(creditBalance[msg.sender] >= amount, "Insufficient balance");
        
        creditBalance[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }
    
    function setCreditPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be > 0");
        creditPrice = newPrice;
        emit PriceUpdated(newPrice);
    }
    
    function getMarketSummary() external view returns (uint256 price, uint256 totalSupply_, uint256 totalRedeemed_) {
        return (creditPrice, totalSupply, totalRedeemed);
    }
}