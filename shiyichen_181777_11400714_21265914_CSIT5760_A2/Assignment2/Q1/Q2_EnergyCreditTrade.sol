// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
// FIX (Slither): Avoid ^0.8.20 due to known severe compiler issues.

contract EnergyCreditTrade {
    // FIX (Slither): admin is set only once in the constructor → mark as immutable.
    address public immutable admin;
    uint256 public priceWei; // price per credit in wei

    mapping(address => bool) public isProducer;
    mapping(address => uint256) private balanceOf;

    uint256 public totalSupply;    // total credits issued (minted or purchased)
    uint256 public totalRedeemed;  // total credits redeemed

    event ProducerRegistered(address indexed producer);
    event PriceUpdated(uint256 oldPrice, uint256 newPrice);
    event Mint(address indexed producer, uint256 amount);
    event Purchase(address indexed buyer, uint256 amount, uint256 paidWei);
    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Redeem(address indexed owner, uint256 amount);

    // Simple reentrancy guard, since Slither reported reentrancy in buyCredits.
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "ReentrancyGuard: reentrant call");
        locked = true;
        _;
        locked = false;
    }

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    modifier onlyProducer() {
        require(isProducer[msg.sender], "Only producer");
        _;
    }

    constructor(uint256 initialPrice) {
        require(initialPrice > 0, "Invalid price");
        admin = msg.sender;           // now immutable
        priceWei = initialPrice;
    }

    // ============ Admin & Producer Management ============

    function registerProducer(address producer) external onlyAdmin {
        require(producer != address(0), "Invalid address");
        require(!isProducer[producer], "Already producer");

        isProducer[producer] = true;
        emit ProducerRegistered(producer);
    }

    function setPrice(uint256 newPrice) external onlyAdmin {
        require(newPrice > 0, "Invalid price");
        uint256 old = priceWei;
        priceWei = newPrice;
        emit PriceUpdated(old, newPrice);
    }

    // ============ Token Logic ============

    function mint(address to, uint256 amount) external onlyProducer {
        require(to != address(0), "Invalid address");
        require(amount > 0, "Invalid amount");

        balanceOf[to] += amount;
        totalSupply += amount;

        emit Mint(to, amount);
    }

    function buyCredits(uint256 amount) external payable nonReentrant {
        require(amount > 0, "Invalid amount");

        uint256 cost = amount * priceWei;
        require(msg.value >= cost, "Insufficient ETH sent");

        uint256 refund = msg.value - cost;

        // FIX (Slither: reentrancy) – use Checks-Effects-Interactions:
        // update internal state before transferring ETH back.
        balanceOf[msg.sender] += amount;
        totalSupply += amount;

        // FIX (Slither: low-level call) – use transfer instead of call.
        if (refund > 0) {
            payable(msg.sender).transfer(refund);
        }

        emit Purchase(msg.sender, amount, msg.value);
    }

    function transfer(address to, uint256 amount) external {
        require(to != address(0), "Invalid address");
        require(amount > 0, "Invalid amount");
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");

        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;

        emit Transfer(msg.sender, to, amount);
    }

    function redeem(uint256 amount) external nonReentrant {
        require(amount > 0, "Invalid amount");
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");

        balanceOf[msg.sender] -= amount;
        totalSupply -= amount;
        totalRedeemed += amount;

        emit Redeem(msg.sender, amount);
    }

    // ============ ETH Withdrawal ============

    function withdraw(address to, uint256 amountWei)
        external
        onlyAdmin
        nonReentrant
    {
        require(to != address(0), "Invalid recipient");
        require(amountWei > 0, "Invalid amount");
        require(address(this).balance >= amountWei, "Insufficient contract balance");

        // FIX (Slither: low-level call) – use transfer instead of call.
        payable(to).transfer(amountWei);
    }

    // ============ View Helpers ============

    function getBalance(address account) external view returns (uint256) {
        return balanceOf[account];
    }

    function getMarketSummary()
        external
        view
        returns (
            uint256 _priceWei,
            uint256 _totalSupply,
            uint256 _totalRedeemed,
            uint256 contractEthBalance
        )
    {
        _priceWei = priceWei;
        _totalSupply = totalSupply;
        _totalRedeemed = totalRedeemed;
        contractEthBalance = address(this).balance;
    }
}
