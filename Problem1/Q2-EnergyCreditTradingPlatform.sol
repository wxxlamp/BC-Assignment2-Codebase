// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title Renewable Energy Credit Token (REC)
contract EnergyCreditToken is ERC20, Ownable {
    constructor() ERC20("Renewable Energy Credit", "REC") Ownable(msg.sender) {}

    /// @notice Mint new credits (only market contract or admin)
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    /// @notice Burn credits when redeemed
    function burn(address from, uint256 amount) external onlyOwner {
        _burn(from, amount);
    }
}

/// @title Decentralized Energy Credit Trading Platform
contract EnergyCreditMarket {
    address immutable public admin;
    uint256 public pricePerCredit; // in Wei
    EnergyCreditToken immutable public token;

    mapping(address => bool) public isProducer;

    uint256 public totalRedeemed;

    event ProducerRegistered(address producer);
    event CreditsMinted(address producer, uint256 amount);
    event CreditsPurchased(address buyer, uint256 amount, uint256 value);
    event CreditsRedeemed(address redeemer, uint256 amount);
    event PriceUpdated(uint256 newPrice);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not producer");
        _;
    }

    constructor(uint256 initialPrice) {
        admin = msg.sender;
        pricePerCredit = initialPrice;
        token = new EnergyCreditToken();
        token.transferOwnership(address(this)); // Market contract controls mint/burn
    }

    /// @notice Register a verified energy producer
    function registerProducer(address producer) external onlyAdmin {
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    /// @notice Mint new credits (only producers)
    function mintCredits(uint256 amount) external onlyProducer {
        emit CreditsMinted(msg.sender, amount);
        token.mint(msg.sender, amount);
    }

    /// @notice Buy credits by sending Ether
    function buyCredits(uint256 amount) external payable {
        uint256 cost = amount * pricePerCredit;
        require(msg.value >= cost, "Insufficient payment");

        emit CreditsPurchased(msg.sender, amount, msg.value);
        token.mint(msg.sender, amount);

        if (msg.value > cost) {
            payable(msg.sender).transfer(msg.value - cost);
        }
    }

    /// @notice Redeem credits (burn them)
    function redeemCredits(uint256 amount) external {
        require(token.balanceOf(msg.sender) >= amount, "Insufficient credits"); // Fix

        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
        token.burn(msg.sender, amount);
    }

    /// @notice Get market summary
    function getMarketSummary() external view returns (uint256 price, uint256 supply, uint256 redeemed) {
        return (pricePerCredit, token.totalSupply(), totalRedeemed);
    }

    /// @notice Admin can update price
    function updatePrice(uint256 newPrice) external onlyAdmin {
        pricePerCredit = newPrice;
        emit PriceUpdated(newPrice);
    }
}
