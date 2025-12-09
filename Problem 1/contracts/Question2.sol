// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract EnergyCreditPlatform is ERC20, Ownable {
    // Price per credit in Wei
    uint256 public price;

    // Total redeemed credits
    uint256 public totalRedeemed;

    // Registered producers
    mapping(address => bool) public isProducer;

    // Event for minting, buying, redeeming
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);
    event PriceUpdated(uint256 newPrice);

    constructor(uint256 initialPrice) ERC20("EnergyCredit", "REC") Ownable(msg.sender) {
        require(initialPrice > 0, "Initial price must be greater than 0");
        price = initialPrice;
    }

    // Admin registers a producer
    function registerProducer(address producer) external onlyOwner {
        require(producer != address(0), "Invalid producer address");
        require(!isProducer[producer], "Producer already registered");
        isProducer[producer] = true;
    }

    // Producer mints new credits
    function mintCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");
        require(isProducer[msg.sender], "Not a registered producer");
        _mint(msg.sender, amount);
        emit CreditsMinted(msg.sender, amount);
    }

    // Buy credits with Ether
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be greater than 0");
        uint256 cost = amount * price;
        require(msg.value == cost, "Incorrect Ether amount sent");
        _mint(msg.sender, amount);
        emit CreditsBought(msg.sender, amount);
    }

    // Transfer credits (overrides ERC20 to add require)
    function transferCredits(address to, uint256 amount) external {
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");
        transfer(to, amount);
    }

    // Redeem (burn) credits
    function redeemCredits(uint256 amount) external {
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");
        _burn(msg.sender, amount);
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    // Get market summary
    function getMarketSummary() external view returns (uint256, uint256, uint256) {
        return (price, totalSupply(), totalRedeemed);
    }

    // Optional: Admin adjusts price
    function setPrice(uint256 newPrice) external onlyOwner {
        require(newPrice > 0, "Price must be greater than 0");
        price = newPrice;
        emit PriceUpdated(newPrice);
    }

    // Withdraw Ether (only owner)
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No Ether to withdraw");
        payable(owner()).transfer(balance);
    }
}