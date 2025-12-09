// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/ThreePartyEscrow.sol";

contract ThreePartyEscrowTest is Test {
    
    ThreePartyEscrow escrow;

    address buyer = address(this);
    address seller = address(0x2);
    address mediator = address(0x3);
    address stranger = address(0x99);

    function setUp() public {
        vm.deal(buyer, 100 ether);
    }

    // --- 1. Basic Initialization Tests ---
    function testInitialization() public {
        escrow = new ThreePartyEscrow(buyer, seller, mediator);
        
        assertEq(escrow.buyer(), buyer, "Buyer set correctly");
        assertEq(keccak256(bytes(escrow.getEscrowStatus())), keccak256(bytes("Pending")), "Status mismatch");
    }

    // --- 2. Deposit Logic Tests ---
    function testDeposit() public {
        escrow = new ThreePartyEscrow(buyer, seller, mediator);

        escrow.deposit{value: 1 ether}();
        
        assertEq(address(escrow).balance, 1 ether, "Balance mismatch");
        assertEq(keccak256(bytes(escrow.getEscrowStatus())), keccak256(bytes("Pending")), "Status mismatch");
    }

    function testDoubleDepositRevert() public {
        escrow = new ThreePartyEscrow(buyer, seller, mediator);
        escrow.deposit{value: 1 ether}();

        vm.expectRevert("ThreePartyEscrow: already deposited");
        escrow.deposit{value: 1 ether}();
    }

    // --- 3. Authorization Tests ---
    function testUnauthorizedAction() public {
        escrow = new ThreePartyEscrow(buyer, seller, mediator);

        vm.prank(stranger);

        vm.expectRevert(); 
        escrow.approveRelease();
    }

    // --- 4. Release Flow Tests ---
    function testReleaseFlow() public {
        escrow = new ThreePartyEscrow(buyer, seller, mediator);
        escrow.deposit{value: 1 ether}();

        escrow.approveRelease();
        vm.expectRevert("ThreePartyEscrow: already approved release");
        escrow.approveRelease();

        vm.expectRevert("ThreePartyEscrow: insufficient release approvals");
        escrow.finalizeRelease();

        vm.prank(mediator); 
        escrow.approveRelease();
        
        assertEq(keccak256(bytes(escrow.getEscrowStatus())), keccak256(bytes("Approved for Release")), "Status mismatch");
        escrow.finalizeRelease();
        assertEq(keccak256(bytes(escrow.getEscrowStatus())), keccak256(bytes("Funds Released")), "Status mismatch");
    }


    // --- 5. Mixed Votes Safeguard (Core Vulnerability Check) ---
    function testMixedVotesSafeguard() public {
        escrow = new ThreePartyEscrow(buyer, seller, mediator);
        escrow.deposit{value: 1 ether}();

        escrow.approveRefund();
        
        vm.prank(mediator);
        escrow.approveRelease();

        vm.expectRevert("ThreePartyEscrow: insufficient release approvals");
        escrow.finalizeRelease();
    }
}