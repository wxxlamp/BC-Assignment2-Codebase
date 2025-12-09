// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract EnergyCreditTrading is ReentrancyGuard {
    /// @notice Address of the contract owner/admin
    address public immutable OWNER;

    /// @notice Price per credit in Wei (1 credit = 1 kWh of green energy)
    uint256 public immutable CREDIT_PRICE;

    /// @notice Array of addresses authorized to mint energy credits
    address[] whitelistedProducers;

    /// @notice Mapping of addresses to their credit balances
    mapping(address => uint256) public creditBalances;

    /// @notice Total number of credits currently in circulation
    uint256 public totalSupply;

    /// @notice Total number of credits that have been redeemed (burned)
    uint256 public totalRedeemed;

    /// @notice Emitted when a whitelisted producer mints credits
    event CreditsMinted(address indexed producer, uint256 amount, uint256 totalSupply, uint256 timestamp);

    /**
     * @notice Initializes the EnergyCreditTrading contract with a specified credit price
     * @param initialPrice Initial price of the energy credits in Wei
     */
    constructor(uint256 initialPrice) {
        OWNER = msg.sender;
        CREDIT_PRICE = initialPrice;
    }

    /**
     * @notice Internal function to check if the caller is the owner
     */
    function _onlyOwner() private view {
        require(msg.sender == OWNER, "Caller is not the owner");
    }

    /**
     * @notice Modifier to restrict function access to the contract owner only
     */
    modifier onlyOwner() {
        _onlyOwner();
        _;
    }

    /**
     * @notice Registers a new energy producer to the whitelist
     * @param producer Address of the energy producer to be whitelisted
     */
    function registerProducer(address producer) public onlyOwner {
        whitelistedProducers.push(producer);
    }

    /**
     * @notice Internal function to check if a producer is whitelisted
     * @param producer Address of the energy producer to check
     * @return bool True if the producer is whitelisted, false otherwise
     */
    function _isWhitelisted(address producer) private view returns (bool) {
        uint256 len = whitelistedProducers.length;
        for (uint256 i = 0; i < len; i++) {
            if (whitelistedProducers[i] == producer) {
                return true;
            }
        }
        return false;
    }

    function _onlyWhitelisted() private view {
        require(_isWhitelisted(msg.sender), "Producer is not whitelisted");
    }

    modifier onlyWhitelisted() {
        _onlyWhitelisted();
        _;
    }

    /**
     * @notice Allows whitelisted producers to mint new energy credits
     * @param amount Number of credits to mint (each credit represents 1 kWh)
     * @dev Only callable by addresses in the whitelistedProducers array
     */
    function mintCredits(uint256 amount) public onlyWhitelisted {
        creditBalances[msg.sender] += amount;
        totalSupply += amount;

        emit CreditsMinted(msg.sender, amount, totalSupply, block.timestamp);
    }

    /**
     * @notice Allows users to purchase energy credits by sending Ether
     * @param amount Number of credits to purchase
     * @dev Requires payment equal to amount × creditPrice. Refunds excess payment
     */
    function buyCredits(uint256 amount) public payable nonReentrant {
        uint256 totalCost = amount * CREDIT_PRICE;
        require(msg.value >= totalCost, "Insufficient payment");

        creditBalances[msg.sender] += amount;
        totalSupply += amount;

        // Refund excess payment
        if (msg.value > totalCost) {
            (bool success,) = payable(msg.sender).call{value: msg.value - totalCost}("");
            require(success, "Refund failed");
        }
    }

    /**
     * @notice Transfers energy credits from caller to another address
     * @param to Recipient address for the credits
     * @param amount Number of credits to transfer
     * @dev Caller must have sufficient balance and recipient cannot be zero address
     */
    function transferCredits(address to, uint256 amount) public {
        require(creditBalances[msg.sender] >= amount, "Insufficient balance");
        require(to != address(0), "Invalid recipient address");

        creditBalances[msg.sender] -= amount;
        creditBalances[to] += amount;
    }

    /**
     * @notice Burns (redeems) energy credits for carbon offset purposes
     * @param amount Number of credits to redeem/burn
     * @dev Credits are permanently removed from circulation and counted as redeemed
     */
    function redeemCredits(uint256 amount) public {
        require(creditBalances[msg.sender] >= amount, "Insufficient balance");

        creditBalances[msg.sender] -= amount;
        totalSupply -= amount;
        totalRedeemed += amount;
    }

    /**
     * @notice Returns current market statistics for dashboard queries
     * @return price Current price per credit in Wei
     * @return supply Total credits currently in circulation
     * @return redeemed Total credits that have been redeemed/burned
     */
    function getMarketSummary() public view returns (uint256 price, uint256 supply, uint256 redeemed) {
        return (CREDIT_PRICE, totalSupply, totalRedeemed);
    }
}
