// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title EnergyCreditMarket
/// @notice Decentralized Renewable Energy Certificate (REC) market: producers mint, users buy, transfer, and redeem (redeem = burn)
/// @dev Implements a simple internal “credit” token model (non-ERC20) and keeps statistical data
contract EnergyCreditMarket {
    // Admin (market owner)
    address public admin;

    // Price per credit (wei)
    uint256 public pricePerCredit;

    // Producer whitelist
    mapping(address => bool) public isProducer;

    // Balances and supply
    mapping(address => uint256) private balances;
    uint256 public totalSupply;
    uint256 public totalIssued;    // cumulative minted
    uint256 public totalSold;      // cumulative sold (via buyCredits)
    uint256 public totalRedeemed;  // cumulative redeemed (burned)

    // Events
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount, uint256 paidWei);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed who, uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);

    modifier onlyAdmin() {
        require(msg.sender == admin, "only admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "not producer");
        _;
    }

    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "price>0");
        admin = msg.sender;
        pricePerCredit = initialPrice;
    }

    /// @notice Admin registers a producer
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "zero");
        require(!isProducer[producer], "already");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    /// @notice Producer mints new credits (increases their balance and total supply)
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "amount>0");
        balances[msg.sender] += amount;
        totalSupply += amount;
        totalIssued += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    /// @notice User buys credits by paying ETH (must send correct amount)
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "amount>0");
        uint256 cost = amount * pricePerCredit;
        require(msg.value == cost, "incorrect ETH");
        // credit buyer from system supply (assume market sells from unallocated supply)
        balances[msg.sender] += amount;
        totalSupply += amount;
        totalSold += amount;
        emit CreditsBought(msg.sender, amount, msg.value);
    }

    /// @notice Transfer credits to another address
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "zero");
        require(amount > 0, "amount>0");
        require(balances[msg.sender] >= amount, "insufficient");
        unchecked {
            balances[msg.sender] -= amount;
            balances[to] += amount;
        }
        emit CreditsTransferred(msg.sender, to, amount);
    }

    /// @notice Redeem (burn) credits to offset carbon emissions
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "amount>0");
        require(balances[msg.sender] >= amount, "insufficient");
        unchecked {
            balances[msg.sender] -= amount;
            totalSupply -= amount;
            totalRedeemed += amount;
        }
        emit CreditsRedeemed(msg.sender, amount);
    }

    /// @notice Returns the balance of an address
    function getBalance(address who) external view returns (uint256) {
        return balances[who];
    }

    /// @notice Market summary: price per credit, total supply, total redeemed
    function getMarketSummary() external view returns (uint256 price, uint256 Supply, uint256 Redeemed) {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    /// @notice Admin can adjust the price 
    function setPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "price>0");
        uint256 old = pricePerCredit;
        pricePerCredit = newPrice;
        emit PriceUpdated(old, newPrice);
    }

    /// @notice Admin can withdraw ETH from the contract (sales revenue)
    function withdrawETH(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "zero");
        require(address(this).balance >= amount, "insufficient");
        to.transfer(amount);
    }

    // Allow contract to receive ETH (for direct funding)
    receive() external payable {}
}
