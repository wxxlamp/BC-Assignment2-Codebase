// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @author LAM Calvin, SID:21023706

contract EnergyCreditTrading {
    address private immutable admin;
    uint256 private price;
    uint256 private overallSupply;
    uint256 private totalRedeemed;

    // Producer whitelist
    mapping(address => bool) private isProducer;

    // Credit Balance
    mapping(address => uint256) private balanceOf;

    // Events
    event ProducerRegistered(address indexed producer, uint256 timesatamp);
    event CreditsMinted(address indexed producer, uint256 amount, uint256 timesatamp);
    event CreditsBought(address indexed buyer, uint256 amount, uint256 totalCost, uint256 timesatamp);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount, uint256 timesatamp);
    event CreditsRedeemed(address indexed redeemer, uint256 amoun, uint256 timesatampt);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice, uint256 timestamp);

    // Modifiers
    // Admin Verification
    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin, No Permission to execute this function");
        _;
    }
    //Producer Verification
    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not a producer");
        _;
    }
    //Normal User Verification
    modifier onlyNormalUser() {
    require(msg.sender != admin, "Admin account cannot buy credits! Please change an address to proceed.");
    require(!isProducer[msg.sender], "Producer cannot buy credits! Please change an address to proceed.");
    _;
}

    constructor(uint256 initialPrice){
        admin = msg.sender;
        price = initialPrice; // Set Price for 1 credit in wei
    }
    //Admin can register selected address to be a producer and append to the whitelist
    function registerProducer(address producer) external onlyAdmin {
        require(balanceOf[producer] == 0, "User cannot become producer with existing credits"); //If admin make a noraml user with credits in their account to become a producer, it will lock the account's credit so need to prevent this 
        isProducer[producer] = true;
        emit ProducerRegistered(producer, block.timestamp);
    }
    //Producer can mint Credit and it will be recorded to the total supplying amount 
    function mintCredits(uint256 amount) external onlyProducer {
        balanceOf[msg.sender] += amount;
        overallSupply += amount;
        emit CreditsMinted(msg.sender, amount, block.timestamp);
    }

    //User can buy credit by entering the correct ether value depends on the ammount they want
    //User should select the value of wei (price*amount) and enter the amounts of credit to buy
    //E.g If they want to buy 3 credit in price of 10 wei, they should select 30 wei and enter 3 in the deposit column
    //The buyCredit function is restricted to be used only for user accounts

    function buyCredits(uint256 amount) external payable onlyNormalUser {
        uint256 cost = price * amount;
        require(amount > 0, "Amount must be greater than zero"); //Invalid amounts
        require(amount <= overallSupply , "Requested amount exceeds total supply available"); //Invalid amounts
        require(msg.value == cost, "Incorrect Ether value sent, Please send Ether value based on (amount*price)");
        balanceOf[msg.sender] += amount;
        overallSupply -= amount; //Decreasing the total supply ammount after each purchase of credit
        emit CreditsBought(msg.sender, amount, cost, block.timestamp);
    }

    //User can transfer credits if have sufficient ammount
    //Only Normal user can proceed this transferCredits function and Normal user can receieved the transferred credits

    function transferCredits(address to, uint256 amount) external onlyNormalUser {
        require(balanceOf[msg.sender] >= amount, "Insufficient credits");//
        require(to != admin, "Cannot transfer to an admin account");
        require(!isProducer[to], "Cannot transfer to a producer account");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount, block.timestamp);
    }

    //User can redeem their credit if they have sufficient ammount and it will be updated to the total redeemed record
    function redeemCredits(uint256 amount) external onlyNormalUser {
        require(balanceOf[msg.sender] >= amount, "Insufficient credits");
        balanceOf[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount, block.timestamp);
    }

    // Market metrics summary (no shadowing and single variable name)
    function getMarketSummary() external view returns (uint256 Price, uint256 OverallSupply, uint256 TotalRedeemed) {
        return (price, overallSupply, totalRedeemed);
    }

    //Optional Part:

    // Admin-only: reset price based on market demand
    function setPrice(uint256 newPrice) external onlyAdmin {
    uint256 oldPrice = price;
    price = newPrice;
    emit PriceUpdated(oldPrice, newPrice, block.timestamp);
}

    // Public: check credit balance of any user
    function getCreditBalance(address user) external view returns (uint256) {
    return balanceOf[user];
    }

    // Optional helper: withdraw full balance
    function withdrawAll(address payable to) external onlyAdmin {
        require(to != address(0), "Invalid recipient");
        to.transfer(address(this).balance);
    }
}
