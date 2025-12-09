// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "contracts/Q4/MultiSigEscrow.sol";

contract MultiSigEscrowTest {

    MultiSigEscrow escrow;

    address buyer = address(this);
    address seller = address(0x9999);

    address[] signers;

    /// runs before each test
    function beforeEach() public {
        // reset array (Remix keeps storage)
        delete signers;

        signers.push(address(0x1111));
        signers.push(address(0x2222));
        signers.push(address(0x3333));

        // constructor success path
        escrow = new MultiSigEscrow(buyer, seller, signers, 2);
    }

    /// --------------------------------------------------------
    /// constructor + getSigners
    /// --------------------------------------------------------
    function testConstructorAndSigners() public {
        Assert.equal(escrow.buyer(), buyer, "Buyer should be test contract");
        Assert.equal(escrow.seller(), seller, "Seller incorrect");

        address[] memory s = escrow.getSigners();
        Assert.equal(s.length, 3, "Signer length should be 3");
        Assert.equal(s[0], address(0x1111), "First signer mismatch");
    }

    /// --------------------------------------------------------
    /// deposit(): require msg.value > 0  (revert path)
    /// --------------------------------------------------------
    function testDepositRevertsWithoutValue() public {
        // low-level call without value -> msg.value == 0, should revert
        (bool ok, ) = address(escrow).call(
            abi.encodeWithSignature("deposit()")
        );
        Assert.ok(!ok, "deposit() must revert without value");
    }

    /// --------------------------------------------------------
    /// voteRelease(): requires FUNDED (revert path)
    /// --------------------------------------------------------
    function testVoteReleaseRevertsWhenNotFunded() public {
        // state is AWAITING_PAYMENT, not FUNDED -> should revert
        (bool ok, ) = address(escrow).call(
            abi.encodeWithSignature("voteRelease()")
        );
        Assert.ok(!ok, "voteRelease() must revert when not funded");
    }

    /// --------------------------------------------------------
    /// voteRefund(): requires FUNDED (revert path)
    /// --------------------------------------------------------
    function testVoteRefundRevertsWhenNotFunded() public {
        (bool ok, ) = address(escrow).call(
            abi.encodeWithSignature("voteRefund()")
        );
        Assert.ok(!ok, "voteRefund() must revert when not funded");
    }
}
