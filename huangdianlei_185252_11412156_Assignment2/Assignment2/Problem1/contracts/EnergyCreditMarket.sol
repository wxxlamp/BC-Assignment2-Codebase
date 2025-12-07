// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * Simple marketplace for renewable-energy credits (RECs).
 *
 * Features:
 *  - Admin-controlled producer registration.
 *  - Registered producers can mint (issue) credits.
 *  - Any user can buy credits with Ether at a per-credit price.
 *  - Holders can transfer or redeem (burn) credits.
 *  - Market metrics: total issued, sold, redeemed.
 *  - Optional: admin can update dynamic price.
 */
contract EnergyCreditMarket {
    // Roles & basic data
    address public admin;                 // contract owner / admin
    mapping(address => bool) public isProducer; // whitelisted energy producers

    mapping(address => uint256) private balances; // credit balances

    uint256 public pricePerCredit;        // price per credit in wei

    // Market metrics
    uint256 public totalSupply;           // currently circulating credits
    uint256 public totalIssued;           // total credits ever created
    uint256 public totalSold;             // total credits bought via buyCredits
    uint256 public totalRedeemed;         // total credits redeemed (burned)

    // Events
    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(
        address indexed buyer,
        uint256 amount,
        uint256 paidWei
    );
    event CreditsTransferred(
        address indexed from,
        address indexed to,
        uint256 amount
    );
    event CreditsRedeemed(address indexed holder, uint256 amount);
    event PriceUpdated(uint256 newPrice);
    event FundsWithdrawn(address indexed to, uint256 amount);

    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Not registered producer");
        _;
    }

    // Constructor

    /**
     * @param initialPrice Initial per-credit price in wei.
     * The deployer becomes admin.
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be > 0");
        admin = msg.sender;
        pricePerCredit = initialPrice;
    }

    // Admin & producer functions

    /// Admin registers a verified producer.
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Zero address");
        require(!isProducer[producer], "Already producer");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    /**
     * Registered producer mints new credits to their own balance.
     * @param amount Number of credits to mint.
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be > 0");
        balances[msg.sender] += amount;
        totalSupply += amount;
        totalIssued += amount;

        emit CreditsMinted(msg.sender, amount);
    }

    // Optional extension: dynamic pricing
    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be > 0");
        pricePerCredit = newPrice;
        emit PriceUpdated(newPrice);
    }

    // Purchasing, transfer, redemption


    /**
     * Users buy credits by sending Ether equal to amount * price.
     * @param amount Number of credits to buy.
     */
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be > 0");

        uint256 cost = amount * pricePerCredit;
        require(msg.value == cost, "Incorrect ETH sent");

        balances[msg.sender] += amount;
        totalSupply += amount;
        totalIssued += amount; // these credits are newly issued by the market
        totalSold += amount;

        emit CreditsPurchased(msg.sender, amount, cost);
    }

    /**
     * Transfer credits to another address.
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Zero address");
        require(amount > 0, "Amount must be > 0");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        balances[to] += amount;

        emit CreditsTransferred(msg.sender, to, amount);
    }

    /**
     * Redeem credits for carbon offsetting.
     * @param amount Number of credits to redeem.
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        totalSupply -= amount;
        totalRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    // View helpers

    ///Balance of a given account.
    function balanceOf(address account) external view returns (uint256) {
        return balances[account];
    }

    /**
     * Summary for dashboards.
     * @return price  Current unit price (wei per credit).
     * @return supply Current circulating supply.
     * @return redeemed Total credits redeemed so far.
     */
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 supply, uint256 redeemed)
    {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    
}
