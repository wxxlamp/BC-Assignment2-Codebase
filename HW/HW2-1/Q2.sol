// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title EnergyCreditTrading
 * @dev A decentralized marketplace for renewable energy credits (RECs)
 * where producers can issue credits and consumers can buy, transfer, or redeem them.
 * One credit represents 1 kWh of green energy.
 */
contract EnergyCreditTrading {
    // State Variables
    address public immutable admin;
    uint256 public creditPrice; // Price per credit in wei
    uint256 public totalCreditsIssued;
    uint256 public totalCreditsRedeemed;
    
    // Mappings
    mapping(address => bool) private registeredProducers;
    mapping(address => uint256) private creditBalances;
    
    // Events
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount, uint256 newTotalSupply);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 totalCost, uint256 newBalance);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount, uint256 totalRedeemed);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);
    event FundsWithdrawn(address indexed admin, uint256 amount);

    /**
     * @dev Initializes the contract with initial credit price
     * @param initialPrice Per-credit price in wei
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be greater than zero");
        
        admin = msg.sender;
        creditPrice = initialPrice;
    }

    /**
     * @dev Allows the admin to register new energy producers
     * @param producer Address of the producer to register
     */
    function registerProducer(address producer) external {
        require(msg.sender == admin, "Only admin can register producers");
        require(producer != address(0), "Producer address cannot be zero");
        require(!registeredProducers[producer], "Producer already registered");
        
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }

    /**
     * @dev Enables registered producers to mint new energy credits
     * @param amount Number of credits to mint
     */
    function mintCredits(uint256 amount) external {
        require(registeredProducers[msg.sender], "Only registered producers can mint credits");
        require(amount > 0, "Amount must be greater than zero");
        
        creditBalances[msg.sender] += amount;
        totalCreditsIssued += amount;
        
        emit CreditsMinted(msg.sender, amount, totalCreditsIssued);
    }

    /**
     * @dev Allows users to buy credits by sending exact Ether amount
     * @param amount Number of credits to purchase
     */
    function buyCredits(address from, uint256 amount) external payable {
        require(from != address(0), "Cannot buy from zero address");
        require(from != msg.sender, "Cannot buy from yourself");
        require(amount > 0, "Amount must be greater than zero");
        require(creditBalances[from] >= amount, "Insufficient credit balance");
        
        // Calculate required Ether amount
        uint256 requiredEther = amount * creditPrice;
        require(msg.value >= requiredEther, "Insufficient ETH sent");
        
        // Update balances and track Ether
        creditBalances[msg.sender] += amount;
        creditBalances[from] -= amount;

        emit CreditsPurchased(msg.sender, amount, msg.value, creditBalances[msg.sender]);

        // Payback Extra Ether
        if (msg.value > requiredEther) {
            payable(msg.sender).transfer(msg.value - requiredEther);
        }
    }

    /**
     * @dev Lets credit holders transfer credits to another account
     * @param to Recipient address
     * @param amount Number of credits to transfer
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Cannot transfer to zero address");
        require(to != msg.sender, "Cannot transfer to yourself");
        require(amount > 0, "Amount must be greater than zero");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
        
        emit CreditsTransferred(msg.sender, to, amount);
    }

    /**
     * @dev Burns credits from caller's balance for carbon offset redemption
     * @param amount Number of credits to redeem
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than zero");
        require(creditBalances[msg.sender] >= amount, "Insufficient credit balance");
        
        creditBalances[msg.sender] -= amount;
        totalCreditsRedeemed += amount;
        
        emit CreditsRedeemed(msg.sender, amount, totalCreditsRedeemed);
    }

    /**
     * @dev Provides a summarized snapshot of market state
     * @return price Current credit price in wei
     * @return totalSupply Total credits ever issued
     * @return totalRedeemed Total credits ever redeemed
     */
    function getMarketSummary() external view returns (uint256, uint256, uint256) {
        return (creditPrice, totalCreditsIssued-totalCreditsRedeemed, totalCreditsRedeemed);
    }
    
    /**
     * @dev Get credit balance of a specific address
     * @param account Address to check balance for
     * @return Credit balance of the account
     */
    function getCreditBalance(address account) external view returns (uint256) {
        require(account != address(0), "Account address cannot be zero");
        return creditBalances[account];
    }

    /**
     * @dev Calculate cost to purchase a specific amount of credits
     * @param amount Number of credits to calculate cost for
     * @return Total cost in wei
     */
    function calculatePurchaseCost(uint256 amount) external view returns (uint256) {
        return amount * creditPrice;
    }
    
    /**
     * @dev Admin function to update credit price (Dynamic Pricing Extension)
     * @param newPrice New price per credit in wei
     */
    function updatePrice(uint256 newPrice) external {
        require(msg.sender == admin, "Only admin can update price");
        require(newPrice > 0, "Price must be greater than zero");
        
        uint256 oldPrice = creditPrice;
        creditPrice = newPrice;
        
        emit PriceUpdated(oldPrice, newPrice);
    }

    /**
     * @dev Get contract Ether balance
     * @return Current contract balance in wei
     */
    function getContractBalance() external view returns (uint256) {
        require(msg.sender == admin, "Only admin can see the contract balance");
        return address(this).balance;
    }
    
    /**
     * @dev Admin function to withdraw collected Ether from credit sales
     */
    function withdrawFunds() external {
        require(msg.sender == admin, "Only admin can withdraw funds");
        
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");
        
        emit FundsWithdrawn(admin, balance);

        // Transfer funds to admin
        payable(admin).transfer(balance);
    }

    /**
     * @dev Admin function to withdraw specific amount of Ether
     * @param amount Amount to withdraw in wei
     */
    function withdrawAmount(uint256 amount) external {
        require(msg.sender == admin, "Only admin can withdraw funds");
        require(amount > 0, "Amount must be greater than zero");
        require(amount <= address(this).balance, "Insufficient contract balance");
        
        emit FundsWithdrawn(admin, amount);

        payable(admin).transfer(amount);
    }

    /**
     * @dev Fallback function to prevent accidental Ether sends
     */
    receive() external payable {
        revert("Use buyCredits function to purchase credits");
    }

    /**
     * @dev Fallback function for any other calls
     */
    fallback() external payable {
        revert("Invalid function call");
    }
}