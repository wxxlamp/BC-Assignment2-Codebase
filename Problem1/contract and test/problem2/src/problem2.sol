// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract EnergyCreditTrading {
    // Admin address (deployer of the contract)
    address public immutable admin;
    // Price per energy credit in Wei
    uint256 public creditPrice;

    // Registered producers mapping
    mapping(address => bool) public isRegisteredProducer;
    // Credit balances mapping
    mapping(address => uint256) public creditBalances;
    
    uint256 public totalSupplys;    // Total credits issued (minted)
    uint256 public totalRedeemeds;  // Total credits retired/burned for carbon offsets
    uint256 public totalSold;       // Total credits sold

    // Events for tracking all key operations
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);
    event PriceUpdated(uint256 newPrice);

    // Modifier to restrict access to admin only
    modifier onlyAdmin() {
        require(msg.sender == admin, "EnergyCreditTrading: caller is not admin");
        _;
    }

    // Modifier to restrict access to registered producers only
    modifier onlyRegisteredProducer() {
        require(isRegisteredProducer[msg.sender], "EnergyCreditTrading: not a registered producer");
        _;
    }

    // Constructor initializes the contract with initial price and sets admin
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be > 0");
        admin = msg.sender;
        creditPrice = initialPrice;
    }

    // Allows the admin to whitelist new producers eligible to mint credits
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer");
        require(!isRegisteredProducer[producer], "Already registered");
        isRegisteredProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    // Allows registered producer to create new credits added to their balance and the overall supply
    function mintCredits(uint256 amount) external onlyRegisteredProducer {
        require(amount > 0, "Amount must be > 0");
        creditBalances[msg.sender] += amount;
        totalSupplys += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    // Allows users to buy credits by sending ETH
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be greater than zero");
        // fix
        require(totalSupplys >= totalSold + amount, "Insufficient credits available");

        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient Ether sent");

        uint256 refund = msg.value - totalCost;

        creditBalances[msg.sender] += amount;
        totalSold += amount;

        emit CreditsPurchased(msg.sender, amount, totalCost);

        if (refund > 0) {
            payable(msg.sender).transfer(refund);
        }
    }

    // Holders transfer credits to another account if they have enough balance
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient address");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }

    // Burns credits from the caller’s balance and increases the total redeemed counter
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        require(creditBalances[msg.sender] >= amount, "Insufficient balance");
        // Burns credits from the caller’s balance
        creditBalances[msg.sender] -= amount;
        // Increases the total redeemed counter
        totalRedeemeds += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    // Dynamic Pricing
    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "New price must be > 0");
        creditPrice = newPrice;
        emit PriceUpdated(newPrice);
    }

    // Provides a summarized snapshot of the market’s state for dashboard queries
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 totalSupply, uint256 totalRedeemed)
    {
        return (creditPrice, totalSupplys, totalRedeemeds);
    }

    receive() external payable {}
}
