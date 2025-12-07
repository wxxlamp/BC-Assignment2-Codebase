// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

contract FanToken {
    uint256 public constant TOKENS_PER_ETH = 1000 * 1e18;
    mapping(address => uint256) public balanceOf;
    mapping(address => bool) private _isAdmin;

    event TopUp(address indexed user, uint256 amount);
    event Deducted(address indexed user, uint256 amount);

    modifier onlyAdmin() {
        require(_isAdmin[msg.sender], "FanToken: admin only");
        _;
    }

    /**
     * @dev Deployer is set as the initial admin.
     */
    constructor() {
        _isAdmin[msg.sender] = true;
    }

    /**
     * @dev Add a new admin (callable only by existing admin).
     */
    function addAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "FanToken: zero address");
        _isAdmin[newAdmin] = true;
    }

    /**
     * @dev Admin can deduct balance from any user (e.g., to spend on their behalf).
     */
    function deduct(address user, uint256 amount) external onlyAdmin {
        require(user != address(0), "FanToken: invalid user");
        require(amount > 0, "FanToken: zero amount");
        require(balanceOf[user] >= amount, "FanToken: insufficient balance");

        balanceOf[user] -= amount;
        emit Deducted(user, amount);
    }

    /**
     * @dev Fallback to allow direct ETH transfer with top-up.
     */
    receive() external payable {
        require(msg.value > 0, "FanToken: zero amount");
        balanceOf[msg.sender] += msg.value * 1000;
        emit TopUp(msg.sender, msg.value);
    }

    fallback() external payable {
        require(msg.value > 0, "FanToken: zero amount");
        balanceOf[msg.sender] += (msg.value * TOKENS_PER_ETH) / 1 ether;
        emit TopUp(msg.sender, msg.value);
    }
}