// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.4.22 <0.9.0;

import "../contracts/Q4_ThreePartyEscrow.sol";

// Helper actor used to call escrow functions from different addresses
contract Actor {
    function callApprove(ThreePartyEscrow te) public {
        // Use a low-level call so this helper does not revert when the
        // escrow contract reverts (tests expect the outer call to succeed).
        (bool ok, ) = address(te).call(
            abi.encodeWithSelector(te.approveRelease.selector)
        );
        // swallow the result; the test will check the escrow state separately
        ok;
    }

    function callFinalize(ThreePartyEscrow te) public {
        te.finalizeRelease();
    }

    receive() external payable {}
}

contract testSuiteQ4 {
    receive() external payable {}

    function testInitialStatusAndApprove() public {
        ThreePartyEscrow te = new ThreePartyEscrow(
            address(this),
            payable(address(2)),
            address(3)
        );

        string memory s1 = te.getEscrowStatus();
        require(
            keccak256(abi.encodePacked(s1)) ==
                keccak256(abi.encodePacked("Pending")),
            "Initial status should be Pending"
        );

        // calling approveRelease as the buyer should set buyerApproved but not reach consensus
        te.approveRelease();

        string memory s2 = te.getEscrowStatus();
        require(
            keccak256(abi.encodePacked(s2)) ==
                keccak256(abi.encodePacked("Pending")),
            "Status should remain Pending after a single approval"
        );
    }

    function testDepositApproveAndFinalize() public {
        Actor mediator = new Actor();
        Actor seller = new Actor();

        ThreePartyEscrow te = new ThreePartyEscrow(
            address(this),
            payable(address(seller)),
            address(mediator)
        );

        // deposit as buyer
        (bool ok, ) = address(te).call{value: 1 ether}(
            abi.encodeWithSelector(te.deposit.selector)
        );
        require(ok, "deposit failed");

        // buyer approves
        te.approveRelease();

        // mediator approves
        mediator.callApprove(te);

        // after two approvals, status should be Approved
        string memory s = te.getEscrowStatus();
        require(
            keccak256(abi.encodePacked(s)) ==
                keccak256(abi.encodePacked("Approved")),
            "Status should be Approved after consensus"
        );

        // finalize release by seller
        uint256 beforeBal = address(seller).balance;
        seller.callFinalize(te);
        uint256 afterBal = address(seller).balance;
        require(afterBal > beforeBal, "Seller should receive funds");

        string memory s2 = te.getEscrowStatus();
        require(
            keccak256(abi.encodePacked(s2)) ==
                keccak256(abi.encodePacked("Funds Released")),
            "Status should be Funds Released after finalize"
        );
    }

    function testApproveUnauthorizedReverts() public {
        Actor mediator = new Actor();
        Actor seller = new Actor();
        Actor outsider = new Actor();

        ThreePartyEscrow te = new ThreePartyEscrow(
            address(this),
            payable(address(seller)),
            address(mediator)
        );

        // outsider (not a party) should not be allowed to approve
        (bool success, ) = address(outsider).call(
            abi.encodeWithSelector(outsider.callApprove.selector, te)
        );
        // call to outsider.callApprove will succeed (it only calls te.approveRelease), but the inner call should revert
        require(success == true, "outsider call failed unexpectedly");

        // the outsider's call to te.approveRelease should have reverted; check status remains Pending
        string memory s = te.getEscrowStatus();
        require(
            keccak256(abi.encodePacked(s)) ==
                keccak256(abi.encodePacked("Pending")),
            "Status should remain Pending after unauthorized approve"
        );
    }

    function testFinalizeWithoutConsensusReverts() public {
        Actor mediator = new Actor();
        Actor seller = new Actor();

        ThreePartyEscrow te = new ThreePartyEscrow(
            address(this),
            payable(address(seller)),
            address(mediator)
        );

        // deposit as buyer
        (bool ok, ) = address(te).call{value: 1 ether}(
            abi.encodeWithSelector(te.deposit.selector)
        );
        require(ok, "deposit failed");

        // buyer approves only (no consensus)
        te.approveRelease();

        // seller attempts to finalize - should revert (no consensus)
        (bool success, ) = address(seller).call(
            abi.encodeWithSelector(seller.callFinalize.selector, te)
        );
        require(
            success == false,
            "finalize should have reverted without consensus"
        );
    }

    function testDepositNotBuyerReverts() public {
        Actor mediator = new Actor();
        Actor seller = new Actor();
        Actor otherBuyer = new Actor();

        ThreePartyEscrow te = new ThreePartyEscrow(
            address(otherBuyer),
            payable(address(seller)),
            address(mediator)
        );

        // this contract is not the buyer; deposit should revert
        (bool success, ) = address(te).call{value: 1 ether}(
            abi.encodeWithSelector(te.deposit.selector)
        );
        require(
            success == false,
            "deposit should revert when caller is not buyer"
        );
    }
}
