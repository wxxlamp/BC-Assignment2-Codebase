// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26; 
/**
 * ✔ Updated from ^0.8.20 → ^0.8.26 to avoid known compiler bugs
 */

/// @title Decentralized Energy Credit Trading Platform (Problem 2)
/// @author Zhuang Yuting
/// @notice Simple on-chain market for 1-credit = 1 kWh units. 
contract EnergyCredits {

    /**
     * ✔ FIX (V5): admin should be immutable 
     * → prevents accidental modification and saves gas
     */
    address public immutable admin;

    uint256 public pricePerCredit; // in wei

    mapping(address => bool) public registeredProducer;
    mapping(address => uint256) public balanceOf;

    uint256 public totalSupply;    
    uint256 public totalRedeemed;  
    uint256 public totalIssued;    

    // Events
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsBought(address indexed buyer, uint256 amount, uint256 paid);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);

    /**
     * ✔ FIX (V1): Add missing event for price change
     */
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Admin only");
        _;
    }

    modifier onlyProducer() {
        require(registeredProducer[msg.sender], "Producer only");
        _;
    }

    constructor(uint256 initialPriceWei) {
        require(initialPriceWei > 0, "Price must be > 0");

        admin = msg.sender;  // immutable assignment
        pricePerCredit = initialPriceWei;
    }

    /// @notice Admin registers a producer
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Zero address");
        registeredProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    /// @notice Producers mint new credits to their address
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be > 0");
        balanceOf[msg.sender] += amount;
        totalSupply += amount;
        totalIssued += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    /// @notice Buy credits by sending Ether equal to amount * pricePerCredit
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be > 0");
        uint256 required = pricePerCredit * amount;
        require(msg.value == required, "Incorrect Ether sent");
        balanceOf[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsBought(msg.sender, amount, msg.value);
    }

    /// @notice Transfer credits to another user
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Zero address");
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");

        unchecked {
            balanceOf[msg.sender] -= amount;
            balanceOf[to] += amount;
        }

        emit CreditsTransferred(msg.sender, to, amount);
    }

    /// @notice Redeem (burn) credits for carbon offset
    function redeemCredits(uint256 amount) external {
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");

        unchecked {
            balanceOf[msg.sender] -= amount;
            totalSupply -= amount;
            totalRedeemed += amount;
        }

        emit CreditsRedeemed(msg.sender, amount);
    }

    /// @notice Admin can adjust price (optional dynamic pricing)
    function setPrice(uint256 newPriceWei) external onlyAdmin {
        require(newPriceWei > 0, "Price must be > 0");

        /**
         * ✔ FIX (V1): emit an event when changing a critical state variable
         */
        emit PriceUpdated(pricePerCredit, newPriceWei);
        pricePerCredit = newPriceWei;
    }

    /// @notice Market summary: price, circulating supply, total redeemed
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 circulatingSupply, uint256 redeemed)
    {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    /// @notice Allow admin to withdraw Ether proceeds from sales
    function withdraw(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "Zero address");
        require(amount <= address(this).balance, "Insufficient contract balance");
        to.transfer(amount);
    }

    // Receive ETH
    receive() external payable {}
}
