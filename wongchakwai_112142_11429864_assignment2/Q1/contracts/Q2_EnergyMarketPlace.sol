// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface IEnergyMarketPlace {
    /**
     * Allows the admin to whitelist new producers eligible to mint credits.
     * @param producer The address of the producer to be registered.
     */
    function registerProducer(address producer) external;

    /**
     * Enables a registered producer to create new credits added to their balance and the overall supply.
     * @param amount new credits to be minted to the producer's balance.
     */
    function mintCredits(uint256 amount) external;

    /**
     * Allows users to buy credits by sending Ether (must cover amount × price); purchased credits are added to the buyer’s balance.
     * @param amount new credits to be purchased.
     */
    function buyCredits(uint256 amount) external payable;

    /**
     * Lets holders transfer credits to another account if they have enough balance.
     * @param to The address of the recipient.
     * @param amount The amount of credits to be transferred.
     */
    function transferCredits(address to, uint256 amount) external;

    /**
     * Burns credits from the caller’s balance and increases the total redeemed counter.
     * @param amount The amount of credits to be burned for redemption.
     */
    function redeemCredits(uint256 amount) external;

    /**
     * Provides a summarized snapshot of the market’s state for dashboard queries.
     * @return price current price per credit in wei
     * @return totalSupply total supply of credits
     * @return totalRedeemed total redeemed credits
     */
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 totalSupply, uint256 totalRedeemed);
}

contract EnergyMarketPlace is IEnergyMarketPlace {
    /// @notice The administrator address that can manage producers and price
    address private immutable admin;

    /// @notice Price per credit in wei
    uint256 public creditPrice;

    /// @notice Mapping of registered producer addresses
    mapping(address => bool) private producers;

    /// @notice Mapping of user credit balances
    mapping(address => uint256) private balances;

    // market metrics
    /// @notice Total credits in circulation
    uint256 private totalSupply;

    /// @notice Total credits sold via buyCredits
    uint256 private totalSold;

    /// @notice Total credits redeemed (burned)
    uint256 private totalRedeemed;

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }

    modifier onlyProducer() {
        require(
            producers[msg.sender],
            "Only registered producers can perform this action"
        );
        _;
    }

    // check if sender has sufficient balance
    modifier hasSufficientBalance(uint256 amount) {
        require(balances[msg.sender] >= amount, "Insufficient balance");
        _;
    }

    /// @notice Emitted when the credit price is updated
    event CreditPriceUpdated(
        uint256 indexed oldPrice,
        uint256 indexed newPrice
    );

    // per-credit price in wei
    constructor(uint256 initialPrice) {
        admin = msg.sender;
        creditPrice = initialPrice;
    }

    /**
     * @notice Registers a new producer address that is allowed to mint credits
     * @dev Callable only by the contract admin
     * @param producer The address to register as a producer
     */
    function registerProducer(address producer) external onlyAdmin {
        producers[producer] = true;
    }

    /**
     * @notice Mint new credits to the caller (a registered producer)
     * @dev Increases the producer's balance and the overall total supply
     * @param amount Number of credits to mint
     */
    function mintCredits(uint256 amount) external onlyProducer {
        balances[msg.sender] += amount;
        totalSupply += amount;
    }

    /**
     * @notice Purchase credits by sending Ether; credits are added to buyer's balance
     * @param amount Number of credits to buy
     * @dev The caller must send at least amount * creditPrice wei. Any excess is refunded.
     */
    function buyCredits(uint256 amount) external payable {
        // check sufficient Ether sent
        uint256 cost = amount * creditPrice;
        require(msg.value >= cost, "Insufficient Ether sent");

        balances[msg.sender] += amount;
        totalSold += amount;
        totalSupply += amount;

        // refund excess Ether
        if (msg.value > cost) {
            payable(msg.sender).transfer(msg.value - cost);
        }
    }

    /**
     * @notice Transfer credits from caller to another address
     * @param to Recipient address
     * @param amount Number of credits to transfer
     * @dev Reverts if caller has insufficient balance
     */
    function transferCredits(
        address to,
        uint256 amount
    ) external hasSufficientBalance(amount) {
        balances[msg.sender] -= amount;
        balances[to] += amount;
    }

    /**
     * @notice Redeem (burn) credits from caller's balance
     * @param amount Number of credits to redeem
     * @dev Decreases total supply and increases total redeemed counter
     */
    function redeemCredits(
        uint256 amount
    ) external hasSufficientBalance(amount) {
        balances[msg.sender] -= amount;
        totalRedeemed += amount;
        totalSupply -= amount;
    }

    // get market summary
    function getMarketSummary()
        external
        view
        returns (uint256 price, uint256 supply, uint256 redeemed)
    {
        return (creditPrice, totalSupply, totalRedeemed);
    }

    /**
     * @notice Update the per-credit price (wei)
     * @dev Callable only by admin
     * @param newPrice New price per credit in wei
     */
    function updateCreditPrice(uint256 newPrice) external onlyAdmin {
        uint256 old = creditPrice;
        creditPrice = newPrice;
        emit CreditPriceUpdated(old, newPrice);
    }
}
