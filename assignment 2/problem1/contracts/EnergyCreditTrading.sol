// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title EnergyCreditTrading
 * @dev Decentralized marketplace for renewable energy credit trading
 * @notice Allows producers to mint credits, and consumers to buy, transfer, or redeem them
 */
contract EnergyCreditTrading {
    // State variables
    address public admin;
    uint256 public creditPrice; // Price per credit (in Wei)
    
    // Track registered energy producers
    mapping(address => bool) public registeredProducers;
    
    // Credit balance of each account
    mapping(address => uint256) public creditBalances;
    
    // Market statistics
    uint256 public totalCreditsIssued;
    uint256 public totalCreditsSold;
    uint256 public totalCreditsRedeemed;
    
    // Transparency events
    event ProducerRegistered(address indexed producer, uint256 timestamp);
    event CreditsMinted(address indexed producer, uint256 amount, uint256 timestamp);
    event CreditsPurchased(address indexed buyer, address indexed seller, uint256 amount, uint256 totalCost, uint256 timestamp);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount, uint256 timestamp);
    event CreditsRedeemed(address indexed redeemer, uint256 amount, uint256 timestamp);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice, uint256 timestamp);
    
    /**
     * @dev Constructor sets the initial credit price and admin
     * @param initialPrice Price per credit (in Wei)
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Initial price must be greater than zero");
        admin = msg.sender;
        creditPrice = initialPrice;
    }
    
    /**
     * @dev Modifier: Only admin can perform the action
     */
    modifier onlyAdmin() {
        require(msg.sender == admin, "Unauthorized: Only admin can perform this action");
        _;
    }
    
    /**
     * @dev Modifier: Only registered producers can perform the action
     */
    modifier onlyProducer() {
        require(registeredProducers[msg.sender], "Unauthorized: Only registered producers can mint credits");
        _;
    }
    
    /**
     * @dev Register a new energy producer
     * @param producer Address of the producer to register
     */
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer address");
        require(!registeredProducers[producer], "Producer already registered");
        
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer, block.timestamp);
    }
    
    /**
     * @dev Allows a registered producer to mint new energy credits
     * @param amount Number of credits to mint (1 credit = 1 kWh)
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than zero");
        require(amount <= 1_000_000, "Mint amount too large"); // Safety limit
        
        creditBalances[msg.sender] += amount;
        totalCreditsIssued += amount;
        
        emit CreditsMinted(msg.sender, amount, block.timestamp);
    }
    
    /**
     * @dev Allows a user to purchase credits by sending Ether
     * @param seller Address of the seller
     * @param amount Number of credits to purchase
     */
    function buyCredits(address seller, uint256 amount) external payable {
        require(registeredProducers[seller], "Seller must be a registered producer");
        require(amount > 0, "Amount must be greater than zero");
        require(creditBalances[seller] >= amount, "Seller has insufficient credits");
        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient Ether sent");
        
        creditBalances[seller] -= amount;
        creditBalances[msg.sender] += amount;
        totalCreditsSold += amount;
        
        (bool sent, ) = seller.call{value: totalCost}("");
        require(sent, "Payment failed");

        // Refund excess Ether
        if (msg.value > totalCost) {
            uint256 refund = msg.value - totalCost;
            (bool success, ) = msg.sender.call{value: refund}("");
            require(success, "Refund failed");
        }
        
        emit CreditsPurchased(msg.sender, seller, amount, totalCost, block.timestamp);
    }
    
    /**
     * @dev Transfers credits from the caller to another address
     * @param to Recipient address
     * @param amount Number of credits to transfer
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than zero");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        
        emit CreditsTransferred(msg.sender, to, amount, block.timestamp);
    }
    
    /**
     * @dev Destroys credits to offset carbon emissions
     * @param amount Number of credits to redeem (burn)
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than zero");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        totalCreditsRedeemed += amount;
        
        emit CreditsRedeemed(msg.sender, amount, block.timestamp);
    }
    
    /**
     * @dev Returns a market summary for dashboard display
     * @return price Current price per credit (Wei)
     * @return totalSupply Total credits issued minus redeemed
     * @return totalRedeemed Total credits burnt for carbon offset
     */
    function getMarketSummary() external view returns (
        uint256 price,
        uint256 totalSupply,
        uint256 totalRedeemed
    ) {
        return (
            creditPrice,
            totalCreditsIssued - totalCreditsRedeemed,
            totalCreditsRedeemed
        );
    }
    
    /**
     * @dev Optional feature: Allows admin to update the credit price (bonus feature)
     * @param newPrice New price per credit (Wei)
     */
    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be greater than zero");
        
        uint256 oldPrice = creditPrice;
        creditPrice = newPrice;
        
        emit PriceUpdated(oldPrice, newPrice, block.timestamp);
    }
    
    /**
     * @dev Allows admin to withdraw accumulated Ether from credit sales
     */
    function withdrawFunds() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds available for withdrawal");
        
        (bool success, ) = admin.call{value: balance}("");
        require(success, "Withdrawal failed");
    }
    
    /**
     * @dev Returns the credit balance of a specific account
     * @param account Address to query
     * @return Credit balance of the account
     */
    function getCreditBalance(address account) external view returns (uint256) {
        return creditBalances[account];
    }
    
    /**
     * @dev Returns the Ether balance stored in the contract
     * @return Contract balance (Wei)
     */
    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
}