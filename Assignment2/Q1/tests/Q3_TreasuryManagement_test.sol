// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Remix unit testing framework
import "remix_tests.sol";
import "remix_accounts.sol";

import "../Q3_TreasuryManagement.sol";
import "../MockERC20.sol";

contract TreasuryManagementTest {
    TreasuryManagement treasury;
    MockERC20 token;
    address recipient;

    /// Executed once before all tests
    function beforeAll() public {
        recipient = TestsAccounts.getAccount(1);

        token = new MockERC20();
        // Mint 100 tokens to this test contract
        token.mint(address(this), 100 ether);

        // Deploy TreasuryManagement; constructor uses current balance as votingPower
        treasury = new TreasuryManagement(address(token));
    }

    /// ====== Constructor & Base State ======

    function testConstructorAndVotingPower() public {
        // Check token address
        Assert.equal(
            address(treasury.token()),
            address(token),
            "Token address mismatch"
        );

        // votingPower at construction should equal balanceOf(this)
        uint256 vp = treasury.votingPower(address(this));
        Assert.equal(vp, 100 ether, "Deployer voting power mismatch");

        uint256 totalVP = treasury.totalVotingPower();
        Assert.equal(totalVP, 100 ether, "totalVotingPower mismatch");
    }

    function testConstructorZeroTokenShouldRevert() public {
        // Using this. for external calls allows try/catch to catch revert
        try new TreasuryManagement(address(0)) {
            Assert.ok(false, "Should revert when token address is zero");
        } catch Error(string memory reason) {
            Assert.equal(
                reason,
                "Token address must not be zero",
                "Revert reason mismatch"
            );
        } catch (bytes memory) {
            Assert.ok(false, "Unexpected low-level error");
        }
    }

    /// ====== Unit Test: proposeTransfer ======

    function testProposeAndGetProposal() public {
        uint256 id = treasury.proposeTransfer(
            recipient,
            1 ether,
            "Pay recipient"
        );

        Assert.equal(id, uint256(0), "First proposal id should be 0");

        (
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) = treasury.getProposal(id);

        Assert.equal(to, recipient, "Recipient mismatch");
        Assert.equal(amount, 1 ether, "Amount mismatch");
        Assert.equal(description, "Pay recipient", "Description mismatch");
        Assert.equal(yesVotes, uint256(0), "yesVotes should be 0");
        Assert.equal(noVotes, uint256(0), "noVotes should be 0");
        Assert.equal(executed, false, "Should not be executed yet");
    }

    function testProposeZeroAmountShouldRevert() public {
        try treasury.proposeTransfer(recipient, 0, "Invalid") {
            Assert.ok(false, "Should revert on zero transfer amount");
        } catch Error(string memory reason) {
            Assert.equal(
                reason,
                "Invalid transfer amount",
                "Revert reason mismatch"
            );
        } catch (bytes memory) {
            Assert.ok(false, "Unexpected low-level error");
        }
    }

    /// ====== Unit Test: vote ======

    function testVoteInvalidProposalIdShouldRevert() public {
        // Only proposal id=0 exists now; vote(1) should be invalid
        try treasury.vote(1, true) {
            Assert.ok(false, "Should revert for invalid proposal ID");
        } catch Error(string memory reason) {
            Assert.equal(
                reason,
                "Invalid proposal ID",
                "Revert reason mismatch"
            );
        } catch (bytes memory) {
            Assert.ok(false, "Unexpected low-level error");
        }
    }

    function testVoteYesAndDoubleVoteRevert() public {
        // First YES vote for proposal id=0
        treasury.vote(0, true);

        (
            ,
            ,
            ,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) = treasury.getProposal(0);

        // Current token.balanceOf(this) = 100 ether → vote weight = 100
        Assert.equal(yesVotes, 100 ether, "yesVotes should equal 100");
        Assert.equal(noVotes, uint256(0), "noVotes should be 0");
        Assert.equal(executed, false, "Not executed yet");

        // Second vote should revert with "Already Voted"
        try treasury.vote(0, true) {
            Assert.ok(false, "Second vote should revert");
        } catch Error(string memory reason) {
            Assert.equal(
                reason,
                "Already Voted",
                "Revert reason mismatch for Already Voted"
            );
        } catch (bytes memory) {
            Assert.ok(false, "Unexpected low-level error");
        }
    }

    /// ====== Integration Test: Deposit + Propose + Vote + Execute ======
    /// This function needs to receive 3 ETH
    /// In Remix Solidity Unit Testing, add:
    /// #value: 3000000000000000000
    function testIntegrationProposeVoteExecute() public payable {
        // Create a fresh token/treasury to avoid interference from earlier tests
        MockERC20 t = new MockERC20();
        t.mint(address(this), 100 ether);
        TreasuryManagement tm = new TreasuryManagement(address(t));

        address rec = TestsAccounts.getAccount(2);
        uint256 beforeBal = rec.balance;

        // 1) Proposal
        uint256 id = tm.proposeTransfer(rec, 1 ether, "Integration");

        // 2) Send ETH to treasury (via receive())
        // msg.value received by this test function is forwarded to tm
        (bool ok, ) = address(tm).call{value: 3 ether}("");
        Assert.ok(ok, "Send ETH to treasury failed");
        Assert.equal(address(tm).balance, 3 ether, "Treasury balance should be 3 ether");

        // 3) Vote YES (yesVotes = 100, totalVotingPower = 100)
        tm.vote(id, true);

        (
            ,
            uint256 amount,
            ,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) = tm.getProposal(id);

        Assert.equal(amount, 1 ether, "Amount mismatch");
        Assert.equal(yesVotes, 100 ether, "yesVotes mismatch");
        Assert.equal(noVotes, uint256(0), "noVotes should be 0");
        Assert.equal(executed, false, "Should not executed yet");

        // 4) Execute transfer
        tm.executeTransfer(id);

        // 5) Verify recipient balance, treasury balance, and proposal status
        Assert.equal(
            rec.balance,
            beforeBal + 1 ether,
            "Recipient should receive 1 ether"
        );
        Assert.equal(
            address(tm).balance,
            2 ether,
            "Treasury should have 2 ether left (3 - 1)"
        );

        (, , , yesVotes, noVotes, executed) = tm.getProposal(id);
        Assert.equal(executed, true, "Proposal should be executed");
        Assert.equal(yesVotes, 100 ether, "yesVotes unchanged after execute");
        Assert.equal(noVotes, uint256(0), "noVotes unchanged after execute");
    }
}
