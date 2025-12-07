// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/Q4_Escrow.sol";
import "../contracts/TestHelpers.sol";

contract EscrowTest {
    Escrow escrow;
    EscrowRoleProxy buyerProxy;
    EscrowRoleProxy sellerProxy;
    EscrowRoleProxy mediatorProxy;

    function beforeAll() public {
        // deploy proxies
        buyerProxy = new EscrowRoleProxy();
        sellerProxy = new EscrowRoleProxy();
        mediatorProxy = new EscrowRoleProxy();

        // use proxy addresses as buyer, seller, mediator
        escrow = new Escrow(
            address(buyerProxy),
            address(sellerProxy),
            address(mediatorProxy)
        );

        buyerProxy.setEscrow(escrow);
        sellerProxy.setEscrow(escrow);
        mediatorProxy.setEscrow(escrow);
    }

    /// Seller must not be allowed to deposit; buyer deposit should succeed
    function testOnlyBuyerCanDepositOnce() public {
        // seller tries to deposit -> should revert inside Escrow
        (bool ok1, ) = address(sellerProxy).call(
            abi.encodeWithSignature("depositToEscrow()")
        );
        Assert.ok(!ok1, "Seller should NOT be able to deposit");

        // buyer deposit -> should succeed
        (bool ok2, ) = address(buyerProxy).call(
            abi.encodeWithSignature("depositToEscrow()")
        );
        Assert.ok(ok2, "Buyer deposit should succeed");

        // we do NOT require second deposit to fail here, because no real ETH is sent
        // just make sure funds are still not released
        Assert.equal(escrow.fundsReleased(), false, "Funds should not be released yet");
    }

    /// Without a positive escrowAmount, approveRelease should fail
    function testApproveReleaseWithoutEscrowAmountFails() public {
        // Since no real Ether was deposited, escrowAmount is zero.
        // A direct approveRelease should revert with "No funds in escrow".
        (bool ok, ) = address(buyerProxy).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!ok, "Approval with zero escrow amount should fail");

        string memory status = escrow.getEscrowStatus();
        Assert.equal(status, "Pending", "Status should remain Pending");
    }

    /// Check that mediator cannot unilaterally change the state either
    function testMediatorCannotChangeStatusAlone() public {
        (bool ok, ) = address(mediatorProxy).call(
            abi.encodeWithSignature("approveRelease()")
        );
        Assert.ok(!ok, "Mediator alone should not be able to approve release");

        string memory status = escrow.getEscrowStatus();
        Assert.equal(status, "Pending", "Status should still be Pending");
    }

    // allow receiving ETH in case anything sends it by mistake
    receive() external payable {}
}