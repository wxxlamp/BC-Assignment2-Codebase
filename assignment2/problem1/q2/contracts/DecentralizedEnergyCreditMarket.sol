// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title DecentralizedEnergyCreditMarket
 * @dev A marketplace for Renewable Energy Credits (RECs).
 *      - Admin registers verified producers.
 *      - Producers mint credits (1 credit = 1 kWh green energy).
 *      - Users buy credits with Ether at a fixed price per credit.
 *      - Credits can be transferred or redeemed (burned) for carbon offset.
 *      - Market metrics (supply, redeemed, price) are publicly trackable.
 */
contract DecentralizedEnergyCreditMarket {
    // ==================
    // Events
    // ==================

    event ProducerRegistered(address indexed producer, address indexed admin);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 ethPaid);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed redeemer, uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice, address updater);

    // ==================
    // State Variables
    // ==================

    address public immutable admin;                // Contract deployer/admin
    uint256 public pricePerCredit;                 // Price in Wei per credit

    mapping(address => bool) public isProducer;    // Whitelisted producers
    mapping(address => uint256) public balances;   // Credit balances per address

    uint256 public totalSupply;                    // Total credits ever minted
    uint256 public totalRedeemed;                  // Total credits burned via redemption

    // ==================
    // Modifiers
    // ==================

    modifier onlyAdmin() {
        require(msg.sender == admin, "DecentralizedEnergyCreditMarket: Only admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "DecentralizedEnergyCreditMarket: Not a registered producer");
        _;
    }

    // ==================
    // Constructor
    // ==================

    /**
     * @dev Initializes the contract with an initial price and sets the deployer as admin.
     * @param initialPrice Price per credit in Wei.
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be greater than zero");
        admin = msg.sender;
        pricePerCredit = initialPrice;
    }

    // ==================
    // Admin Functions
    // ==================

    /**
     * @dev Registers a new verified energy producer.
     * @param producer Address of the producer to whitelist.
     */
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer address");
        require(!isProducer[producer], "Producer already registered");

        isProducer[producer] = true;
        emit ProducerRegistered(producer, msg.sender);
    }

    // Optional: Dynamic pricing (bonus feature)
    /**
     * @dev Updates the per-credit price (optional extension).
     * @param newPrice New price in Wei.
     */
    function updatePrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be greater than zero");
        uint256 oldPrice = pricePerCredit;
        pricePerCredit = newPrice;
        emit PriceUpdated(oldPrice, newPrice, msg.sender);
    }

    // ==================
    // Producer Functions
    // ==================

    /**
     * @dev Allows a registered producer to mint new energy credits.
     * @param amount Number of credits to mint (1 credit = 1 kWh).
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than zero");

        balances[msg.sender] += amount;
        totalSupply += amount;

        emit CreditsMinted(msg.sender, amount);
    }

    // ==================
    // Consumer/Public Functions
    // ==================

    /**
     * @dev Buys energy credits by sending Ether.
     *      Must send exactly `amount * pricePerCredit` Wei.
     * @param amount Number of credits to purchase.
     */
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be greater than zero");

        uint256 cost = amount * pricePerCredit;
        require(msg.value == cost, "Sent Ether does not match credit cost");

        balances[msg.sender] += amount;

        emit CreditsPurchased(msg.sender, amount, msg.value);
    }

    /**
     * @dev Transfers credits to another address.
     * @param to Recipient address.
     * @param amount Number of credits to transfer.
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Cannot transfer to zero address");
        require(amount > 0, "Amount must be greater than zero");
        require(balances[msg.sender] >= amount, "Insufficient credit balance");

        balances[msg.sender] -= amount;
        balances[to] += amount;

        emit CreditsTransferred(msg.sender, to, amount);
    }

    /**
     * @dev Redeems (burns) credits to offset carbon impact.
     * @param amount Number of credits to redeem.
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than zero");
        require(balances[msg.sender] >= amount, "Insufficient credit balance");

        balances[msg.sender] -= amount;
        totalRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    // ==================
    // View Functions
    // ==================

    /**
     * @dev Returns a summary of the market state.
     * @return price Current price per credit (Wei)
     * @return totalSupply Total credits ever issued
     * @return totalRedeemed Total credits redeemed (burned)
     */
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 totalSupply, uint256 totalRedeemed)
    {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    /**
     * @dev Returns the credit balance of an address.
     * @param account Address to query.
     * @return Credit balance.
     */
    function getBalance(address account) external view returns (uint256) {
        return balances[account];
    }

    // ==================
    // Fallback / Receive
    // ==================

    /**
     * @dev Prevent accidental Ether transfers without buying credits.
     */
    receive() external payable {
        revert("DecentralizedEnergyCreditMarket: Use buyCredits() to purchase credits");
    }
        /**
     * @dev Allows admin to withdraw ETH collected from sales.
     */
    function withdraw() external onlyAdmin {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");
        payable(admin).transfer(balance);
    }

}