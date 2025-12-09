// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title EnergyCreditTrading
 * @dev Decentralized marketplace for renewable energy credits
 */
contract EnergyCreditTrading {
    // State variables
    address public immutable admin;
    uint256 public creditPrice;
    
    // Credit tracking
    mapping(address => uint256) public creditBalances;
    mapping(address => bool) public registeredProducers;
    
    // Marketplace pool for available credits
    uint256 public marketplacePool;
    
    // Market metrics
    uint256 public totalSupply;
    uint256 public totalRedeemed;
    uint256 public totalSold;
    
    // Events
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsListedForSale(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed holder, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    
    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }
    
    modifier onlyProducer() {
        require(registeredProducers[msg.sender], "Only registered producers can mint credits");
        _;
    }
    
    /**
     * @dev Initialize contract with initial credit price
     * @param initialPrice Price per credit in wei
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be greater than 0");
        admin = msg.sender;
        creditPrice = initialPrice;
    }
    
    /**
     * @dev Register a new energy producer
     * @param producer Address of the producer to register
     */
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer address");
        require(!registeredProducers[producer], "Producer already registered");
        
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }
    
    /**
     * @dev Mint new energy credits (only for registered producers)
     * @param amount Number of credits to mint
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than 0");
        
        creditBalances[msg.sender] += amount;
        totalSupply += amount;
        
        emit CreditsMinted(msg.sender, amount);
    }
    
    /**
     * @dev List credits for sale in the marketplace (only for producers)
     * @param amount Number of credits to list
     */
    function listCreditsForSale(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than 0");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        marketplacePool += amount;
        
        emit CreditsListedForSale(msg.sender, amount);
    }
    
    /**
     * @dev Purchase credits by sending Ether
     * @param amount Number of credits to purchase
     */
    function buyCredits(uint256 amount) external payable {
        // 1. Checks
        require(amount > 0, "Amount must be greater than 0");
        require(marketplacePool >= amount, "Insufficient credits available in marketplace");
        
        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient Ether sent");
        
        // 2. Effects (update state first)
        marketplacePool -= amount;
        creditBalances[msg.sender] += amount;
        totalSold += amount;
        
        // 3. Emit events
        emit CreditsPurchased(msg.sender, amount, totalCost);
        
        // 4. Interactions (external calls last)
        if (msg.value > totalCost) {
            payable(msg.sender).transfer(msg.value - totalCost);
        }
    }
    
    /**
     * @dev Transfer credits to another address
     * @param to Recipient address
     * @param amount Number of credits to transfer
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than 0");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        
        emit CreditsTransferred(msg.sender, to, amount);
    }
    
    /**
     * @dev Redeem (burn) credits for carbon offsets
     * @param amount Number of credits to redeem
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        totalRedeemed += amount;
        totalSupply -= amount;
        
        emit CreditsRedeemed(msg.sender, amount);
    }
    
    /**
     * @dev Update credit price (admin only)
     * @param newPrice New price per credit in wei
     */
    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be greater than 0");
        creditPrice = newPrice;
        emit PriceUpdated(newPrice);
    }
    
    /**
     * @dev Get market summary
     * @return price Current credit price
     * @return supply Total credits in circulation
     * @return redeemed Total credits redeemed
     */
    function getMarketSummary() external view returns (uint256 price, uint256 supply, uint256 redeemed) {
        return (creditPrice, totalSupply, totalRedeemed);
    }
    
    /**
     * @dev Withdraw contract funds (admin only)
     */
    function withdrawFunds() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");
        payable(admin).transfer(balance);
    }
}