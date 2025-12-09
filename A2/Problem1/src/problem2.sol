// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title Decentralized Energy Credit Trading Platform
/// @notice 1 token = 1 kWh renewable energy credit
contract RenewableEnergyCredits is ERC20, ReentrancyGuard {
    // ------------------------------------------------------------------------
    // Admin & roles
    // ------------------------------------------------------------------------

    /// @notice Admin address (contract deployer)
    address public immutable admin;

    /// @notice Whitelist of approved energy producers
    mapping(address => bool) public isProducer;

    // ------------------------------------------------------------------------
    // Market state & metrics
    // ------------------------------------------------------------------------

    /// @notice Price per credit (token) in Wei
    uint256 public creditPrice;

    /// @notice Total number of credits ever issued (minted)
    uint256 public totalIssued;

    /// @notice Total number of credits sold via buyCredits()
    uint256 public totalSold;

    /// @notice Total number of credits redeemed (burned for offsets)
    uint256 public totalRedeemed;

    // ------------------------------------------------------------------------
    // Events
    // ------------------------------------------------------------------------

    /// @notice Emitted when a new producer is registered
    event ProducerRegistered(address indexed producer);

    /// @notice Emitted when a producer mints new credits
    event CreditsMinted(address indexed producer, uint256 amount);

    /// @notice Emitted when a user buys credits with Ether
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 paid);

    /// @notice Emitted when credits are redeemed (burned)
    event CreditsRedeemed(address indexed redeemer, uint256 amount);

    /// @notice Emitted when admin updates the unit price (optional extension)
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);

    // ------------------------------------------------------------------------
    // Modifiers
    // ------------------------------------------------------------------------

    /// @dev Restricts a function to admin only
    modifier onlyAdmin() {
        require(msg.sender == admin, 
        "Unauthorized: Only contract deployer(owner, admin) can perform this action");
        _;
    }

    /// @dev Restricts a function to registered producers
    modifier onlyProducer() {
        require(isProducer[msg.sender], 
        "Unauthorized: Only whitelisted producer(s) can perform this action");
        _;
    }

    // ------------------------------------------------------------------------
    // Constructor
    // ------------------------------------------------------------------------

    /**
     * @param initialPrice Price per credit in Wei
     * Sets the deployer as admin and configures the ERC20 token.
     */
    constructor(uint256 initialPrice)
        ERC20("EnergyCredit", "EC")
    {
        require(initialPrice > 0, "Price must be > 0");
        admin = msg.sender;
        creditPrice = initialPrice;
    }

    // ------------------------------------------------------------------------
    // Admin functions
    // ------------------------------------------------------------------------

    /**
     * @notice Register a new verified energy producer.
     * @dev Only admin can call this function.
     * @param producer Address to be whitelisted as producer.
     */
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Producer cannot be zero");
        require(!isProducer[producer], "Already producer");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    /**
     * @notice Update the unit price per credit (optional extension).
     * @dev Only admin can change the price.
     * @param newPrice New price in Wei per credit.
     */
    function setPerCreditPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be > 0");
        uint256 old = creditPrice;
        creditPrice = newPrice;
        emit PriceUpdated(old, newPrice);
    }

    // ------------------------------------------------------------------------
    // Core functions
    // ------------------------------------------------------------------------

    /**
     * @notice Mint new energy credits as a registered producer.
     * @dev Credits are added to the producer's ERC20 balance.
     * @param amount Number of credits to mint (1 credit = 1 token).
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than zero");

        _mint(msg.sender, amount);
        totalIssued += amount;

        emit CreditsMinted(msg.sender, amount);
    }

    /**
     * @notice Buy energy credits by paying Ether.
     * @dev New credits are minted directly to the buyer.
     * @param amount Number of credits to buy.
     */
    function buyCredits(uint256 amount) external payable nonReentrant {
    require(amount > 0, "Amount must be greater than zero");

    uint256 cost = amount * creditPrice;
    require(msg.value >= cost, "Insufficient Ether balance");

    // --------- Effects ---------
    _mint(msg.sender, amount);
    totalIssued += amount;
    totalSold += amount;

    emit CreditsPurchased(msg.sender, amount, cost);

    // --------- Interactions ---------

    // Refund any excess Ether
    uint256 refund = msg.value - cost;
    if (refund > 0) {
        (bool ok, ) = msg.sender.call{value: refund}("");
        require(ok, "Refund failed");
    }

    // Send payment to admin
    (bool ok2, ) = admin.call{value: cost}("");
    require(ok2, "Ether transfer failed");
    }


    /**
     * @notice Transfer credits to another user.
     * @dev Thin wrapper around standard ERC20 transfer.
     * @param to Recipient address.
     * @param amount Number of credits to transfer.
     */
    function transferCredits(address to, uint256 amount) external returns (bool) {
        require(amount > 0, "Amount must be greater than zero");
        return transfer(to, amount);
    }

    /**
     * @notice Redeem credits for carbon offsets (burn tokens).
     * @dev Credits are permanently removed from circulation.
     * @param amount Number of credits to redeem.
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than zero");
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");

        _burn(msg.sender, amount);
        totalRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    // ------------------------------------------------------------------------
    // View helpers
    // ------------------------------------------------------------------------

    /**
     * @notice Get a high-level summary of the market.
     * @return price Current unit price (Wei per credit).
     * @return supply Current total supply of credits in circulation.
     * @return redeemed Total number of credits redeemed (burned).
     */
    function getMarketSummary()
        external
        view
        returns (
            uint256 price,
            uint256 supply,
            uint256 redeemed
        )
    {
        price = creditPrice;
        supply = totalIssued;
        redeemed = totalRedeemed;
    }
}
