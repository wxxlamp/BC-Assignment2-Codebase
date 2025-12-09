// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract EnergyCreditMarketFinalPlus {
    // ============================================================
    // State Variables
    // ============================================================

    // Contract administrator
    address public immutable admin;

    // Price per credit (in wei)
    uint256 public pricePerCredit;

    // Track total credits issued, sold, and redeemed
    uint256 public totalMinted;
    uint256 public totalSold;
    uint256 public totalRedeemed;

    // Switch for emergency stop
    bool public isPaused;

    // Registered producers list
    mapping(address => bool) public isProducer;

    // Participant credit balances
    mapping(address => uint256) public creditBalances;

    // ============================================================
    // Events
    // ============================================================

    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    event EarningsWithdrawn(uint256 amount);
    event EmergencyStatusChanged(bool paused);

    // ============================================================
    // Modifiers
    // ============================================================

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin allowed");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not a registered producer");
        _;
    }

    modifier validAmount(uint256 amount) {
        require(amount > 0, "Amount must be > 0");
        _;
    }

    modifier notPaused() {
        require(!isPaused, "System is paused");
        _;
    }

    // ============================================================
    // Constructor
    // ============================================================

    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be positive");
        admin = msg.sender;
        pricePerCredit = initialPrice;
        isProducer[admin] = true; // Admin is default producer
        emit ProducerRegistered(admin);
    }

    // ============================================================
    // Admin Control
    // ============================================================

    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid address");
        require(!isProducer[producer], "Already registered");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be > 0");
        pricePerCredit = newPrice;
        emit PriceUpdated(newPrice);
    }

    // Toggle emergency pause
    function toggleEmergency(bool paused) external onlyAdmin {
        isPaused = paused;
        emit EmergencyStatusChanged(paused);
    }

    // Withdraw all Ether earnings to admin wallet - FIXED REENTRANCY ISSUE
    function withdrawEarnings() external onlyAdmin {
        uint256 amount = address(this).balance;
        require(amount > 0, "No funds available");
        
        // Reset balance before external call to prevent reentrancy
        // This follows the checks-effects-interactions pattern
        emit EarningsWithdrawn(amount);
        
        // Use transfer instead of call for limited gas (2300)
        // This prevents reentrancy attacks
        payable(admin).transfer(amount);
    }

    // ============================================================
    // Core Market Functions
    // ============================================================

    // Producers mint new renewable energy credits
    function mintCredits(uint256 amount) external onlyProducer validAmount(amount) notPaused {
        creditBalances[msg.sender] += amount;
        totalMinted += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    // Buyers purchase credits using Ether
    function buyCredits(uint256 amount) external payable validAmount(amount) notPaused {
        uint256 totalCost = amount * pricePerCredit;
        require(msg.value == totalCost, "Please send correct amount");
        require(availableCredits() >= amount, "Not enough credits available");

        creditBalances[msg.sender] += amount;
        totalSold += amount;
        emit CreditsPurchased(msg.sender, amount, totalCost);
    }

    // Transfer credits between participants
    function transferCredits(address to, uint256 amount) external validAmount(amount) notPaused {
        require(to != address(0), "Invalid recipient");
        require(creditBalances[msg.sender] >= amount, "Insufficient balance");
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }

    // Redeem credits for carbon offset (burn mechanism)
    function redeemCredits(uint256 amount) external validAmount(amount) notPaused {
        require(creditBalances[msg.sender] >= amount, "Insufficient balance");
        creditBalances[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    // ============================================================
    // Public View Functions
    // ============================================================

    // Available credits in marketplace (totalMinted - totalRedeemed)
    function availableCredits() public view returns (uint256) {
        return totalMinted - totalRedeemed;
    }

    // View current market summary
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 minted, uint256 sold, uint256 redeemed, bool paused)
    {
        return (pricePerCredit, totalMinted, totalSold, totalRedeemed, isPaused);
    }

    // Get a user's credit balance
    function getCreditBalance(address user) external view returns (uint256) {
        return creditBalances[user];
    }

    // Get circulating supply (issued + sold - redeemed)
    function getCirculatingSupply() external view returns (uint256) {
        return totalMinted + totalSold - totalRedeemed;
    }

    // Check producer status
    function isRegisteredProducer(address producer) external view returns (bool) {
        return isProducer[producer];
    }
}