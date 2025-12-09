// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    address public immutable influencerNFT; // InfluencerNFT 合约地址
    uint256 public constant BOOST_MULTIPLIER = 2; // 1 FAN = 2 影响力分数

    // 粉丝通过消耗 FAN Token 提升创作者影响力
    event TokensBoosted(
        address indexed fan,
        address indexed creator,
        uint256 amount,
        uint256 pointsAdded
    );

    /**
     * @dev 构造函数，初始化 FAN Token 并铸造初始供应量
     * @param _influencerNFTAddress InfluencerNFT 合约地址
     */
    constructor(address _influencerNFTAddress)
        ERC20("CreatorFan", "FAN")
        Ownable(msg.sender)
    {
        influencerNFT = _influencerNFTAddress;
        _mint(msg.sender, 1000000 * 10**decimals()); // 初始供应 100 万 FAN
    }

    /**
     * @dev 粉丝消耗 FAN Token 为创作者增加影响力分数
     * @param creator 创作者地址
     * @param amount 消耗的 FAN 数量
     */
    function boostCreator(
        address creator,
        uint256 amount
    ) external {
        require(balanceOf(msg.sender) >= amount, "Insufficient FAN balance");

        // 从粉丝账户转移 FAN 到本合约（销毁或锁定）
        _transfer(msg.sender, address(this), amount);

        // 计算影响力分数并更新 InfluencerNFT
        uint256 points = amount * BOOST_MULTIPLIER;
        (bool success, ) = influencerNFT.call(
            abi.encodeWithSignature(
                "updateInfluenceScore(address,uint256)",
                creator,
                points
            )
        );
        require(success, "Failed to update influence score");

        emit TokensBoosted(msg.sender, creator, amount, points);
    }

    /**
     * @dev 管理员铸造新的 FAN Token（用于奖励或空投）
     * @param to 接收地址
     * @param amount 铸造数量
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    /**
     * @dev 管理员销毁 FAN Token（可选）
     * @param amount 销毁数量
     */
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}