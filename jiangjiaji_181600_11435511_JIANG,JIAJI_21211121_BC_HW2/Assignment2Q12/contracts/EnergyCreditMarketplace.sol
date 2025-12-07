// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title EnergyCreditMarketplace
 * @dev Decentralized marketplace for renewable energy credits (RECs).
 *      Allows approved producers to issue energy credits, and consumers to
 *      buy, transfer, or redeem them. One credit represents 1 kWh of green energy.
 */
contract EnergyCreditMarketplace {
    address public admin;
    uint256 public price; // price per credit in wei
    uint256 public totalSupply;
    uint256 public totalRedeemed;
    mapping(address => bool) public isProducer;
    mapping(address => uint256) public balances; // credits balance

    event ProducerRegistered(address indexed producer);
    event CreditsMinted(address indexed producer, uint256 amount);
    event CreditsPurchased(address indexed buyer, uint256 amount, uint256 value);
    event CreditsTransferred(address indexed from, address indexed to, uint256 amount);
    event CreditsRedeemed(address indexed holder, uint256 amount);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);

    modifier onlyAdmin() { require(msg.sender == admin, "Not admin"); _; }
    modifier onlyProducer() { require(isProducer[msg.sender], "Not producer"); _; }

    /**
     * @dev Initializes the marketplace with an initial price per credit
     * @param initialPrice Price per credit in Wei
     */
    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Price must be greater than zero");
        admin = msg.sender;
        price = initialPrice;
    }

    /**
     * @dev Registers a new energy producer (admin only)
     * @param producer Address of the producer to register
     */
    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid producer address");
        require(!isProducer[producer], "Producer already registered");
        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    /**
     * @dev Mints new energy credits (producers only)
     * @param amount Number of credits to mint
     */
    function mintCredits(uint256 amount) external onlyProducer {
        require(amount > 0, "Amount must be greater than zero");
        balances[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsMinted(msg.sender, amount);
    }

    /**
     * @dev Allows users to buy credits by sending Ether
     * @param amount Number of credits to purchase
     * @notice Sends excess Ether back to the buyer
     */
    function buyCredits(uint256 amount) external payable {
        require(amount > 0, "Amount must be greater than zero");
        uint256 required = price * amount;
        require(msg.value >= required, "Insufficient Ether sent");
        balances[msg.sender] += amount;
        totalSupply += amount;
        emit CreditsPurchased(msg.sender, amount, msg.value);
        if (msg.value > required) {
            payable(msg.sender).transfer(msg.value - required);
        }
    }

    /**
     * @dev Transfers credits from caller to another address
     * @param to Recipient address
     * @param amount Number of credits to transfer
     */
    function transferCredits(address to, uint256 amount) external {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than zero");
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        balances[to] += amount;
        emit CreditsTransferred(msg.sender, to, amount);
    }

    /**
     * @dev Redeems (burns) credits for carbon offset
     * @param amount Number of credits to redeem
     * @notice Redeemed credits are permanently removed from circulation
     */
    function redeemCredits(uint256 amount) external {
        require(amount > 0, "Amount must be greater than zero");
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        totalRedeemed += amount;
        emit CreditsRedeemed(msg.sender, amount);
    }

    /**
     * @dev Updates the price per credit (admin only, optional extension)
     * @param newPrice New price per credit in Wei
     */
    function setPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Price must be greater than zero");
        uint256 oldPrice = price;
        price = newPrice;
        emit PriceUpdated(oldPrice, newPrice);
    }

    /**
     * @dev Returns market summary statistics
     * @return _price Current price per credit
     * @return _totalSupply Total credits issued
     * @return _totalRedeemed Total credits redeemed
     */
    function getMarketSummary() external view returns (uint256 _price, uint256 _totalSupply, uint256 _totalRedeemed) {
        return (price, totalSupply, totalRedeemed);
    }
}

