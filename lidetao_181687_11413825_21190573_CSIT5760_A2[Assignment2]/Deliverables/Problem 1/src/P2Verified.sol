// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/utils/Address.sol";

contract DecentralizedEnergyCreditTradingPlatform is ERC20 {
    using Address for address payable;

    address public immutable ADMIN;
    uint256 public immutable PRICE;

    uint256 public totalRedeemed;
    mapping(address => bool) public producers;

    error NotAdmin();
    error NotProducer();
    error InvalidAmount();
    error InsufficientPayment();
    error InsufficientBalance();

    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount);
    event CreditsTransfered(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);

    constructor(uint256 initialPrice) ERC20("MyRenewableEnergyCredit", "MREC") {
        ADMIN = msg.sender;
        PRICE = initialPrice;
    }

    function registerProducer(address producer) external {
        if (msg.sender != ADMIN) revert NotAdmin();
        producers[producer] = true;
        emit ProducerRegistered(producer);
    }

    function mintCredits(uint256 amount) external {
        if (amount == 0) revert InvalidAmount();
        if (!producers[msg.sender]) revert NotProducer();
        _mint(msg.sender, amount);
        emit CreditsMinted(msg.sender, amount);
    }

    function buyCredits(uint256 amount) external payable {
        if (amount == 0) revert InvalidAmount();
        uint256 cost = amount * PRICE;
        if (msg.value < cost) revert InsufficientPayment();
        _mint(msg.sender, amount);
        emit CreditsBought(msg.sender, amount);
        if (msg.value > cost) {
            payable(msg.sender).transfer(msg.value - cost);
        }
    }

    function transferCredits(address to, uint256 amount) external {
        if (amount == 0) revert InvalidAmount();
        _transfer(msg.sender, to, amount);
        emit CreditsTransfered(msg.sender, to, amount);
    }

    function redeemCredits(uint256 amount) external {
        if (amount == 0) revert InvalidAmount();
        if (balanceOf(msg.sender) < amount) revert InsufficientBalance();
        _burn(msg.sender, amount);
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    function getMarketSummary() external view returns (uint256 price, uint256 totalSupply_, uint256 totalRedeemed_) {
        return (PRICE, totalSupply(), totalRedeemed);
    }
}