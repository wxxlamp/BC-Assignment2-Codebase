// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {FanToken} from "../src/FanToken.sol";

contract FanTokenTest is Test {
    FanToken public token;
    address public owner;
    address public user1;
    address public user2;
    
    uint256 constant INITIAL_SUPPLY = 1000000 * 10**18; // 1 million tokens
    
    function setUp() public {
        owner = address(this);
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        
        // Deploy FanToken with initial supply
        token = new FanToken("Fan Token", "FAN", INITIAL_SUPPLY);
    }
    
    // Test constructor and initial supply
    function test_ConstructorMintsInitialSupply() public view {
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
    }
    
    function test_ConstructorSetsNameAndSymbol() public view {
        assertEq(token.name(), "Fan Token");
        assertEq(token.symbol(), "FAN");
    }
    
    function test_ConstructorSetsOwner() public view {
        assertEq(token.owner(), owner);
    }
    
    // Test mint function - owner can mint
    function test_OwnerCanMint() public {
        uint256 mintAmount = 1000 * 10**18;
        uint256 initialBalance = token.balanceOf(user1);
        uint256 initialSupply = token.totalSupply();
        
        token.mint(user1, mintAmount);
        
        assertEq(token.balanceOf(user1), initialBalance + mintAmount);
        assertEq(token.totalSupply(), initialSupply + mintAmount);
    }
    
    // Test mint function - non-owner cannot mint
    function test_NonOwnerCannotMint() public {
        uint256 mintAmount = 1000 * 10**18;
        
        vm.prank(user1);
        vm.expectRevert();
        token.mint(user2, mintAmount);
    }
    
    // Test ERC20 standard functionality
    function test_TransferWorks() public {
        uint256 transferAmount = 100 * 10**18;
        
        token.transfer(user1, transferAmount);
        
        assertEq(token.balanceOf(user1), transferAmount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - transferAmount);
    }
    
    /// Test mint functionality and access control
    /// Validates that only owner can mint tokens
    function testFuzz_Property11_MintFunctionalityAndAccessControl(
        address recipient,
        uint256 mintAmount,
        address nonOwner
    ) public {
        // Assume valid inputs
        vm.assume(recipient != address(0)); // Cannot mint to zero address
        vm.assume(nonOwner != owner); // Ensure nonOwner is actually not the owner
        vm.assume(nonOwner != address(0)); // Valid address for prank
        vm.assume(mintAmount < type(uint256).max / 2); // Prevent overflow in total supply
        
        // Part 1: Owner can successfully mint tokens
        uint256 initialBalance = token.balanceOf(recipient);
        uint256 initialSupply = token.totalSupply();
        
        // Owner mints tokens
        token.mint(recipient, mintAmount);
        
        // Verify balance increased correctly
        assertEq(
            token.balanceOf(recipient),
            initialBalance + mintAmount,
            "Recipient balance should increase by mint amount"
        );
        
        // Verify total supply increased correctly
        assertEq(
            token.totalSupply(),
            initialSupply + mintAmount,
            "Total supply should increase by mint amount"
        );
        
        // Part 2: Non-owner cannot mint tokens
        vm.prank(nonOwner);
        vm.expectRevert();
        token.mint(recipient, mintAmount);
        
        // Verify state unchanged after failed mint attempt
        assertEq(
            token.balanceOf(recipient),
            initialBalance + mintAmount,
            "Balance should remain unchanged after failed mint"
        );
        assertEq(
            token.totalSupply(),
            initialSupply + mintAmount,
            "Total supply should remain unchanged after failed mint"
        );
    }
}
