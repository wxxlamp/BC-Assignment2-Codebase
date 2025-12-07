// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title EnergyCreditTrading
 * @notice A minimal decentralized marketplace for Renewable Energy Credits (RECs)
 *         with producer minting, ETH purchases, peer transfers, redemptions,
 *         admin price control, and withdrawals.
 *
 * Design notes:
 * - Credits are tracked in an internal ledger (not ERC20 for simplicity).
 * - Purchases allow overpayment and refund the difference.
 * - Market stats are kept consistent: totalSupply reflects circulating credits.
 * - Uses Checks-Effects-Interactions and a simple nonReentrant guard
 *   for refund/withdraw paths.
 */
contract EnergyCreditTrading {
    // -----------------------
    // Roles & Pricing
    // -----------------------
    address public immutable admin;         // Deployer/admin
    uint256 public creditPrice;             // Price per credit (wei)

    // Producer whitelist
    mapping(address => bool) public registeredProducers;

    // -----------------------
    // Balances & Statistics
    // -----------------------
    mapping(address => uint256) private creditBalances;

    // Circulating supply (credits currently held by users)
    uint256 public totalSupply;

    // Cumulative stats
    uint256 public totalCreditsIssued;      // Total minted (incl. issuance via purchase)
    uint256 public totalCreditsSold;        // Total purchased via buyCredits
    uint256 public totalCreditsRedeemed;    // Total redeemed (burned)
    uint256 public totalRevenue;            // Total revenue counted from purchases (wei)

    // -----------------------
    // Reentrancy Guard
    // -----------------------
    bool private _entered;
    modifier nonReentrant() {
        require(!_entered, "reentrancy");
        _entered = true;
        _;
        _entered = false;
    }

    // -----------------------
    // Events
    // -----------------------
    event ProducerRegistered(address indexed producer);

    event CreditsMinted(address indexed producer, uint256 amount);

    // For transparency, record both the amount the user paid (msg.value)
    // and any refund that was returned.
    event CreditsPurchased(
        address indexed buyer,
        uint256 amount,
        uint256 paidWei,
        uint256 refundWei
    );

    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);

    event CreditsRedeemed(address indexed redeemer, uint256 amount);

    event PriceChanged(uint256 oldPrice, uint256 newPrice);

    event Withdrawn(address indexed to, uint256 amount);

    // -----------------------
    // Modifiers
    // -----------------------
    modifier onlyAdmin() {
        require(msg.sender == admin, "only admin");
        _;
    }

    modifier onlyProducer() {
        require(registeredProducers[msg.sender], "only producer");
        _;
    }

    // -----------------------
    // Constructor
    // -----------------------
    /**
     * @param initialPrice Initial credit price in wei (must be > 0).
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "price=0");
        admin = msg.sender;
        creditPrice = initialPrice;

        // Make deployer the first producer for convenience.
        registeredProducers[msg.sender] = true;
        emit ProducerRegistered(msg.sender);
    }

    // -----------------------
    // Admin Functions
    // -----------------------

    /**
     * @notice Register a new producer address.
     */
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "zero address");
        require(!registeredProducers[producer], "already producer");
        registeredProducers[producer] = true;
        emit ProducerRegistered(producer);
    }

    /**
     * @notice Update the price per credit (in wei).
     */
    function setPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "price=0");
        uint256 old = creditPrice;
        creditPrice = newPrice;
        emit PriceChanged(old, newPrice);
    }

    /**
     * @notice Withdraw ETH earned by the marketplace to a target address.
     * @dev Uses call and checks the return value.
     */
    function withdraw(address payable to, uint256 amount) external onlyAdmin nonReentrant {
        require(to != address(0), "zero address");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "withdraw failed");
        emit Withdrawn(to, amount);
    }

    // -----------------------
    // Producer Functions
    // -----------------------

    /**
     * @notice Mint credits to the calling producer.
     * @dev Increases both totalSupply and totalCreditsIssued.
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "amount=0");
        creditBalances[msg.sender] += amount;
        totalSupply += amount;
        totalCreditsIssued += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    // -----------------------
    // User Functions
    // -----------------------

    /**
     * @notice Buy credits with ETH at the current price.
     * @dev Allows overpayment and refunds the difference.
     *      Records revenue as the exact cost (not the overpayment).
     */
    function buyCredits(uint256 amount) external payable nonReentrant {
        require(amount > 0, "amount=0");
        uint256 cost = amount * creditPrice;
        require(msg.value >= cost, "insufficient ETH");

        // Effects
        creditBalances[msg.sender] += amount;
        totalSupply += amount;
        totalCreditsSold += amount;
        totalCreditsIssued += amount; // treat purchase as issuance for consistent accounting
        totalRevenue += cost;

        // Interactions (refund if overpaid)
        uint256 refund = msg.value - cost;
        if (refund > 0) {
            (bool ok, ) = payable(msg.sender).call{value: refund}("");
            require(ok, "refund failed");
        }

        emit CreditsPurchased(msg.sender, amount, msg.value, refund);
    }

    /**
     * @notice Transfer credits to another user.
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "zero address");
        require(amount > 0, "amount=0");
        uint256 bal = creditBalances[msg.sender];
        require(bal >= amount, "insufficient balance");

        unchecked {
            creditBalances[msg.sender] = bal - amount;
        }
        creditBalances[to] += amount;

        emit CreditsTransferred(msg.sender, to, amount);
    }

    /**
     * @notice Redeem (burn) credits from the caller.
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "amount=0");
        uint256 bal = creditBalances[msg.sender];
        require(bal >= amount, "insufficient balance");

        unchecked {
            creditBalances[msg.sender] = bal - amount;
            totalSupply -= amount;
        }
        totalCreditsRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    // -----------------------
    // Views
    // -----------------------

    /**
     * @notice Balance of credits for a user.
     */
    function getCreditBalance(address user) external view returns (uint256) {
        return creditBalances[user];
    }

    /**
     * @notice Market summary for dashboards or grading scripts.
     * @return priceWei            Current price per credit (wei)
     * @return _totalSupply        Circulating supply
     * @return _totalCreditsIssued Cumulative issued (mint + purchases)
     * @return _totalCreditsSold   Cumulative sold via buyCredits
     * @return _totalCreditsRedeemed Cumulative redeemed
     * @return _totalRevenue       Cumulative revenue (wei)
     */
    function getMarketSummary()
        external
        view
        returns (
            uint256 priceWei,
            uint256 _totalSupply,
            uint256 _totalCreditsIssued,
            uint256 _totalCreditsSold,
            uint256 _totalCreditsRedeemed,
            uint256 _totalRevenue
        )
    {
        return (
            creditPrice,
            totalSupply,
            totalCreditsIssued,
            totalCreditsSold,
            totalCreditsRedeemed,
            totalRevenue
        );
    }

    // Accept ETH (e.g., direct sends)
    receive() external payable {}
}
