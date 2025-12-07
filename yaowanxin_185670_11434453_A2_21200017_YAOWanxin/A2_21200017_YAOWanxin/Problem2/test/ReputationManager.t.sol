// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {Vm} from "forge-std/Vm.sol";
import {ReputationManager} from "../src/ReputationManager.sol";

/**
 * @title ReputationManagerTest
 * @notice Basic tests for ReputationManager contract functionality
 */
contract ReputationManagerTest is Test {
    ReputationManager public reputationManager;
    address public admin;
    address public operator;
    address public creator;

    function setUp() public {
        admin = address(this);
        operator = address(0x1);
        creator = address(0x2);

        // Deploy contract
        reputationManager = new ReputationManager();
        
        // Grant operator role
        reputationManager.grantRole(reputationManager.OPERATOR_ROLE(), operator);
    }

    function test_InitialThresholds() public view {
        assertEq(reputationManager.bronzeThreshold(), 100);
        assertEq(reputationManager.silverThreshold(), 500);
        assertEq(reputationManager.goldThreshold(), 1000);
    }

    function test_GetScoreUnregisteredCreator() public view {
        assertEq(reputationManager.getScore(creator), 0);
    }

    function test_GetTierUnregisteredCreator() public view {
        assertEq(reputationManager.getTier(creator), "Newbie");
    }

    function test_UpdateScore() public {
        vm.prank(operator);
        reputationManager.updateScore(creator, 50);
        
        assertEq(reputationManager.getScore(creator), 50);
        assertEq(reputationManager.getTier(creator), "Newbie");
    }

    function test_UpdateScoreEmitsEvent() public {
        vm.expectEmit(true, true, false, true);
        emit ReputationManager.InfluenceUpdated(creator, 50, operator, 50);
        
        vm.prank(operator);
        reputationManager.updateScore(creator, 50);
    }

    function test_TierProgression() public {
        // Start at Newbie
        assertEq(reputationManager.getTier(creator), "Newbie");
        
        // Update to Bronze
        vm.prank(operator);
        reputationManager.updateScore(creator, 100);
        assertEq(reputationManager.getTier(creator), "Bronze");
        
        // Update to Silver
        vm.prank(operator);
        reputationManager.updateScore(creator, 400);
        assertEq(reputationManager.getTier(creator), "Silver");
        
        // Update to Gold
        vm.prank(operator);
        reputationManager.updateScore(creator, 500);
        assertEq(reputationManager.getTier(creator), "Gold");
    }

    function test_TierChangedEvent() public {
        vm.expectEmit(true, false, false, true);
        emit ReputationManager.TierChanged(creator, "Newbie", "Bronze");
        
        vm.prank(operator);
        reputationManager.updateScore(creator, 100);
    }

    function test_SetThresholds() public {
        vm.expectEmit(false, false, false, true);
        emit ReputationManager.ThresholdsUpdated(200, 600, 1200);
        
        reputationManager.setThresholds(200, 600, 1200);
        
        assertEq(reputationManager.bronzeThreshold(), 200);
        assertEq(reputationManager.silverThreshold(), 600);
        assertEq(reputationManager.goldThreshold(), 1200);
    }

    function test_SetThresholdsRevertsInvalidOrder() public {
        vm.expectRevert("Bronze threshold must be less than Silver");
        reputationManager.setThresholds(500, 100, 1000);
        
        vm.expectRevert("Silver threshold must be less than Gold");
        reputationManager.setThresholds(100, 1000, 500);
    }

    function test_UpdateScoreRevertsNonOperator() public {
        address nonOperator = address(0x3);
        
        vm.prank(nonOperator);
        vm.expectRevert();
        reputationManager.updateScore(creator, 50);
    }

    function test_SetThresholdsRevertsNonAdmin() public {
        address nonAdmin = address(0x3);
        
        vm.prank(nonAdmin);
        vm.expectRevert();
        reputationManager.setThresholds(200, 600, 1200);
    }

    /**
     * @notice Test score updates and event emission
     * @dev Validates that score updates work correctly and emit proper events
     */
    function testFuzz_Property4_ScoreUpdateAndEventIntegrity(
        address fuzzCreator,
        uint256 initialPoints,
        uint256 additionalPoints
    ) public {
        // Bound inputs to reasonable ranges
        vm.assume(fuzzCreator != address(0));
        vm.assume(fuzzCreator != admin);
        vm.assume(fuzzCreator != operator);
        initialPoints = bound(initialPoints, 0, 5000);
        additionalPoints = bound(additionalPoints, 1, 5000);
        
        // Ensure no overflow
        vm.assume(initialPoints + additionalPoints <= type(uint256).max);

        // Set up initial score if needed
        if (initialPoints > 0) {
            vm.prank(operator);
            reputationManager.updateScore(fuzzCreator, initialPoints);
        }

        // Get state before update
        uint256 scoreBefore = reputationManager.getScore(fuzzCreator);
        string memory tierBefore = reputationManager.getTier(fuzzCreator);

        // Record logs to check events
        vm.recordLogs();

        // Perform the score update
        vm.prank(operator);
        reputationManager.updateScore(fuzzCreator, additionalPoints);

        // Verify score was updated correctly (Requirement 3.1)
        assertEq(
            reputationManager.getScore(fuzzCreator), 
            scoreBefore + additionalPoints, 
            "Score should be correctly increased"
        );

        // Get tier after update and check if it changed
        string memory tierAfter = reputationManager.getTier(fuzzCreator);
        bool tierChanged = keccak256(bytes(tierBefore)) != keccak256(bytes(tierAfter));

        // Verify events were emitted
        _verifyProperty4Events(
            vm.getRecordedLogs(),
            fuzzCreator,
            scoreBefore + additionalPoints,
            additionalPoints,
            tierBefore,
            tierAfter,
            tierChanged
        );
    }

    /**
     * @dev Helper function to verify events for Property 4
     */
    function _verifyProperty4Events(
        Vm.Log[] memory logs,
        address expectedCreator,
        uint256 expectedNewScore,
        uint256 expectedDelta,
        string memory expectedOldTier,
        string memory expectedNewTier,
        bool shouldHaveTierChanged
    ) internal view {
        bool foundInfluenceUpdated = false;
        bool foundTierChanged = false;

        for (uint256 i = 0; i < logs.length; i++) {
            // InfluenceUpdated event signature
            if (logs[i].topics[0] == keccak256("InfluenceUpdated(address,uint256,address,uint256)")) {
                foundInfluenceUpdated = true;
                
                // Verify indexed parameters
                assertEq(
                    address(uint160(uint256(logs[i].topics[1]))), 
                    expectedCreator, 
                    "Event creator mismatch"
                );
                assertEq(
                    address(uint160(uint256(logs[i].topics[2]))), 
                    operator, 
                    "Event updater mismatch"
                );
                
                // Decode and verify data fields
                (uint256 newScore, uint256 delta) = abi.decode(logs[i].data, (uint256, uint256));
                assertEq(newScore, expectedNewScore, "Event newScore mismatch");
                assertEq(delta, expectedDelta, "Event delta mismatch");
            }
            
            // TierChanged event signature
            if (logs[i].topics[0] == keccak256("TierChanged(address,string,string)")) {
                foundTierChanged = true;
                
                // Verify creator address
                assertEq(
                    address(uint160(uint256(logs[i].topics[1]))), 
                    expectedCreator, 
                    "TierChanged creator mismatch"
                );
                
                // Decode and verify tier strings
                (string memory oldTier, string memory newTier) = abi.decode(logs[i].data, (string, string));
                assertEq(oldTier, expectedOldTier, "TierChanged oldTier mismatch");
                assertEq(newTier, expectedNewTier, "TierChanged newTier mismatch");
            }
        }

        // Verify InfluenceUpdated event was always emitted (Requirement 3.3)
        assertTrue(foundInfluenceUpdated, "InfluenceUpdated event must be emitted");

        // Verify TierChanged event logic (Requirements 3.4, 3.5)
        if (shouldHaveTierChanged) {
            assertTrue(foundTierChanged, "TierChanged event must be emitted when tier changes");
        } else {
            assertFalse(foundTierChanged, "TierChanged event should not be emitted when tier stays same");
        }
    }

    /**
     * @notice Test access control for score updates
     * @dev Validates that only operators can update scores
     */
    function testFuzz_Property5_ScoreUpdateAccessControl(
        address unauthorizedCaller,
        address targetCreator,
        uint256 points
    ) public {
        // Ensure the unauthorized caller doesn't have OPERATOR_ROLE
        // Exclude admin, operator, and zero address
        vm.assume(unauthorizedCaller != address(0));
        vm.assume(unauthorizedCaller != admin);
        vm.assume(unauthorizedCaller != operator);
        vm.assume(targetCreator != address(0));
        
        // Bound points to reasonable range
        points = bound(points, 1, 10000);
        
        // Verify the caller doesn't have OPERATOR_ROLE
        assertFalse(
            reputationManager.hasRole(reputationManager.OPERATOR_ROLE(), unauthorizedCaller),
            "Test setup error: caller should not have OPERATOR_ROLE"
        );

        // Get score before attempted update
        uint256 scoreBefore = reputationManager.getScore(targetCreator);

        // Attempt to update score from unauthorized address should revert
        vm.prank(unauthorizedCaller);
        vm.expectRevert();
        reputationManager.updateScore(targetCreator, points);

        // Verify score remained unchanged (state should be preserved)
        assertEq(
            reputationManager.getScore(targetCreator),
            scoreBefore,
            "Score should remain unchanged after failed unauthorized update"
        );
    }

    /**
     * @notice Test tier calculation logic
     * @dev Validates that getTier returns correct tier based on score
     */
    function testFuzz_Property6_TierCalculationCorrectness(
        address fuzzCreator,
        uint256 score
    ) public {
        // Bound score to reasonable range to avoid overflow issues
        vm.assume(fuzzCreator != address(0));
        score = bound(score, 0, 100000);

        // Set the creator's score directly for testing
        vm.prank(operator);
        if (score > 0) {
            reputationManager.updateScore(fuzzCreator, score);
        }

        // Get current thresholds
        uint256 bronze = reputationManager.bronzeThreshold();
        uint256 silver = reputationManager.silverThreshold();
        uint256 gold = reputationManager.goldThreshold();

        // Get the tier from the contract
        string memory actualTier = reputationManager.getTier(fuzzCreator);

        // Determine expected tier based on score and thresholds
        string memory expectedTier;
        if (score >= gold) {
            expectedTier = "Gold"; // Requirement 7.4
        } else if (score >= silver) {
            expectedTier = "Silver"; // Requirement 7.3
        } else if (score >= bronze) {
            expectedTier = "Bronze"; // Requirement 7.2
        } else {
            expectedTier = "Newbie"; // Requirement 7.1
        }

        // Verify the tier matches expected (Requirement 5.2)
        assertEq(
            keccak256(bytes(actualTier)),
            keccak256(bytes(expectedTier)),
            string(abi.encodePacked(
                "Tier mismatch for score ", 
                vm.toString(score),
                ": expected ",
                expectedTier,
                " but got ",
                actualTier
            ))
        );
    }

    /**
     * @notice Test tier calculation with custom thresholds
     */
    function testFuzz_Property6_TierCalculationWithCustomThresholds(
        address fuzzCreator,
        uint256 score,
        uint256 customBronze,
        uint256 customSilver,
        uint256 customGold
    ) public {
        // Bound inputs to valid ranges
        vm.assume(fuzzCreator != address(0));
        score = bound(score, 0, 100000);
        
        // Ensure thresholds are in valid order: bronze < silver < gold
        customBronze = bound(customBronze, 1, 10000);
        customSilver = bound(customSilver, customBronze + 1, 20000);
        customGold = bound(customGold, customSilver + 1, 30000);

        // Set custom thresholds
        reputationManager.setThresholds(customBronze, customSilver, customGold);

        // Set the creator's score
        if (score > 0) {
            vm.prank(operator);
            reputationManager.updateScore(fuzzCreator, score);
        }

        // Get the tier from the contract
        string memory actualTier = reputationManager.getTier(fuzzCreator);

        // Determine expected tier based on score and custom thresholds
        string memory expectedTier;
        if (score >= customGold) {
            expectedTier = "Gold";
        } else if (score >= customSilver) {
            expectedTier = "Silver";
        } else if (score >= customBronze) {
            expectedTier = "Bronze";
        } else {
            expectedTier = "Newbie";
        }

        // Verify the tier matches expected
        assertEq(
            keccak256(bytes(actualTier)),
            keccak256(bytes(expectedTier)),
            string(abi.encodePacked(
                "Tier mismatch with custom thresholds (B:",
                vm.toString(customBronze),
                " S:",
                vm.toString(customSilver),
                " G:",
                vm.toString(customGold),
                ") for score ",
                vm.toString(score),
                ": expected ",
                expectedTier,
                " but got ",
                actualTier
            ))
        );
    }

    /**
     * @notice Test tier change event emission
     * @dev Validates that TierChanged event is emitted when tier changes
     */
    function testFuzz_Property7_TierChangeEvent(
        address fuzzCreator,
        uint256 initialScore,
        uint256 additionalPoints
    ) public {
        // Bound inputs to reasonable ranges
        vm.assume(fuzzCreator != address(0));
        vm.assume(fuzzCreator != admin);
        vm.assume(fuzzCreator != operator);
        
        // Bound scores to avoid overflow and stay within reasonable range
        initialScore = bound(initialScore, 0, 5000);
        additionalPoints = bound(additionalPoints, 1, 5000);
        vm.assume(initialScore + additionalPoints <= 10000);

        // Get current thresholds
        uint256 bronze = reputationManager.bronzeThreshold();
        uint256 silver = reputationManager.silverThreshold();
        uint256 gold = reputationManager.goldThreshold();

        // Set initial score if needed
        if (initialScore > 0) {
            vm.prank(operator);
            reputationManager.updateScore(fuzzCreator, initialScore);
        }

        // Calculate expected tiers before and after
        string memory expectedOldTier = _calculateExpectedTier(initialScore, bronze, silver, gold);
        uint256 finalScore = initialScore + additionalPoints;
        string memory expectedNewTier = _calculateExpectedTier(finalScore, bronze, silver, gold);

        // Determine if tier should change
        bool shouldTierChange = keccak256(bytes(expectedOldTier)) != keccak256(bytes(expectedNewTier));

        // Record logs to check events
        vm.recordLogs();

        // Perform the score update
        vm.prank(operator);
        reputationManager.updateScore(fuzzCreator, additionalPoints);

        // Verify TierChanged event logic
        _verifyProperty7TierChangeEvent(
            vm.getRecordedLogs(),
            fuzzCreator,
            expectedOldTier,
            expectedNewTier,
            shouldTierChange
        );
    }

    /**
     * @dev Helper function to verify TierChanged event for Property 7
     */
    function _verifyProperty7TierChangeEvent(
        Vm.Log[] memory logs,
        address expectedCreator,
        string memory expectedOldTier,
        string memory expectedNewTier,
        bool shouldTierChange
    ) internal view {
        bool foundTierChanged = false;
        
        for (uint256 i = 0; i < logs.length; i++) {
            // TierChanged event signature: TierChanged(address,string,string)
            if (logs[i].topics[0] == keccak256("TierChanged(address,string,string)")) {
                foundTierChanged = true;
                
                // Verify creator address (indexed parameter)
                assertEq(
                    address(uint160(uint256(logs[i].topics[1]))), 
                    expectedCreator, 
                    "TierChanged event creator mismatch"
                );
                
                // Decode and verify tier strings (data parameters)
                (string memory oldTier, string memory newTier) = abi.decode(
                    logs[i].data, 
                    (string, string)
                );
                
                // Verify old tier matches expected
                assertEq(
                    keccak256(bytes(oldTier)),
                    keccak256(bytes(expectedOldTier)),
                    "TierChanged oldTier mismatch"
                );
                
                // Verify new tier matches expected
                assertEq(
                    keccak256(bytes(newTier)),
                    keccak256(bytes(expectedNewTier)),
                    "TierChanged newTier mismatch"
                );
            }
        }

        // Verify event emission matches expectation (Requirement 7.5)
        if (shouldTierChange) {
            assertTrue(foundTierChanged, "TierChanged event must be emitted when tier changes");
        } else {
            assertFalse(foundTierChanged, "TierChanged event should NOT be emitted when tier stays same");
        }
    }

    /**
     * @dev Helper function to calculate expected tier based on score and thresholds
     */
    function _calculateExpectedTier(
        uint256 score,
        uint256 bronze,
        uint256 silver,
        uint256 gold
    ) internal pure returns (string memory) {
        if (score >= gold) {
            return "Gold";
        } else if (score >= silver) {
            return "Silver";
        } else if (score >= bronze) {
            return "Bronze";
        } else {
            return "Newbie";
        }
    }

    /**
     * @notice Test threshold setting and validation
     * @dev Validates that thresholds can be set correctly and invalid values are rejected
     */
    function testFuzz_Property8_ThresholdSettingAndValidation(
        uint256 bronze,
        uint256 silver,
        uint256 gold
    ) public {
        // Bound thresholds to reasonable ranges
        bronze = bound(bronze, 1, 50000);
        silver = bound(silver, 1, 50000);
        gold = bound(gold, 1, 50000);

        // Determine if this is a valid threshold combination
        bool isValid = (bronze < silver) && (silver < gold);

        if (isValid) {
            // Valid thresholds: should succeed and emit event (Requirements 4.1, 4.4)
            
            // Record logs to verify event emission
            vm.recordLogs();

            // Call setThresholds as admin
            reputationManager.setThresholds(bronze, silver, gold);

            // Verify thresholds were updated correctly (Requirement 4.1)
            assertEq(
                reputationManager.bronzeThreshold(),
                bronze,
                "Bronze threshold should be updated"
            );
            assertEq(
                reputationManager.silverThreshold(),
                silver,
                "Silver threshold should be updated"
            );
            assertEq(
                reputationManager.goldThreshold(),
                gold,
                "Gold threshold should be updated"
            );

            // Verify ThresholdsUpdated event was emitted (Requirement 4.4)
            Vm.Log[] memory logs = vm.getRecordedLogs();
            bool foundEvent = false;

            for (uint256 i = 0; i < logs.length; i++) {
                if (logs[i].topics[0] == keccak256("ThresholdsUpdated(uint256,uint256,uint256)")) {
                    foundEvent = true;
                    
                    // Decode and verify event data
                    (uint256 eventBronze, uint256 eventSilver, uint256 eventGold) = 
                        abi.decode(logs[i].data, (uint256, uint256, uint256));
                    
                    assertEq(eventBronze, bronze, "Event bronze mismatch");
                    assertEq(eventSilver, silver, "Event silver mismatch");
                    assertEq(eventGold, gold, "Event gold mismatch");
                }
            }

            assertTrue(foundEvent, "ThresholdsUpdated event must be emitted");

        } else {
            // Invalid thresholds: should revert (Requirement 4.3)
            
            // Store old thresholds to verify they remain unchanged
            uint256 oldBronze = reputationManager.bronzeThreshold();
            uint256 oldSilver = reputationManager.silverThreshold();
            uint256 oldGold = reputationManager.goldThreshold();

            // Attempt to set invalid thresholds should revert
            vm.expectRevert();
            reputationManager.setThresholds(bronze, silver, gold);

            // Verify thresholds remained unchanged after failed update
            assertEq(
                reputationManager.bronzeThreshold(),
                oldBronze,
                "Bronze threshold should remain unchanged after failed update"
            );
            assertEq(
                reputationManager.silverThreshold(),
                oldSilver,
                "Silver threshold should remain unchanged after failed update"
            );
            assertEq(
                reputationManager.goldThreshold(),
                oldGold,
                "Gold threshold should remain unchanged after failed update"
            );
        }
    }

    /**
     * @notice Test threshold boundary conditions
     */
    function testFuzz_Property8_ThresholdBoundaryConditions(
        uint256 baseValue,
        uint256 offset1,
        uint256 offset2
    ) public {
        // Test boundary conditions with controlled offsets
        baseValue = bound(baseValue, 100, 10000);
        offset1 = bound(offset1, 0, 1000);
        offset2 = bound(offset2, 0, 1000);

        // Test case 1: Equal bronze and silver (should fail)
        uint256 bronze1 = baseValue;
        uint256 silver1 = baseValue; // Equal to bronze
        uint256 gold1 = baseValue + offset1 + 1;
        
        if (gold1 > silver1) {
            vm.expectRevert("Bronze threshold must be less than Silver");
            reputationManager.setThresholds(bronze1, silver1, gold1);
        }

        // Test case 2: Equal silver and gold (should fail)
        uint256 bronze2 = baseValue;
        uint256 silver2 = baseValue + offset1 + 1;
        uint256 gold2 = silver2; // Equal to silver
        
        vm.expectRevert("Silver threshold must be less than Gold");
        reputationManager.setThresholds(bronze2, silver2, gold2);

        // Test case 3: Valid with minimal differences (should succeed)
        uint256 bronze3 = baseValue;
        uint256 silver3 = baseValue + 1;
        uint256 gold3 = baseValue + 2;
        
        reputationManager.setThresholds(bronze3, silver3, gold3);
        assertEq(reputationManager.bronzeThreshold(), bronze3);
        assertEq(reputationManager.silverThreshold(), silver3);
        assertEq(reputationManager.goldThreshold(), gold3);
    }

    /**
     * @notice Test access control for threshold setting
     * @dev Validates that only admins can set thresholds
     */
    function testFuzz_Property9_ThresholdSettingAccessControl(
        address unauthorizedCaller,
        uint256 bronze,
        uint256 silver,
        uint256 gold
    ) public {
        // Ensure the unauthorized caller doesn't have DEFAULT_ADMIN_ROLE
        // Exclude admin (which is address(this) in setUp) and zero address
        vm.assume(unauthorizedCaller != address(0));
        vm.assume(unauthorizedCaller != admin);
        vm.assume(unauthorizedCaller != address(this));
        
        // Bound thresholds to valid ranges (bronze < silver < gold)
        bronze = bound(bronze, 1, 10000);
        silver = bound(silver, bronze + 1, 20000);
        gold = bound(gold, silver + 1, 30000);
        
        // Verify the caller doesn't have DEFAULT_ADMIN_ROLE
        assertFalse(
            reputationManager.hasRole(reputationManager.DEFAULT_ADMIN_ROLE(), unauthorizedCaller),
            "Test setup error: caller should not have DEFAULT_ADMIN_ROLE"
        );

        // Store current thresholds to verify they remain unchanged
        uint256 oldBronze = reputationManager.bronzeThreshold();
        uint256 oldSilver = reputationManager.silverThreshold();
        uint256 oldGold = reputationManager.goldThreshold();

        // Attempt to set thresholds from unauthorized address should revert (Requirement 4.2)
        vm.prank(unauthorizedCaller);
        vm.expectRevert();
        reputationManager.setThresholds(bronze, silver, gold);

        // Verify thresholds remained unchanged after failed unauthorized update
        assertEq(
            reputationManager.bronzeThreshold(),
            oldBronze,
            "Bronze threshold should remain unchanged after failed unauthorized update"
        );
        assertEq(
            reputationManager.silverThreshold(),
            oldSilver,
            "Silver threshold should remain unchanged after failed unauthorized update"
        );
        assertEq(
            reputationManager.goldThreshold(),
            oldGold,
            "Gold threshold should remain unchanged after failed unauthorized update"
        );
    }

    /**
     * @notice Test score query correctness
     * @dev Validates that getScore returns correct values
     */
    function testFuzz_Property10_ScoreQueryCorrectness(
        address fuzzCreator,
        uint256 score
    ) public {
        // Exclude special addresses
        vm.assume(fuzzCreator != address(0));
        vm.assume(fuzzCreator != admin);
        vm.assume(fuzzCreator != operator);
        
        // Bound score to reasonable range
        score = bound(score, 0, 100000);

        // Test 1: Unregistered creator should return 0 (Requirement 5.3)
        uint256 scoreBeforeUpdate = reputationManager.getScore(fuzzCreator);
        assertEq(
            scoreBeforeUpdate,
            0,
            "Unregistered creator should have score of 0"
        );

        // Test 2: After updating score, getScore should return the correct value (Requirement 5.1)
        if (score > 0) {
            vm.prank(operator);
            reputationManager.updateScore(fuzzCreator, score);
            
            uint256 scoreAfterUpdate = reputationManager.getScore(fuzzCreator);
            assertEq(
                scoreAfterUpdate,
                score,
                "getScore should return the current score after update"
            );
        }

        // Test 3: Multiple updates should accumulate correctly
        if (score > 0 && score <= 50000) {
            // Add more points
            uint256 additionalPoints = bound(score, 1, 50000);
            
            uint256 scoreBefore = reputationManager.getScore(fuzzCreator);
            
            vm.prank(operator);
            reputationManager.updateScore(fuzzCreator, additionalPoints);
            
            uint256 scoreAfter = reputationManager.getScore(fuzzCreator);
            assertEq(
                scoreAfter,
                scoreBefore + additionalPoints,
                "getScore should return accumulated score after multiple updates"
            );
        }
    }

    /**
     * @notice Test score query isolation between creators
     */
    function testFuzz_Property10_ScoreQueryIsolation(
        address creator1,
        address creator2,
        uint256 score1,
        uint256 score2
    ) public {
        // Ensure creators are different and valid
        vm.assume(creator1 != address(0));
        vm.assume(creator2 != address(0));
        vm.assume(creator1 != creator2);
        vm.assume(creator1 != admin && creator1 != operator);
        vm.assume(creator2 != admin && creator2 != operator);
        
        // Bound scores to reasonable ranges
        score1 = bound(score1, 1, 50000);
        score2 = bound(score2, 1, 50000);

        // Update scores for both creators
        vm.prank(operator);
        reputationManager.updateScore(creator1, score1);
        
        vm.prank(operator);
        reputationManager.updateScore(creator2, score2);

        // Verify each creator's score is isolated and correct (Requirement 5.1)
        assertEq(
            reputationManager.getScore(creator1),
            score1,
            "Creator 1 score should be isolated and correct"
        );
        assertEq(
            reputationManager.getScore(creator2),
            score2,
            "Creator 2 score should be isolated and correct"
        );

        // Update creator1's score again and verify creator2's score is unaffected
        uint256 additionalPoints = bound(score1, 1, 50000);
        vm.prank(operator);
        reputationManager.updateScore(creator1, additionalPoints);

        assertEq(
            reputationManager.getScore(creator1),
            score1 + additionalPoints,
            "Creator 1 score should be updated correctly"
        );
        assertEq(
            reputationManager.getScore(creator2),
            score2,
            "Creator 2 score should remain unchanged when creator 1 is updated"
        );
    }
}
