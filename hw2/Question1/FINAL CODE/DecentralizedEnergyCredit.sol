// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract DecentralizedEnergyCredit is ERC20, Ownable {
    mapping(address => bool) public registeredProducers;
    uint256 public creditPrice; 
    uint256 public totalRedeemed;

    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount);
    event CreditsRedeemed(address indexed user, uint256 amount);
    event CreditPriceUpdated(uint256 newPrice);

    // 构造函数：初始化 ERC20，并可选地转移 ownership
    constructor(string memory name, string memory symbol, address initialOwner) 
        ERC20(name, symbol)
    {
        // 部署后立即将 owner 转给 initialOwner（如果和部署者不同）
        if (initialOwner != msg.sender) {
            transferOwnership(initialOwner);
        }
    }

    function registerProducer(address producer) external onlyOwner {
        require(!registeredProducers[producer], "Producer already registered");
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }

    function mintCredits(uint256 amount) external {
        require(registeredProducers[msg.sender], "Only registered producers can mint");
        require(amount > 0, "Amount must be positive");
        _mint(msg.sender, amount);
        emit CreditsMinted(msg.sender, amount);
    }

    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be positive");
        require(creditPrice > 0, "Credit price not set");
        uint256 totalCost = amount * creditPrice;
        require(msg.value >= totalCost, "Insufficient ETH sent");

        _mint(msg.sender, amount);
        emit CreditsBought(msg.sender, amount);
    }

    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be positive");
        require(balanceOf(msg.sender) >= amount, "Insufficient credits");

        _burn(msg.sender, amount);
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    function getMarketSummary() external view returns (uint256 price, uint256 totalSupply_, uint256 totalRedeemed_) {
        price = creditPrice;
        totalSupply_ = totalSupply();
        totalRedeemed_ = totalRedeemed;
    }

    function setCreditPrice(uint256 newPrice) external onlyOwner {
        creditPrice = newPrice;
        emit CreditPriceUpdated(newPrice); // ✅ add this
    }

    // 可选：允许 owner 提取合约中的 ETH
    function withdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
}