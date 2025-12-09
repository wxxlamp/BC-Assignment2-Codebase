// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Import OpenZeppelin's ReentrancyGuard (fix reentrancy vulnerability)
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract EnergyCreditTrading is ReentrancyGuard {
    // State Variables
    address public immutable admin; // Contract admin (deployer)
    uint256 public price; // Price per credit (in Wei)
    uint256 public totalSupply; // Total issued credits
    uint256 public totalRedeemed; // Total redeemed credits
    uint256 public immutable maxTotalSupply; // New: Total credit cap (fix inflation vulnerability)
    // Authorized producers: address → is verified producer
    mapping(address => bool) private _authorizedProducers;
    // Credit balances: address → held credits
    mapping(address => uint256) private _creditBalances;

    // Events
    event ProducerRegistered(address indexed producer, uint256 timestamp);
    event CreditsMinted(address indexed producer, uint256 amount, uint256 newTotalSupply);
    event CreditsBought(address indexed buyer, uint256 amount, uint256 costInWei);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount, uint256 newTotalRedeemed);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice, uint256 timestamp);

    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == admin, "EnergyCredit: Only admin");
        _;
    }
    modifier onlyAuthorizedProducer() {
        require(_authorizedProducers[msg.sender], "EnergyCredit: Unauthorized producer");
        _;
    }

    // Constructor (add maxTotalSupply parameter)
    constructor(uint256 initialPrice, uint256 _maxTotalSupply) {
        require(initialPrice > 0, "EnergyCredit: Price must be positive");
        require(_maxTotalSupply > 0, "EnergyCredit: Max supply must be positive");
        admin = msg.sender;
        price = initialPrice;
        maxTotalSupply = _maxTotalSupply;
    }

    // Admin Functions
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "EnergyCredit: Zero address invalid");
        require(!_authorizedProducers[producer], "EnergyCredit: Producer already registered");
        _authorizedProducers[producer] = true;
        emit ProducerRegistered(producer, block.timestamp);
    }

    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "EnergyCredit: Price must be positive");
        emit PriceUpdated(price, newPrice, block.timestamp);
        price = newPrice;
    }

    // Producer Functions (add maxTotalSupply check)
    function mintCredits(uint256 amount) external onlyAuthorizedProducer {
        require(amount > 0, "EnergyCredit: Amount must be positive");
        require(totalSupply + amount <= maxTotalSupply, "EnergyCredit: Max supply exceeded"); // Fix inflation vulnerability
        unchecked {
            _creditBalances[msg.sender] += amount;
            totalSupply += amount;
        }
        emit CreditsMinted(msg.sender, amount, totalSupply);
    }

    // User Functions (add nonReentrant modifier to fix reentrancy vulnerability)
    function buyCredits(uint256 amount) external payable nonReentrant {
        require(amount > 0, "EnergyCredit: Amount must be positive");
        uint256 totalCost = amount * price;
        require(msg.value >= totalCost, "EnergyCredit: Insufficient ETH sent");
        unchecked {
            _creditBalances[msg.sender] += amount;
        }
        if (msg.value > totalCost) {
            (bool refundSuccess, ) = msg.sender.call{value: msg.value - totalCost}("");
            require(refundSuccess, "EnergyCredit: Refund failed");
        }
        emit CreditsBought(msg.sender, amount, totalCost);
    }

    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "EnergyCredit: Zero address invalid");
        require(amount > 0, "EnergyCredit: Amount must be positive");
        require(_creditBalances[msg.sender] >= amount, "EnergyCredit: Insufficient balance");
        unchecked {
            _creditBalances[msg.sender] -= amount;
            _creditBalances[to] += amount;
        }
        emit CreditsTransferred(msg.sender, to, amount);
    }

    function redeemCredits(uint256 amount) external {
        require(amount > 0, "EnergyCredit: Amount must be positive");
        require(_creditBalances[msg.sender] >= amount, "EnergyCredit: Insufficient balance");
        unchecked {
            _creditBalances[msg.sender] -= amount;
            totalRedeemed += amount;
        }
        emit CreditsRedeemed(msg.sender, amount, totalRedeemed);
    }

    // Query Functions
    function getMarketSummary() external view returns (uint256, uint256, uint256) {
        return (price, totalSupply, totalRedeemed);
    }

    function getCreditBalance(address account) external view returns (uint256) {
        return _creditBalances[account];
    }

    receive() external payable {
        revert("EnergyCredit: Direct ETH transfer not allowed. Use buyCredits()");
    }
}