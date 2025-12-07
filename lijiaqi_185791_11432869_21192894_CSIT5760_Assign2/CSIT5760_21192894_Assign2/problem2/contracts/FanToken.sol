// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

// This token allows fans to support creators and claim NFT airdrops
contract FanToken is ERC20, AccessControl {
    
    // User token application records
    mapping(address => bool) public claimedAirdrop;

    // Airdrop amount per user
    uint256 public constant AIRDROP_AMOUNT = 10 * 10**18;
    
    uint256 public constant MAX_SUPPLY = 10000000 * 10**18;
    
    event AirdropClaimed(address user, uint256 amount, uint256 timestamp);
    
    constructor() ERC20("FanToken", "FAN") {
        _mint(msg.sender, 100 * 10**18);
    }
    

    // Each user can apply for a token once to support the creator
    function claimAirdrop() external {
        require(!claimedAirdrop[msg.sender], "Airdrop already claimed");
        require(totalSupply() + AIRDROP_AMOUNT <= MAX_SUPPLY, "Max supply exceeded");
        
        claimedAirdrop[msg.sender] = true;
        _mint(msg.sender, AIRDROP_AMOUNT);
        
        emit AirdropClaimed(msg.sender, AIRDROP_AMOUNT, block.timestamp);
    }
    
}