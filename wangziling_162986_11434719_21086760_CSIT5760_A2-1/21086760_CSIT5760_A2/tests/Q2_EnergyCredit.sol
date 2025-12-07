// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

/// @title Decentralized Energy Credit Trading Platform (REC)
/// @notice Admin registers producers; producers can mint credits; users can buy/transfer/redeem credits; records market metrics; optional dynamic pricing.
///         Key interfaces provided as per requirements: registerProducer / mintCredits / buyCredits / transferCredits / redeemCredits / getMarketSummary
contract EnergyCreditMarket {
    // --- Roles and Core State ---
    address public immutable admin;      // Deployer is the admin
    mapping(address => bool) public isProducer;

    mapping(address => uint256) public balanceOf; // Account credit balance (1 credit = 1 kWh)
    uint256 public priceWei;                     // Unit price (Wei/credit)

    // Market Metrics
    uint256 public totalSupply;     // Total credits issued and in circulation (increases via mint + buy, decreases via redeem)
    uint256 public totalRedeemed;   // Total credits redeemed (burned)
    uint256 public totalSold;       // Accumulated sales volume via buyCredits (for statistics; not strictly required)

    // --- Events ---
    event ProducerRegistered(address indexed producer);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);
    event Minted(address indexed producer, uint256 amount);
    event Purchased(address indexed buyer, uint256 amount, uint256 paidWei);
    event Transferred(address indexed from, address indexed to, uint256 amount);
    event Redeemed(address indexed account, uint256 amount);
    event Withdrawn(address indexed to, uint256 amount);

    // --- Modifiers ---
    modifier onlyAdmin() {
        require(msg.sender == admin, "not admin");
        _;
    }
    modifier onlyProducer() {
        require(isProducer[msg.sender], "not producer");
        _;
    }

    // --- Constructor ---
    // Requirement: constructor(uint256 initialPrice) sets the unit price and deployer as admin
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "bad price");
        admin = msg.sender;
        priceWei = initialPrice;
    }

    // --- Admin Functions ---
    // Registers a new energy producer
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "zero addr");
        require(!isProducer[producer], "already");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    // Optional extension: Dynamic Price Adjustment
    function setPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "bad price");
        uint256 old = priceWei;
        priceWei = newPrice;
        emit PriceUpdated(old, newPrice);
    }

    // Withdraws accumulated Ether received from user purchases
    function withdraw(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "zero to");
        require(amount <= address(this).balance, "insufficient ether");
        to.transfer(amount);
        emit Withdrawn(to, amount);
    }

    // --- Producer: Minting ---
    // Mints new energy credits
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "bad amount");
        balanceOf[msg.sender] += amount;
        totalSupply += amount;
        emit Minted(msg.sender, amount);
    }

    // --- User: Purchasing ---
    // Requirement: user must send Ether == amount * price
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "bad amount");
        require(msg.value == amount * priceWei, "wrong payment");
        balanceOf[msg.sender] += amount;
        totalSupply += amount;
        totalSold += amount;
        emit Purchased(msg.sender, amount, msg.value);
    }

    // --- Holder: Transfer ---
    // Transfers credits between users
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "zero to");
        require(balanceOf[msg.sender] >= amount, "insufficient");
        unchecked {
            balanceOf[msg.sender] -= amount;
            balanceOf[to] += amount;
        }
        emit Transferred(msg.sender, to, amount);
    }

    // --- Redeem (Burn) ---
    // Redeems and burns credits
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "bad amount");
        require(balanceOf[msg.sender] >= amount, "insufficient");
        unchecked {
            balanceOf[msg.sender] -= amount;
            totalSupply -= amount;
        }
        totalRedeemed += amount;
        emit Redeemed(msg.sender, amount);
    }

    // --- Required Summary Interface ---
    // getMarketSummary() -> (price, totalSupply, totalRedeemed)
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 supply, uint256 redeemed)
    {
        return (priceWei, totalSupply, totalRedeemed);
    }

    // Utility: Check total credits sold (not required, but useful for a dashboard)
    function getTotalSold() external view returns (uint256) {
        return totalSold;
    }
}