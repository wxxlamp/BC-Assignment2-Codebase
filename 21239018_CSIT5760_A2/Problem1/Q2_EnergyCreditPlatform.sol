// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

contract EnergyCreditPlatform {
    uint256 private _totalSupply;
    uint256 private _totalRedeemed;
    uint256 private _creditPriceWei;

    address public immutable admin;
    mapping(address => uint256) public balances;
    mapping(address => bool) public registeredProducers;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 costInWei);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);
    event EtherWithdrawn(address indexed admin, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can call this function");
        _;
    }

    modifier onlyProducer() {
        require(registeredProducers[msg.sender], "Only registered producers can call this function");
        _;
    }

    constructor(uint256 initialPriceWei) {
        admin = msg.sender;
        _creditPriceWei = initialPriceWei;
    }
    
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Cannot register zero address");
        require(!registeredProducers[producer], "Producer already registered");
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }

    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than zero");
        _totalSupply += amount;
        balances[msg.sender] += amount;
        emit CreditsMinted(msg.sender, amount);
        emit Transfer(address(0), msg.sender, amount);
    }

    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be greater than zero");
        uint256 totalCost = amount * _creditPriceWei;
        require(msg.value >= totalCost, "Insufficient Ether sent for purchase");

        // Refund excess Ether
        if (msg.value > totalCost) {
            uint256 excess = msg.value - totalCost;
            payable(msg.sender).transfer(excess);
        }

        balances[msg.sender] += amount;
        emit CreditsPurchased(msg.sender, amount, totalCost);
        emit Transfer(address(0), msg.sender, amount);
    }
    
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Cannot transfer to zero address");
        require(amount > 0, "Amount must be greater than zero");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        balances[to] += amount;
        emit Transfer(msg.sender, to, amount);
    }

    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than zero");
        require(balances[msg.sender] >= amount, "Insufficient balance to redeem");

        balances[msg.sender] -= amount;
        _totalRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
        emit Transfer(msg.sender, address(0), amount);
    }

    function getMarketSummary() external view returns (uint256 price, uint256 totalSupply, uint256 totalRedeemed) {
        return (_creditPriceWei, _totalSupply, _totalRedeemed);
    }

    function updateCreditPrice(uint256 newPriceWei) external onlyAdmin {
        require(newPriceWei > 0, "Price must be greater than zero");
        uint256 oldPriceWei = _creditPriceWei;
        _creditPriceWei = newPriceWei;
        emit PriceUpdated(oldPriceWei, newPriceWei);
    }

    function withdrawEther(uint256 amount) external onlyAdmin {
        require(amount <= address(this).balance, "Insufficient contract balance");
        payable(admin).transfer(amount);
        emit EtherWithdrawn(admin, amount);
    }
}