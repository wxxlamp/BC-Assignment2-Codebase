// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {InfluencerNFT} from "../src/InfluencerNFT.sol";
import {ReputationManager} from "../src/ReputationManager.sol";
import {FanToken} from "../src/FanToken.sol";

contract ReputationManagerTest is Test {
    InfluencerNFT public nft;
    ReputationManager public reputationManager;
    FanToken public fanToken;

    address public owner = address(0xA);
    address public alice = address(0x1);
    address public bob = address(0x2);
    address public fan = address(0x3);

    function setUp() public {
        vm.startPrank(owner);

        // Deploy FanToken with initial supply
        fanToken = new FanToken(1000000 * 10 ** 18);

        // Deploy NFT and ReputationManager
        nft = new InfluencerNFT();
        reputationManager = new ReputationManager(address(nft), address(fanToken));

        // Grant ReputationManager minter role for NFT
        nft.grantRole(nft.MINTER_ROLE(), address(reputationManager));

        // Grant ReputationManager burner role for FanToken
        fanToken.grantRole(fanToken.BURNER_ROLE(), address(reputationManager));

        // Transfer some FanTokens to the fan for testing
        fanToken.transfer(fan, 10000 * 10 ** 18);

        vm.stopPrank();
    }

    function test_autoTrackCreator_success() public {
        // Alice registers through ReputationManager - should automatically mint NFT
        vm.prank(alice);
        reputationManager.registerCreator(alice, "Alice", "Beauty", "ipfs://alice");

        uint256 tokenId = nft.addressToTokenId(alice);
        assertEq(reputationManager.tokenIdToCreator(tokenId), alice);

        // Verify creator is automatically tracked
        (uint256 totalScore,,,,) = reputationManager.getCreatorReputation(alice);
        assertEq(totalScore, 0); // Start with 0 score
    }

    function test_autoTrackCreator_reverts_if_already_tracked() public {
        // Alice registers first time - should auto-track
        vm.prank(alice);
        reputationManager.registerCreator(alice, "Alice", "Beauty", "ipfs://alice");

        uint256 tokenId = nft.addressToTokenId(alice);
        assertEq(reputationManager.tokenIdToCreator(tokenId), alice);

        // Try to register again (should revert in ReputationManager)
        vm.prank(alice);
        vm.expectRevert(bytes("Creator already registered"));
        reputationManager.registerCreator(alice, "Alice2", "Beauty", "ipfs://alice2");
    }

    function test_updateInfluenceFromDonation() public {
        setupAlice();

        (uint256 oldScore,,,,) = reputationManager.getCreatorReputation(alice);

        vm.prank(fan);
        reputationManager.updateInfluenceFromDonation(alice, 100); // 100 tokens

        (uint256 newScore, uint256 donationScore,,,) = reputationManager.getCreatorReputation(alice);
        uint256 expectedIncrease = 100 * reputationManager.donationWeight();

        assertEq(newScore, oldScore + expectedIncrease);
        assertEq(donationScore, expectedIncrease);
    }

    function test_updateInfluenceFromEngagement_share() public {
        setupAlice();

        (uint256 oldScore,, uint256 engagementScore,,) = reputationManager.getCreatorReputation(alice);

        vm.prank(fan);
        reputationManager.updateInfluenceFromEngagement(alice, "share", 10);

        (uint256 newScore,, uint256 newEngagementScore,,) = reputationManager.getCreatorReputation(alice);
        uint256 expectedIncrease = 10 * reputationManager.shareWeight();

        assertEq(newScore, oldScore + expectedIncrease);
        assertEq(newEngagementScore, engagementScore + expectedIncrease);
    }

    function test_updateInfluenceFromEngagement_like() public {
        setupAlice();

        (uint256 oldScore,,,,) = reputationManager.getCreatorReputation(alice);

        vm.prank(fan);
        reputationManager.updateInfluenceFromEngagement(alice, "like", 50);

        (uint256 newScore,,,,) = reputationManager.getCreatorReputation(alice);
        uint256 expectedIncrease = 50 * reputationManager.likeWeight();

        assertEq(newScore, oldScore + expectedIncrease);
    }

    function test_updateInfluenceFromEngagement_comment() public {
        setupAlice();

        (uint256 oldScore,,,,) = reputationManager.getCreatorReputation(alice);

        vm.prank(fan);
        reputationManager.updateInfluenceFromEngagement(alice, "comment", 5);

        (uint256 newScore,,,,) = reputationManager.getCreatorReputation(alice);
        uint256 expectedIncrease = 5 * reputationManager.commentWeight();

        assertEq(newScore, oldScore + expectedIncrease);
    }

    function test_tier_progression() public {
        setupAlice();

        // Start with no tier
        assertEq(uint256(reputationManager.getCreatorTier(alice)), 0); // NONE

        // Donate enough for bronze
        vm.prank(fan);
        reputationManager.updateInfluenceFromDonation(alice, 10); // 10 * 10 = 100 = reputationManager.bronzeThreshold()
        assertEq(uint256(reputationManager.getCreatorTier(alice)), 1); // BRONZE

        // More donations for silver
        vm.prank(fan);
        reputationManager.updateInfluenceFromDonation(alice, 40); // Additional 400 points = 500 total = reputationManager.silverThreshold()
        assertEq(uint256(reputationManager.getCreatorTier(alice)), 2); // SILVER

        // More for gold
        vm.prank(fan);
        reputationManager.updateInfluenceFromDonation(alice, 50); // Additional 500 points = 1000 total = reputationManager.goldThreshold()
        assertEq(uint256(reputationManager.getCreatorTier(alice)), 3); // GOLD
    }

    function test_getCreatorReputation() public {
        setupAlice();

        vm.prank(fan);
        reputationManager.updateInfluenceFromDonation(alice, 10);
        vm.prank(fan);
        reputationManager.updateInfluenceFromEngagement(alice, "like", 25);

        (
            uint256 totalScore,
            uint256 donationScore,
            uint256 engagementScore,
            uint256 lastUpdated,
            ReputationManager.Tier currentTier
        ) = reputationManager.getCreatorReputation(alice);

        assertEq(totalScore, 125); // 100 (donation) + 25 (likes)
        assertEq(donationScore, 100);
        assertEq(engagementScore, 25);
        assertEq(lastUpdated, block.timestamp);
        assertEq(uint256(currentTier), 1); // BRONZE
    }

    function test_ownerCanUpdateWeights() public {
        uint256 newDonationWeight = 20;
        uint256 newShareWeight = 10;
        uint256 newLikeWeight = 2;
        uint256 newCommentWeight = 6;

        vm.prank(owner);
        reputationManager.updateWeights(newDonationWeight, newShareWeight, newLikeWeight, newCommentWeight);

        assertEq(reputationManager.donationWeight(), newDonationWeight);
        assertEq(reputationManager.shareWeight(), newShareWeight);
        assertEq(reputationManager.likeWeight(), newLikeWeight);
        assertEq(reputationManager.commentWeight(), newCommentWeight);
    }

    function test_ownerCanUpdateThresholds() public {
        uint256 newBronze = 200;
        uint256 newSilver = 1000;
        uint256 newGold = 2000;

        vm.prank(owner);
        reputationManager.updateThresholds(newBronze, newSilver, newGold);

        assertEq(reputationManager.bronzeThreshold(), newBronze);
        assertEq(reputationManager.silverThreshold(), newSilver);
        assertEq(reputationManager.goldThreshold(), newGold);
    }

    function test_reverts_for_invalid_creator() public {
        vm.prank(fan);
        vm.expectRevert(bytes("Invalid creator address"));
        reputationManager.updateInfluenceFromDonation(address(0), 100);
    }

    function test_reverts_for_untracked_creator() public {
        // Alice is not registered in NFT and not tracked in ReputationManager
        // Trying to update influence should revert

        vm.prank(fan);
        vm.expectRevert(bytes("Creator not tracked"));
        reputationManager.updateInfluenceFromDonation(alice, 100);
    }

    function test_reverts_for_invalid_donation_amount() public {
        setupAlice();

        vm.prank(fan);
        vm.expectRevert(bytes("Donation amount must be positive"));
        reputationManager.updateInfluenceFromDonation(alice, 0);
    }

    function test_reverts_for_invalid_engagement_action() public {
        setupAlice();

        vm.prank(fan);
        vm.expectRevert(bytes("Invalid action type"));
        reputationManager.updateInfluenceFromEngagement(alice, "invalid", 10);
    }

    // Helper function to set up alice as a tracked creator
    function setupAlice() internal {
        vm.prank(alice);
        reputationManager.registerCreator(alice, "Alice", "Beauty", "ipfs://alice");
    }
}

contract FanTokenIntegrationTest is Test {
    InfluencerNFT public nft;
    ReputationManager public reputationManager;
    FanToken public fanToken;

    address public owner = address(0xA);
    address public creator = address(0x1);
    address public fan = address(0x2);

    uint256 public constant INITIAL_SUPPLY = 1000000 * 10 ** 18;
    uint256 public constant FAN_TOKEN_AMOUNT = 1000 * 10 ** 18;
    uint256 public constant TOKEN_WEIGHT = 5; // Default token weight

    function setUp() public {
        vm.startPrank(owner);

        // Deploy FanToken with initial supply
        fanToken = new FanToken(INITIAL_SUPPLY);

        // Deploy NFT and ReputationManager
        nft = new InfluencerNFT();
        reputationManager = new ReputationManager(address(nft), address(fanToken));

        // Grant necessary roles
        nft.grantRole(nft.MINTER_ROLE(), address(reputationManager));
        fanToken.grantRole(fanToken.BURNER_ROLE(), address(reputationManager));

        // Transfer FanTokens to fan for testing
        fanToken.transfer(fan, FAN_TOKEN_AMOUNT);

        // Register creator
        vm.startPrank(creator);
        reputationManager.registerCreator(creator, "Creator", "Gaming", "ipfs://creator");
        vm.stopPrank();

        vm.stopPrank();
    }

    function test_supportCreatorWithTokens_success() public {
        uint256 initialFanBalance = fanToken.balanceOf(fan);
        uint256 initialTotalSupply = fanToken.totalSupply();

        (uint256 initialScore,,,,) = reputationManager.getCreatorReputation(creator);

        vm.startPrank(fan);
        fanToken.approve(address(reputationManager), 100 * 10 ** 18);
        reputationManager.supportCreatorWithTokens(creator, 100 * 10 ** 18);
        vm.stopPrank();

        // Check fan's balance decreased
        assertEq(fanToken.balanceOf(fan), initialFanBalance - 100 * 10 ** 18);

        // Check total supply decreased (tokens burned)
        assertEq(fanToken.totalSupply(), initialTotalSupply - 100 * 10 ** 18);

        // Check creator's score increased
        (uint256 newScore,,,,) = reputationManager.getCreatorReputation(creator);
        uint256 expectedScoreIncrease = 100 * 10 ** 18 * TOKEN_WEIGHT;
        assertEq(newScore, initialScore + expectedScoreIncrease);
    }

    function test_supportCreatorWithTokens_insufficient_balance() public {
        vm.startPrank(fan);
        fanToken.approve(address(reputationManager), FAN_TOKEN_AMOUNT * 2); // Approve more than balance
        vm.expectRevert("Insufficient FanToken balance");
        reputationManager.supportCreatorWithTokens(creator, FAN_TOKEN_AMOUNT * 2);
        vm.stopPrank();
    }

    function test_supportCreatorWithTokens_zero_amount() public {
        vm.startPrank(fan);
        vm.expectRevert("Token amount must be positive");
        reputationManager.supportCreatorWithTokens(creator, 0);
        vm.stopPrank();
    }

    function test_supportCreatorWithTokens_creator_not_tracked() public {
        address untrackedCreator = address(0x999);
        vm.startPrank(fan);
        fanToken.approve(address(reputationManager), 100 * 10 ** 18);
        vm.expectRevert("Creator not tracked");
        reputationManager.supportCreatorWithTokens(untrackedCreator, 100 * 10 ** 18);
        vm.stopPrank();
    }

    function test_supportCreatorWithTokens_invalid_creator() public {
        vm.startPrank(fan);
        fanToken.approve(address(reputationManager), 100 * 10 ** 18);
        vm.expectRevert("Invalid creator address");
        reputationManager.supportCreatorWithTokens(address(0), 100 * 10 ** 18);
        vm.stopPrank();
    }

    function test_tokenWeight_configuration() public {
        assertEq(reputationManager.tokenWeight(), TOKEN_WEIGHT);

        vm.startPrank(owner);
        reputationManager.updateWeights(20, 5, 1, 3); // This should update donationWeight, but tokenWeight should remain
        vm.stopPrank();

        assertEq(reputationManager.tokenWeight(), TOKEN_WEIGHT);
    }

    function test_multiple_fans_supporting_creator() public {
        address fan2 = address(0x3);

        // Transfer tokens to second fan
        vm.startPrank(owner);
        fanToken.transfer(fan2, 200 * 10 ** 18);
        vm.stopPrank();

        (uint256 initialScore,,,,) = reputationManager.getCreatorReputation(creator);

        // First fan supports
        vm.startPrank(fan);
        fanToken.approve(address(reputationManager), 100 * 10 ** 18);
        reputationManager.supportCreatorWithTokens(creator, 100 * 10 ** 18);
        vm.stopPrank();

        // Second fan supports
        vm.startPrank(fan2);
        fanToken.approve(address(reputationManager), 50 * 10 ** 18);
        reputationManager.supportCreatorWithTokens(creator, 50 * 10 ** 18);
        vm.stopPrank();

        // Check total score increase
        (uint256 newScore,,,,) = reputationManager.getCreatorReputation(creator);
        uint256 expectedTotalIncrease = (100 * 10 ** 18 + 50 * 10 ** 18) * TOKEN_WEIGHT;
        assertEq(newScore, initialScore + expectedTotalIncrease);
    }
}
