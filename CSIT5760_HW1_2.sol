// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract RenewableEnergyCreditMarket {
    // Admin will only be the creator of this contract, which allows adding providers
    address public immutable admin;
    uint256 public pricePerCredit; // in wei
    uint256 public totalSupply;
    uint256 public totalRedeemed;

    // Used in the onlyProducer modifier, addresses stored as true in the mapping can have access to producer functions (Minting tokens)
    mapping(address => bool) public isProducer;
    // Token balances per address
    mapping(address => uint256) public balances;

    event ProducerRegistered(address producer);
    event CreditsMinted(address producer, uint256 amount);
    event CreditsPurchased(address buyer, uint256 amount);
    event CreditsTransferred(address from, address to, uint256 amount);
    event CreditsRedeemed(address redeemer, uint256 amount);
    event PriceUpdated(uint256 newPrice);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not a registered producer");
        _;
    }

    constructor(uint256 initialPrice) {
        admin = msg.sender;
        pricePerCredit = initialPrice;
    }

    function registerProducer(address producer) external onlyAdmin {
        // Adds address to the producer mapping, allow the address to mint token
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be positive");
        // Token minting is done by adding balances to the producer's own balance, then the new tokens can be transferred to other wallets aater by paying them from the producer's own wallet
        balances[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be positive");
        uint256 totalCost = amount * pricePerCredit;
        require(msg.value >= totalCost, "Insufficient payment");

        // Update state before external call
        balances[msg.sender] += amount;

        // Refund excess if any using call instead of transfer
        if (msg.value > totalCost) {
            uint256 refundAmount = msg.value - totalCost;
            (bool success, ) = msg.sender.call{value: refundAmount}("");
            require(success, "Refund failed");
        }

        emit CreditsPurchased(msg.sender, amount);
    }

    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be positive");
        // Prevents overdrawing
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        balances[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }

    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be positive");
        // Prevents overdrawing
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    function getMarketSummary() external view returns (
        uint256 price,
        uint256 _totalSupply,
        uint256 _totalRedeemed
    ) {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    // Optional extension for dynamic pricing
    function setPrice(uint256 newPrice) external onlyAdmin {
        pricePerCredit = newPrice;
        emit PriceUpdated(newPrice);
    }
}