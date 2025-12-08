// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {FanToken} from "../src/FanToken.sol";

contract FanTokenTest is Test {
    FanToken public fanToken;
    address public owner = address(0xA);
    address public minter = address(0xB);
    address public burner = address(0xC);
    address public user1 = address(0x1);
    address public user2 = address(0x2);

    uint256 public constant INITIAL_SUPPLY = 1000000 * 10 ** 18; // 1 million tokens
    uint256 public constant MINT_AMOUNT = 1000 * 10 ** 18; // 1000 tokens
    uint256 public constant BURN_AMOUNT = 100 * 10 ** 18; // 100 tokens

    function setUp() public {
        vm.startPrank(owner);
        fanToken = new FanToken(INITIAL_SUPPLY);

        // Grant additional roles
        fanToken.grantRole(fanToken.MINTER_ROLE(), minter);
        fanToken.grantRole(fanToken.BURNER_ROLE(), burner);

        // Transfer some tokens to users for testing
        fanToken.transfer(user1, MINT_AMOUNT);
        fanToken.transfer(user2, MINT_AMOUNT);
        vm.stopPrank();
    }

    function test_constructor_initialization() public view {
        assertEq(fanToken.name(), "Fan Token");
        assertEq(fanToken.symbol(), "FAN");
        assertEq(fanToken.balanceOf(owner), INITIAL_SUPPLY - 2 * MINT_AMOUNT);
        assertEq(fanToken.totalSupply(), INITIAL_SUPPLY);
        assertTrue(fanToken.hasRole(fanToken.DEFAULT_ADMIN_ROLE(), owner));
        assertTrue(fanToken.hasRole(fanToken.MINTER_ROLE(), owner));
        assertTrue(fanToken.hasRole(fanToken.BURNER_ROLE(), owner));
    }

    function test_mint_success() public {
        uint256 initialBalance = fanToken.balanceOf(user1);
        uint256 initialSupply = fanToken.totalSupply();

        vm.startPrank(minter);
        fanToken.mint(user1, MINT_AMOUNT);
        vm.stopPrank();

        assertEq(fanToken.balanceOf(user1), initialBalance + MINT_AMOUNT);
        assertEq(fanToken.totalSupply(), initialSupply + MINT_AMOUNT);
    }

    function test_mint_unauthorized() public {
        vm.startPrank(user1);
        vm.expectRevert();
        fanToken.mint(user2, MINT_AMOUNT);
        vm.stopPrank();
    }

    function test_mint_to_zero_address() public {
        vm.startPrank(minter);
        vm.expectRevert("Cannot mint to zero address");
        fanToken.mint(address(0), MINT_AMOUNT);
        vm.stopPrank();
    }

    function test_burn_success() public {
        uint256 initialBalance = fanToken.balanceOf(user1);
        uint256 initialSupply = fanToken.totalSupply();

        vm.startPrank(burner);
        fanToken.burn(user1, BURN_AMOUNT);
        vm.stopPrank();

        assertEq(fanToken.balanceOf(user1), initialBalance - BURN_AMOUNT);
        assertEq(fanToken.totalSupply(), initialSupply - BURN_AMOUNT);
    }

    function test_burn_unauthorized() public {
        vm.startPrank(user1);
        vm.expectRevert();
        fanToken.burn(user2, BURN_AMOUNT);
        vm.stopPrank();
    }

    function test_burn_insufficient_balance() public {
        vm.startPrank(burner);
        vm.expectRevert("Insufficient balance to burn");
        fanToken.burn(user1, MINT_AMOUNT * 10); // More than balance
        vm.stopPrank();
    }

    function test_burn_from_zero_address() public {
        vm.startPrank(burner);
        vm.expectRevert("Cannot burn from zero address");
        fanToken.burn(address(0), BURN_AMOUNT);
        vm.stopPrank();
    }

    function test_standard_erc20_functions() public {
        // Test basic ERC20 functionality
        address recipient = address(0x999);
        uint256 initialBalance = fanToken.balanceOf(recipient);

        vm.startPrank(user1);
        bool success = fanToken.transfer(recipient, BURN_AMOUNT);
        vm.stopPrank();

        assertTrue(success);
        assertEq(fanToken.balanceOf(user1), MINT_AMOUNT - BURN_AMOUNT);
        assertEq(fanToken.balanceOf(recipient), initialBalance + BURN_AMOUNT);

        // Test approval and transferFrom
        vm.startPrank(user2);
        fanToken.approve(recipient, BURN_AMOUNT);
        vm.startPrank(recipient);
        fanToken.transferFrom(user2, recipient, BURN_AMOUNT);
        vm.stopPrank();
        vm.stopPrank();

        assertEq(fanToken.balanceOf(user2), MINT_AMOUNT - BURN_AMOUNT);
        assertEq(fanToken.balanceOf(recipient), initialBalance + 2 * BURN_AMOUNT);
    }

    function test_erc20_approval() public {
        vm.startPrank(user1);
        fanToken.approve(user2, MINT_AMOUNT);
        assertEq(fanToken.allowance(user1, user2), MINT_AMOUNT);
        vm.stopPrank();
    }

    function test_supportsInterface() public view {
        assertTrue(fanToken.supportsInterface(0x01ffc9a7)); // ERC165
        assertTrue(fanToken.supportsInterface(0x7965db0b)); // AccessControl
    }
}
