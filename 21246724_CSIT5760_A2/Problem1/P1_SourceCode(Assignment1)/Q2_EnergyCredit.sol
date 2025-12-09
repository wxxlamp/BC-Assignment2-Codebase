// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract EnergyCredit {
    address public admin;
    uint256 public pricePerCredit;

    uint256 public totalSupply;
    uint256 public totalIssued;
    uint256 public totalSold;
    uint256 public totalRedeemed;

    mapping(address => uint256) public balances;
    mapping(address => bool) public isProducer;

    uint256 public marketInventory;

    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 totalPrice);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed user, uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);
    event FundsWithdrawn(address indexed to, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not a registered producer");
        _;
    }

    constructor(uint256 _pricePerCredit) {
        require(_pricePerCredit > 0, "Price must be > 0");
        admin = msg.sender;
        pricePerCredit = _pricePerCredit;
    }

    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be > 0");
        uint256 old = pricePerCredit;
        pricePerCredit = newPrice;
        emit PriceUpdated(old, newPrice);
    }

    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be > 0");

        marketInventory += amount;

        totalSupply += amount;
        totalIssued += amount;

        emit CreditsMinted(msg.sender, amount);
    }

    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be > 0");
        uint256 cost = amount * pricePerCredit;
        require(msg.value == cost, "Incorrect Ether sent");
        require(marketInventory >= amount, "Not enough credits in market");

        marketInventory -= amount;
        balances[msg.sender] += amount;

        totalSold += amount;

        emit CreditsPurchased(msg.sender, amount, msg.value);
    }

    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        balances[to] += amount;

        emit CreditsTransferred(msg.sender, to, amount);
    }

    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;

        totalSupply -= amount;
        totalRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    function getMarketSummary()
        external
        view
        returns (
            uint256 price,
            uint256 currentSupply,
            uint256 totalRedeemed_
        )
    {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    function withdrawFunds(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "Invalid address");
        require(address(this).balance >= amount, "Insufficient contract balance");

        (bool success, ) = to.call{value: amount}("");
        require(success, "Withdraw failed");

        emit FundsWithdrawn(to, amount);
    }

    receive() external payable {}
}
