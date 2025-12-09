// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract EnergyCreditMarket {
    address public admin;
    uint256 public price; // Wei per credit

    mapping(address => bool) public isProducer;
    mapping(address => uint256) public balance;

    // Current outstanding supply of credits in circulation
    uint256 public totalSupply;

    // Additional market metrics
    uint256 public totalIssued;   // Credits minted by producers
    uint256 public totalSold;     // Credits purchased via buyCredits
    uint256 public totalRedeemed; // Credits redeemed (burned)

    event ProducerRegistered(address producer);
    event ProducerRemoved(address producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(
        address indexed from,
        address indexed to,
        uint256 amount
    );
    event CreditsRedeemed(address indexed user, uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);
    event Withdrawn(address indexed to, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not a producer");
        _;
    }

    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be > 0");
        admin = msg.sender;
        price = initialPrice;
    }

    // --- Admin functions ---

    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer");
        require(!isProducer[producer], "Already producer");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    function removeProducer(address producer) external onlyAdmin {
        require(isProducer[producer], "Not producer");
        isProducer[producer] = false;
        emit ProducerRemoved(producer);
    }

    // Optional extension: dynamic pricing
    function setPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be > 0");
        uint256 old = price;
        price = newPrice;
        emit PriceUpdated(old, newPrice);
    }

    // Admin can withdraw accumulated ETH from credit sales
    function withdraw(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "Invalid recipient");
        require(amount <= address(this).balance, "Insufficient ETH");
        to.transfer(amount);
        emit Withdrawn(to, amount);
    }

    // --- Core market functions ---

    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be > 0");

        balance[msg.sender] += amount;

        totalIssued += amount;
        totalSupply += amount;

        emit CreditsMinted(msg.sender, amount);
    }

    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be > 0");
        uint256 cost = amount * price;
        require(msg.value >= cost, "Insufficient ETH sent");

        balance[msg.sender] += amount;

        totalSold += amount;
        totalSupply += amount;

        emit CreditsPurchased(msg.sender, amount, cost);

        // Refund any excess ETH sent by mistake
        if (msg.value > cost) {
            payable(msg.sender).transfer(msg.value - cost);
        }
    }

    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient");
        require(balance[msg.sender] >= amount, "Not enough credits");

        balance[msg.sender] -= amount;
        balance[to] += amount;

        emit CreditsTransferred(msg.sender, to, amount);
    }

    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        require(balance[msg.sender] >= amount, "Not enough credits");
        require(totalSupply >= amount, "Insufficient supply");

        balance[msg.sender] -= amount;

        totalRedeemed += amount;
        totalSupply -= amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    function getMarketSummary()
        external
        view
        returns (uint256, uint256, uint256)
    {
        // Returns current price, current total supply in circulation, and total redeemed
        return (price, totalSupply, totalRedeemed);
    }
}
