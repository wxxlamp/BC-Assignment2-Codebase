// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {Vm} from "forge-std/Vm.sol";
import {InfluencerNFT} from "../src/InfluencerNFT.sol";
import {ReputationManager} from "../src/ReputationManager.sol";
import {FanToken} from "../src/FanToken.sol";

/**
 * @title IntegrationTest
 * @notice Integration tests for the Influencer Reputation Platform
 * @dev Tests interactions between InfluencerNFT and ReputationManager contracts,
 *      complete creator registration flows, score updates causing tier changes,
 *      and cross-contract event triggering
 */
contract IntegrationTest is Test {
    InfluencerNFT public nft;
    ReputationManager public reputationManager;
    FanToken public fanToken;
    
    address public admin;
    address public operator;
    address public creator1;
    address public creator2;
    address public creator3;
    
    string constant TEST_URI_1 = "ipfs://QmCreator1";
    string constant TEST_URI_2 = "ipfs://QmCreator2";
    string constant TEST_URI_3 = "ipfs://QmCreator3";
    
    // Events from ReputationManager
    event InfluenceUpdated(
        address indexed creator,
        uint256 newScore,
        address indexed updater,
        uint256 delta
    );
    
    event TierChanged(
        address indexed creator,
        string oldTier,
        string newTier
    );
    
    // Events from InfluencerNFT
    event CreatorRegistered(
        address indexed creator,
        uint256 indexed tokenId,
        string uri
    );
    
    event TierAnnounced(
        address indexed creator,
        string tier
    );
    
    function setUp() public {
        admin = address(this);
        operator = makeAddr("operator");
        creator1 = makeAddr("creator1");
        creator2 = makeAddr("creator2");
        creator3 = makeAddr("creator3");
        
        // Deploy contracts in correct order
        reputationManager = new ReputationManager();
        nft = new InfluencerNFT(address(reputationManager));
        fanToken = new FanToken("Fan Token", "FAN", 1000000 * 10**18);
        
        // Grant operator role
        reputationManager.grantRole(reputationManager.OPERATOR_ROLE(), operator);
    }
    
    /**
     * @notice Test 1: InfluencerNFT and ReputationManager interaction
     * @dev Verifies that InfluencerNFT correctly queries ReputationManager for tier information
     */
    function test_NFTReputationManagerInteraction() public {
        // Scenario 1: Creator with no score registers (should be Newbie)
        vm.expectEmit(true, false, false, true);
        emit TierAnnounced(creator1, "Newbie");
        
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        // Verify NFT was minted
        assertTrue(nft.hasNft(creator1));
        assertEq(nft.ownerOf(1), creator1);
        
        // Scenario 2: Creator with Bronze score registers
        vm.prank(operator);
        reputationManager.updateScore(creator2, 150);
        
        vm.expectEmit(true, false, false, true);
        emit TierAnnounced(creator2, "Bronze");
        
        vm.prank(creator2);
        nft.registerCreator(TEST_URI_2);
        
        // Scenario 3: Creator with Gold score registers
        vm.prank(operator);
        reputationManager.updateScore(creator3, 1500);
        
        vm.expectEmit(true, false, false, true);
        emit TierAnnounced(creator3, "Gold");
        
        vm.prank(creator3);
        nft.registerCreator(TEST_URI_3);
        
        // Verify all creators have correct NFTs
        assertEq(nft.creatorToTokenId(creator1), 1);
        assertEq(nft.creatorToTokenId(creator2), 2);
        assertEq(nft.creatorToTokenId(creator3), 3);
    }
    
    /**
     * @notice Test 2: Complete creator registration flow
     * @dev Tests the full lifecycle: registration → score updates → tier progression
     */
    function test_CompleteCreatorRegistrationFlow() public {
        // Step 1: Creator registers with no prior score
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        uint256 tokenId = nft.creatorToTokenId(creator1);
        assertEq(tokenId, 1);
        assertEq(nft.tokenURI(tokenId), TEST_URI_1);
        assertEq(reputationManager.getScore(creator1), 0);
        assertEq(reputationManager.getTier(creator1), "Newbie");
        
        // Step 2: Creator earns points and reaches Bronze
        vm.prank(operator);
        reputationManager.updateScore(creator1, 100);
        
        assertEq(reputationManager.getScore(creator1), 100);
        assertEq(reputationManager.getTier(creator1), "Bronze");
        
        // Step 3: Creator continues to earn points and reaches Silver
        vm.prank(operator);
        reputationManager.updateScore(creator1, 400);
        
        assertEq(reputationManager.getScore(creator1), 500);
        assertEq(reputationManager.getTier(creator1), "Silver");
        
        // Step 4: Creator updates their metadata
        string memory newUri = "ipfs://QmUpdatedCreator1";
        vm.prank(creator1);
        nft.updateMetadata(tokenId, newUri);
        
        assertEq(nft.tokenURI(tokenId), newUri);
        
        // Step 5: Creator reaches Gold tier
        vm.prank(operator);
        reputationManager.updateScore(creator1, 500);
        
        assertEq(reputationManager.getScore(creator1), 1000);
        assertEq(reputationManager.getTier(creator1), "Gold");
        
        // Verify NFT ownership hasn't changed throughout
        assertEq(nft.ownerOf(tokenId), creator1);
        assertTrue(nft.hasNft(creator1));
    }
    
    /**
     * @notice Test 3: Score updates causing tier changes
     * @dev Tests various scenarios where score updates trigger tier transitions
     */
    function test_ScoreUpdatesCausingTierChanges() public {
        // Register creator
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        // Test 1: Newbie → Bronze transition
        vm.expectEmit(true, false, false, true);
        emit TierChanged(creator1, "Newbie", "Bronze");
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 100);
        
        // Test 2: Bronze → Silver transition
        vm.expectEmit(true, false, false, true);
        emit TierChanged(creator1, "Bronze", "Silver");
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 400);
        
        // Test 3: Silver → Gold transition
        vm.expectEmit(true, false, false, true);
        emit TierChanged(creator1, "Silver", "Gold");
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 500);
        
        // Test 4: Score update within same tier (no TierChanged event)
        vm.recordLogs();
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 100);
        
        // Verify InfluenceUpdated was emitted but not TierChanged
        Vm.Log[] memory logs = vm.getRecordedLogs();
        bool foundInfluenceUpdated = false;
        bool foundTierChanged = false;
        
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].topics[0] == keccak256("InfluenceUpdated(address,uint256,address,uint256)")) {
                foundInfluenceUpdated = true;
            }
            if (logs[i].topics[0] == keccak256("TierChanged(address,string,string)")) {
                foundTierChanged = true;
            }
        }
        
        assertTrue(foundInfluenceUpdated, "InfluenceUpdated should be emitted");
        assertFalse(foundTierChanged, "TierChanged should NOT be emitted for same-tier update");
        
        // Verify final state
        assertEq(reputationManager.getScore(creator1), 1100);
        assertEq(reputationManager.getTier(creator1), "Gold");
    }
    
    /**
     * @notice Test 4: Cross-contract event triggering
     * @dev Verifies that events are properly emitted across contract boundaries
     */
    function test_CrossContractEventTriggering() public {
        // Test 1: Registration triggers both CreatorRegistered and TierAnnounced
        vm.recordLogs();
        
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        Vm.Log[] memory logs = vm.getRecordedLogs();
        bool foundCreatorRegistered = false;
        bool foundTierAnnounced = false;
        
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].topics[0] == keccak256("CreatorRegistered(address,uint256,string)")) {
                foundCreatorRegistered = true;
                assertEq(address(uint160(uint256(logs[i].topics[1]))), creator1);
            }
            if (logs[i].topics[0] == keccak256("TierAnnounced(address,string)")) {
                foundTierAnnounced = true;
                assertEq(address(uint160(uint256(logs[i].topics[1]))), creator1);
            }
        }
        
        assertTrue(foundCreatorRegistered, "CreatorRegistered event should be emitted");
        assertTrue(foundTierAnnounced, "TierAnnounced event should be emitted");
        
        // Test 2: Score update that changes tier triggers both InfluenceUpdated and TierChanged
        vm.recordLogs();
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 100);
        
        logs = vm.getRecordedLogs();
        bool foundInfluenceUpdated = false;
        bool foundTierChanged = false;
        
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].topics[0] == keccak256("InfluenceUpdated(address,uint256,address,uint256)")) {
                foundInfluenceUpdated = true;
                assertEq(address(uint160(uint256(logs[i].topics[1]))), creator1);
                assertEq(address(uint160(uint256(logs[i].topics[2]))), operator);
            }
            if (logs[i].topics[0] == keccak256("TierChanged(address,string,string)")) {
                foundTierChanged = true;
                assertEq(address(uint160(uint256(logs[i].topics[1]))), creator1);
            }
        }
        
        assertTrue(foundInfluenceUpdated, "InfluenceUpdated event should be emitted");
        assertTrue(foundTierChanged, "TierChanged event should be emitted");
    }
    
    /**
     * @notice Test 5: Multiple creators with different progression paths
     * @dev Tests that multiple creators can coexist with independent scores and tiers
     */
    function test_MultipleCreatorsIndependentProgression() public {
        // Register three creators
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        vm.prank(creator2);
        nft.registerCreator(TEST_URI_2);
        
        vm.prank(creator3);
        nft.registerCreator(TEST_URI_3);
        
        // Verify all start at Newbie
        assertEq(reputationManager.getTier(creator1), "Newbie");
        assertEq(reputationManager.getTier(creator2), "Newbie");
        assertEq(reputationManager.getTier(creator3), "Newbie");
        
        // Creator1 reaches Bronze
        vm.prank(operator);
        reputationManager.updateScore(creator1, 150);
        assertEq(reputationManager.getTier(creator1), "Bronze");
        
        // Creator2 reaches Silver
        vm.prank(operator);
        reputationManager.updateScore(creator2, 600);
        assertEq(reputationManager.getTier(creator2), "Silver");
        
        // Creator3 reaches Gold
        vm.prank(operator);
        reputationManager.updateScore(creator3, 1200);
        assertEq(reputationManager.getTier(creator3), "Gold");
        
        // Verify scores are independent
        assertEq(reputationManager.getScore(creator1), 150);
        assertEq(reputationManager.getScore(creator2), 600);
        assertEq(reputationManager.getScore(creator3), 1200);
        
        // Verify NFT ownership is independent
        assertEq(nft.ownerOf(1), creator1);
        assertEq(nft.ownerOf(2), creator2);
        assertEq(nft.ownerOf(3), creator3);
        
        // Update creator1 again and verify others are unaffected
        vm.prank(operator);
        reputationManager.updateScore(creator1, 50);
        
        assertEq(reputationManager.getScore(creator1), 200);
        assertEq(reputationManager.getScore(creator2), 600); // Unchanged
        assertEq(reputationManager.getScore(creator3), 1200); // Unchanged
    }
    
    /**
     * @notice Test 6: Tier changes with custom thresholds
     * @dev Tests that tier calculations update correctly when thresholds are changed
     */
    function test_TierChangesWithCustomThresholds() public {
        // Register creator and give them a score
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 300);
        
        // With default thresholds (100, 500, 1000), score of 300 = Bronze
        assertEq(reputationManager.getTier(creator1), "Bronze");
        
        // Change thresholds so 300 becomes Silver (new thresholds: 50, 250, 800)
        reputationManager.setThresholds(50, 250, 800);
        
        // Verify tier is now Silver without changing score
        assertEq(reputationManager.getTier(creator1), "Silver");
        assertEq(reputationManager.getScore(creator1), 300); // Score unchanged
        
        // Add more points to reach Gold with new thresholds
        vm.expectEmit(true, false, false, true);
        emit TierChanged(creator1, "Silver", "Gold");
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 500);
        
        assertEq(reputationManager.getScore(creator1), 800);
        assertEq(reputationManager.getTier(creator1), "Gold");
    }
    
    /**
     * @notice Test 7: Registration with pre-existing score
     * @dev Tests that creators can have scores before registering, and NFT registration
     *      correctly announces their current tier
     */
    function test_RegistrationWithPreExistingScore() public {
        // Give creator a score before they register
        vm.prank(operator);
        reputationManager.updateScore(creator1, 750);
        
        // Verify score exists but no NFT yet
        assertEq(reputationManager.getScore(creator1), 750);
        assertEq(reputationManager.getTier(creator1), "Silver");
        assertFalse(nft.hasNft(creator1));
        
        // Register creator - should announce Silver tier
        vm.expectEmit(true, false, false, true);
        emit TierAnnounced(creator1, "Silver");
        
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        // Verify NFT was created and tier is correct
        assertTrue(nft.hasNft(creator1));
        assertEq(nft.ownerOf(1), creator1);
        assertEq(reputationManager.getTier(creator1), "Silver");
    }
    
    /**
     * @notice Test 8: Rapid tier progression
     * @dev Tests a creator rapidly progressing through all tiers
     */
    function test_RapidTierProgression() public {
        // Register creator
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        // Record all events during rapid progression
        vm.recordLogs();
        
        // Jump directly to Gold in one update
        vm.prank(operator);
        reputationManager.updateScore(creator1, 1500);
        
        // Verify final state
        assertEq(reputationManager.getScore(creator1), 1500);
        assertEq(reputationManager.getTier(creator1), "Gold");
        
        // Verify TierChanged event was emitted (Newbie → Gold)
        Vm.Log[] memory logs = vm.getRecordedLogs();
        bool foundTierChanged = false;
        
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].topics[0] == keccak256("TierChanged(address,string,string)")) {
                foundTierChanged = true;
                (string memory oldTier, string memory newTier) = abi.decode(logs[i].data, (string, string));
                assertEq(oldTier, "Newbie");
                assertEq(newTier, "Gold");
            }
        }
        
        assertTrue(foundTierChanged, "TierChanged event should be emitted for Newbie to Gold jump");
    }
    
    /**
     * @notice Test 9: Access control integration
     * @dev Tests that access controls work correctly across contract interactions
     */
    function test_AccessControlIntegration() public {
        address unauthorized = makeAddr("unauthorized");
        
        // Register creator
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        uint256 tokenId = nft.creatorToTokenId(creator1);
        
        // Test 1: Unauthorized user cannot update scores
        vm.prank(unauthorized);
        vm.expectRevert();
        reputationManager.updateScore(creator1, 100);
        
        // Test 2: Unauthorized user cannot update thresholds
        vm.prank(unauthorized);
        vm.expectRevert();
        reputationManager.setThresholds(200, 600, 1200);
        
        // Test 3: Non-owner cannot update NFT metadata
        vm.prank(unauthorized);
        vm.expectRevert("Not token owner");
        nft.updateMetadata(tokenId, "ipfs://QmUnauthorized");
        
        // Test 4: Operator CAN update scores
        vm.prank(operator);
        reputationManager.updateScore(creator1, 100);
        assertEq(reputationManager.getScore(creator1), 100);
        
        // Test 5: Admin CAN update thresholds
        reputationManager.setThresholds(200, 600, 1200);
        assertEq(reputationManager.bronzeThreshold(), 200);
        
        // Test 6: Owner CAN update their own metadata
        vm.prank(creator1);
        nft.updateMetadata(tokenId, "ipfs://QmUpdated");
        assertEq(nft.tokenURI(tokenId), "ipfs://QmUpdated");
    }
    
    /**
     * @notice Test 10: Event data integrity across contracts
     * @dev Verifies that all event data is accurate and consistent across contract calls
     */
    function test_EventDataIntegrityAcrossContracts() public {
        // Register creator and record events
        vm.recordLogs();
        
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        Vm.Log[] memory registrationLogs = vm.getRecordedLogs();
        
        // Verify CreatorRegistered event data
        for (uint256 i = 0; i < registrationLogs.length; i++) {
            if (registrationLogs[i].topics[0] == keccak256("CreatorRegistered(address,uint256,string)")) {
                address eventCreator = address(uint160(uint256(registrationLogs[i].topics[1])));
                uint256 eventTokenId = uint256(registrationLogs[i].topics[2]);
                
                assertEq(eventCreator, creator1);
                assertEq(eventTokenId, 1);
            }
        }
        
        // Update score and record events
        vm.recordLogs();
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 250);
        
        Vm.Log[] memory updateLogs = vm.getRecordedLogs();
        
        // Verify InfluenceUpdated event data
        for (uint256 i = 0; i < updateLogs.length; i++) {
            if (updateLogs[i].topics[0] == keccak256("InfluenceUpdated(address,uint256,address,uint256)")) {
                address eventCreator = address(uint160(uint256(updateLogs[i].topics[1])));
                address eventUpdater = address(uint160(uint256(updateLogs[i].topics[2])));
                (uint256 newScore, uint256 delta) = abi.decode(updateLogs[i].data, (uint256, uint256));
                
                assertEq(eventCreator, creator1);
                assertEq(eventUpdater, operator);
                assertEq(newScore, 250);
                assertEq(delta, 250);
            }
        }
        
        // Verify TierChanged event data
        for (uint256 i = 0; i < updateLogs.length; i++) {
            if (updateLogs[i].topics[0] == keccak256("TierChanged(address,string,string)")) {
                address eventCreator = address(uint160(uint256(updateLogs[i].topics[1])));
                (string memory oldTier, string memory newTier) = abi.decode(updateLogs[i].data, (string, string));
                
                assertEq(eventCreator, creator1);
                assertEq(oldTier, "Newbie");
                assertEq(newTier, "Bronze");
            }
        }
    }
    
    /**
     * @notice Test 11: Complex multi-creator scenario
     * @dev Tests a realistic scenario with multiple creators at different stages
     */
    function test_ComplexMultiCreatorScenario() public {
        // Scenario: Three creators with different journeys
        
        // Creator1: Registers, slowly progresses
        vm.prank(creator1);
        nft.registerCreator(TEST_URI_1);
        
        vm.prank(operator);
        reputationManager.updateScore(creator1, 50);
        assertEq(reputationManager.getTier(creator1), "Newbie");
        
        // Creator2: Has score before registering
        vm.prank(operator);
        reputationManager.updateScore(creator2, 400);
        
        vm.prank(creator2);
        nft.registerCreator(TEST_URI_2);
        assertEq(reputationManager.getTier(creator2), "Bronze");
        
        // Creator1: Reaches Bronze
        vm.prank(operator);
        reputationManager.updateScore(creator1, 60);
        assertEq(reputationManager.getTier(creator1), "Bronze");
        
        // Creator3: Registers and rapidly progresses to Gold
        vm.prank(creator3);
        nft.registerCreator(TEST_URI_3);
        
        vm.prank(operator);
        reputationManager.updateScore(creator3, 1500);
        assertEq(reputationManager.getTier(creator3), "Gold");
        
        // Creator2: Updates metadata and reaches Silver
        vm.prank(creator2);
        nft.updateMetadata(2, "ipfs://QmUpdatedCreator2");
        
        vm.prank(operator);
        reputationManager.updateScore(creator2, 150);
        assertEq(reputationManager.getTier(creator2), "Silver");
        
        // Admin changes thresholds
        reputationManager.setThresholds(80, 400, 900);
        
        // Verify new tier calculations
        assertEq(reputationManager.getTier(creator1), "Bronze"); // 110 >= 80
        assertEq(reputationManager.getTier(creator2), "Silver"); // 550 >= 400
        assertEq(reputationManager.getTier(creator3), "Gold");   // 1500 >= 900
        
        // Verify all NFTs are intact
        assertEq(nft.ownerOf(1), creator1);
        assertEq(nft.ownerOf(2), creator2);
        assertEq(nft.ownerOf(3), creator3);
        
        // Verify metadata
        assertEq(nft.tokenURI(1), TEST_URI_1);
        assertEq(nft.tokenURI(2), "ipfs://QmUpdatedCreator2");
        assertEq(nft.tokenURI(3), TEST_URI_3);
    }
}
