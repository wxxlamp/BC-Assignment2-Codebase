// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract RenewableEnergyCreditMarket {
    address public admin;
    uint256 public pricePerCredit;
    uint256 public totalSupply;
    uint256 public totalRedeemed;

    mapping(address => bool) public isProducer;
    mapping(address => uint256) public balances;

    event ProducerRegistered(address producer);
    event CreditsMinted(address producer, uint256 amount);
    event CreditsPurchased(address buyer, uint256 amount);
    event CreditsTransferred(address from, address to, uint256 amount);
    event CreditsRedeemed(address redeemer, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can call this function");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Only registered producers can mint credits");
        _;
    }

    constructor(uint256 initialPrice) {
        admin = msg.sender;
        pricePerCredit = initialPrice;
    }


    // 1. registerProducer(only for admin)
    function registerProducer(address producer) external onlyAdmin {
        require(!isProducer[producer], "Producer already registered");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    // 2. mint credits(only for producer)
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be positive");
        balances[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    // 3. buy credits(everyone can do this)
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be positive");
        uint256 totalCost = amount * pricePerCredit;
        require(msg.value >= totalCost, "Insufficient ETH sent");
        balances[msg.sender] += amount;
        emit CreditsPurchased(msg.sender, amount);
        // return eth
        if (msg.value > totalCost) {
            payable(msg.sender).transfer(msg.value - totalCost);
        }
    }

    // 4. transfer credits
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient");
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        balances[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }

    // 5. redeem credits
    function redeemCredits(uint256 amount) external {
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    // 6. check the market summary
    function getMarketSummary()
        external
        view
        returns (
            uint256 price,
            uint256 supply,
            uint256 redeemed
        )
    {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    // 7. adjust price(only for admin)
    function setPrice(uint256 newPrice) external onlyAdmin {
        pricePerCredit = newPrice;
    }
}