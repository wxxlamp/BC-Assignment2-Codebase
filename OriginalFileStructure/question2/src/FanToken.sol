// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol" as ERC20;
import {InfluencerNFT} from "./InfluencerNFT.sol";
import {ReputationManager} from "./ReputationManager.sol";




contract FanToken is ERC20.ERC20 {
    ReputationManager private reputationManager;
    InfluencerNFT private influencerNft;
    

    event Boosted(address indexed fan, address indexed creator, uint pointsSpent);
    event AirdropClaimed(address indexed fan, uint indexed tokenId, uint tokensClaimed);
    event AirdropReleased(address indexed creator, uint indexed tokenId, uint amount);
    event AirdropApproved(address indexed creator, address indexed fan, uint amount);

    mapping(address => uint) private airdropAmounts; // tokenId => amount
    mapping(address => bool) private boostStatus; // creator address => bool

    constructor(
        address influencerNftContractAddress,
        address reputationManagerContractAddress
        )
        ERC20.ERC20("FanToken", "FAN")
    {
        reputationManager = ReputationManager(reputationManagerContractAddress);
        influencerNft = InfluencerNFT(influencerNftContractAddress);
    }

    /**
     * @notice The Administrator mints initial FanTokens to fans
     * @param to fan address
     * @param amount number of tokens to mint
     */
    function mint(address to, uint amount) external
     {
        // Only Administrator can give fans initial coins
        reputationManager.onlyAdminFunction(msg.sender);

        // Mint FanTokens to fans
        _mint(to, amount);
    }

    /**
     * @notice Fans boost creators by spending FanTokens
     * @param creator address of the creator to boost
     * @param pointsSpent number of tokens to spend for boosting
     */
    function boost(address creator, uint pointsSpent) external {
        // no zero points
        require(pointsSpent > 0, "Amount=0");
        // need to check if msg.sender has enough balance
        require(balanceOf(msg.sender) >= pointsSpent, "Insufficient balance");

        _burn(msg.sender, pointsSpent); // Burn tokens when boosting to prevent infinite loop

        boostStatus[creator] = true;

        emit Boosted(msg.sender, creator, pointsSpent);
    }

    function confirmBoost(
        address fan,
        address creator,
        uint pointsSpent
    ) external {
        // Update creator's reputation score
        reputationManager.updateScore(creator, pointsSpent);
        
        boostStatus[creator] = false;
        
        emit AirdropApproved(creator, fan, pointsSpent);
    }

    /**
     * @notice Airdrop from the NFT ownership
     * @param amount number of tokens to airdrop
     */
    function airdropFromCreator(
        uint tokenId,
        uint amount
    ) external {
        // Only NFT owner themself can airdrop
        require(influencerNft.ownerOf(tokenId) == msg.sender, "Not NFT owner");
        
        airdropAmounts[msg.sender] += amount;

        emit AirdropReleased(msg.sender, tokenId, amount);
    }

    /**
     * @notice Fans claim airdropped FanTokens based on their owned InfluencerNFTs
     * @param tokenId ID of the InfluencerNFT
     * @param tokensClaimed number of tokens to claim
     */
    function claimAirdrop(uint tokenId, uint tokensClaimed) external {
        // no zero tokens claimed
        require(tokensClaimed > 0, "Amount=0");
        // must have enough airdrop balance
        require(airdropAmounts[msg.sender] >= tokensClaimed, "Insufficient airdrop balance");

        // reduce the airdrop amount before minting to prevent re-entrancy attack
        airdropAmounts[msg.sender] -= tokensClaimed;
        // Get the address of the creator from the NFT
        address creator = influencerNft.ownerOf(tokenId);

        // Security check not 0 address
        require(creator != address(0), "Invalid creator address");
        // NFT owner mint for their fans
        _mint(msg.sender, tokensClaimed);

        emit AirdropClaimed(msg.sender, tokenId, tokensClaimed);
    }


    /**
     * @notice Get the airdrop amount available for anybody
     */
    function getAirdropAmount(address member) external view returns (uint) {
        return airdropAmounts[member];
    }
}
