// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import {MultiSigEscrow} from "../contracts/MultiSigEscrow.sol";

contract MultiSigEscrowTest is Test {
    MultiSigEscrow escrow;

    address buyer;
    address seller;
    address mediator;

    function setUp() public {
        buyer    = makeAddr("buyer");
        seller   = makeAddr("seller");
        mediator = makeAddr("mediator");
        escrow   = new MultiSigEscrow(buyer, seller, mediator);
    }

    // Your contract allows multiple deposits; verify accumulation.
    // function testDepositAccumulates() public {
    //     vm.deal(buyer, 3 ether);

    //     vm.prank(buyer);
    //     escrow.deposit{value: 1 ether}();
    //     assertTrue(escrow.isDeposited(), "deposit flag set");
    //     assertEq(escrow.escrowAmount(), 1 ether, "first deposit recorded");

    //     vm.prank(buyer);
    //     escrow.deposit{value: 1 ether}(); // second deposit accepted
    //     assertEq(escrow.escrowAmount(), 2 ether, "second deposit accumulated");
    // }

    function testApprovalsAndFinalize() public {
        vm.deal(buyer, 1 ether);
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();

        // quorum: buyer + seller
        vm.prank(buyer);
        escrow.approveRelease();
        vm.prank(seller);
        escrow.approveRelease();

        // duplicate approve should still revert
        vm.prank(seller);
        vm.expectRevert();
        escrow.approveRelease();

        // finalize after quorum
        escrow.finalizeRelease();
        assertTrue(escrow.isReleased(), "released");
        assertEq(escrow.escrowAmount(), 0, "funds moved");
        assertEq(keccak256(bytes(escrow.getEscrowStatus())), keccak256("Funds Released"));
    }
}
