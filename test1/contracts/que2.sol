// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title CreditEnergy
 * @notice A basic renewable-energy credit system with minting, transfers,
 *         purchases, redemption, and supply accounting.
 * @dev Producers mint credits, users purchase credits with ETH.
 *      Admin collects funds. Includes full revert reasons.
 */
contract CreditEnergy {
    // ---------------------------------------------------------------------
    // STORAGE
    // ---------------------------------------------------------------------

    /// @notice Price in wei per credit unit
    uint256 public pricePerCredit;

    /// @notice Administrator address
    address public admin;

    /// @notice Total outstanding credits
    uint256 public totalSupply;

    /// @notice Total credits redeemed (burned)
    uint256 public totalRedeemed;

    /// @notice Credit balances per address
    mapping(address => uint256) public balances;

    /// @notice Producers allowed to mint credits
    mapping(address => bool) public isProducer;

    // ---------------------------------------------------------------------
    // EVENTS
    // ---------------------------------------------------------------------

    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 cost);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed owner, uint256 amount);
    event AdminWithdrawal(uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);

    // ---------------------------------------------------------------------
    // CONSTRUCTOR
    // ---------------------------------------------------------------------

    /**
     * @param initialPrice Initial price per credit (in wei).
     */
    constructor(uint256 initialPrice) payable {
        require(initialPrice > 0, "Initial price must be > 0");
        admin = msg.sender;
        pricePerCredit = initialPrice;
    }

    // ---------------------------------------------------------------------
    // ADMIN FUNCTIONS
    // ---------------------------------------------------------------------

    /**
     * @notice Register a producer that can mint credits.
     * @param producer Address to register.
     */
    function registerProducer(address producer) external {
        require(msg.sender == admin, "Only admin");
        require(producer != address(0), "Zero address");
        isProducer[producer] = true;

        emit ProducerRegistered(producer);
    }

    /**
     * @notice Admin can update pricing.
     * @param newPrice New wei price per credit.
     */
    function updatePrice(uint256 newPrice) external {
        require(msg.sender == admin, "Only admin");
        require(newPrice > 0, "Price must be > 0");

        emit PriceUpdated(pricePerCredit, newPrice);
        pricePerCredit = newPrice;
    }

    /**
     * @notice Withdraw accumulated ETH from credit purchases.
     * @param amount Amount of wei to withdraw.
     */
    function withdrawETH(uint256 amount) external {
        require(msg.sender == admin, "Only admin");
        require(amount <= address(this).balance, "Insufficient balance");

        (bool ok, ) = admin.call{value: amount}("");
        require(ok, "ETH transfer failed");

        emit AdminWithdrawal(amount);
    }

    // ---------------------------------------------------------------------
    // PRODUCER FUNCTIONS
    // ---------------------------------------------------------------------

    /**
     * @notice Producer mints new energy credits.
     * @param amount Number of credits to mint.
     */
    function mintCredits(uint256 amount) external {
        require(isProducer[msg.sender], "Not a producer");
        require(amount > 0, "Amount must be > 0");

        balances[msg.sender] += amount;
        totalSupply += amount;

        emit CreditsMinted(msg.sender, amount);
    }

    // ---------------------------------------------------------------------
    // USER FUNCTIONS
    // ---------------------------------------------------------------------

    /**
     * @notice Buy credits by paying ETH.
     * @param amount Number of credits to buy.
     */
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be > 0");

        uint256 cost = amount * pricePerCredit;
        require(msg.value >= cost, "Insufficient ETH sent");

        balances[msg.sender] += amount;
        totalSupply += amount;

        emit CreditsPurchased(msg.sender, amount, cost);

        // Refund extra ETH if user overpaid
        if (msg.value > cost) {
            (bool ok, ) = msg.sender.call{value: msg.value - cost}("");
            require(ok, "Refund failed");
        }
    }

    /**
     * @notice Transfer credits to another user.
     * @param to Recipient address.
     * @param amount Amount of credits.
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Zero address");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        balances[to] += amount;

        emit CreditsTransferred(msg.sender, to, amount);
    }

    /**
     * @notice Redeem credits (burn).
     * @param amount Amount to redeem.
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be > 0");
        require(balances[msg.sender] >= amount, "Insufficient balance");

        balances[msg.sender] -= amount;
        totalSupply -= amount;
        totalRedeemed += amount;

        emit CreditsRedeemed(msg.sender, amount);
    }

    // ---------------------------------------------------------------------
    // VIEW
    // ---------------------------------------------------------------------

    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 supply, uint256 redeemed)
    {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }

    // ---------------------------------------------------------------------
    // RECEIVE/FALLBACK SAFETY
    // ---------------------------------------------------------------------
    receive() external payable {
        revert("Use buyCredits");
    }

    fallback() external payable {
        revert("Invalid call");
    }
}
