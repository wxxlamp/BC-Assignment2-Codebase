pragma solidity ^0.8.26;
import "remix_tests.sol";
import "remix_accounts.sol";
import "../SupplyChain.sol";

contract testSuite is SupplyChainTracker {
    constructor()
        SupplyChainTracker(
            TestsAccounts.getAccount(0),
            TestsAccounts.getAccount(1),
            TestsAccounts.getAccount(2)
        )
    {}
    //fail:as the sender does not has right to access the contract
    function checkunauthorized() public {
        try this.updateStatus("Delivered") {} catch Error(
            string memory reason
        ) {
            Assert.ok(
                false,
                string(abi.encodePacked("Transaction reverted: ", reason))
            );
        } catch {
            Assert.ok(false, "Transaction reverted without error message");
        }
    }

    //pass
    /// #sender: account-2
    function check3token() public {
        // 1) Ensure sender is the expected role (retailer)
        Assert.equal(msg.sender, retailer, "Sender should be retailer");

        // 2) Call internally so msg.sender stays == account-2
        updateStatus("Delivered");

        // 3) Verify status
        Assert.equal(
            keccak256(bytes(currentStatus)),
            keccak256(bytes("Delivered")),
            "Status should be Delivered"
        );

        // 4) Verify history length
        string[] memory history = getHistory();
        Assert.equal(history.length, uint(2), "History should have 2 records");

        // 5) Verify reward balances
        Assert.equal(
            balanceOf[msg.sender],
            3,
            "Retailer should receive 3 tokens"
        );
        Assert.equal(
            balanceOf[address(this)],
            totalSupply - 3,
            "Contract balance should decrease by 3 tokens"
        );
    }
    //pass

    function checkgetrewardbalance() public {
        Assert.equal(
            getRewardBalance(TestsAccounts.getAccount(2)),
            3,
            "The sender should receive 3 tokens"
        );
    }
    //pass

    function checkgetHistory() public {
        // expected history
        string[] memory expected = new string[](2);
        expected[0] = "Packaged";
        expected[1] = "Delivered";

        // actual history from the contract under test
        string[] memory actual = getHistory();

        // first check same length
        Assert.equal(actual.length, expected.length, "History length mismatch");

        // then compare each element
        for (uint i = 0; i < expected.length; i++) {
            Assert.equal(actual[i], expected[i], "History element mismatch");
        }
    }
    //pass

    /// #sender: account-0
    function checkTransferSuccess() public {
        // 1) Choose a recipient and amount
        address recipient = TestsAccounts.getAccount(3);
        uint256 amount = 10 * 10 ** 18;

        // 2) Record initial balances
        uint256 contractBefore = balanceOf[address(this)];
        uint256 recipientBefore = balanceOf[recipient];

        // 3) Call the external transfer function
        bool ok = this.transfer(recipient, amount);

        // 4) Check return value
        Assert.ok(ok, "transfer should return true");

        // 5) Check balances updated correctly
        Assert.equal(
            balanceOf[address(this)],
            contractBefore - amount,
            "Contract balance should decrease by amount"
        );
        Assert.equal(
            balanceOf[recipient],
            recipientBefore + amount,
            "Recipient balance should increase by amount"
        );
    }
    //pass

    function checkApproveAndTransferFrom() public {
        // 1) Set an allowance where the contract allows itself to spend its own tokens
        uint256 approveAmount = 100 * 10 ** 18;
        bool okApprove = this.approve(address(this), approveAmount);
        Assert.ok(okApprove, "approve should return true");

        // 2) Record initial balances and allowance
        uint256 contractBefore = balanceOf[address(this)];
        address recipient = TestsAccounts.getAccount(4);
        uint256 transferAmount = 50 * 10 ** 18;
        uint256 allowanceBefore = allowance[address(this)][address(this)];

        // 3) Use transferFrom to move tokens from the contract to the recipient
        bool okTransferFrom = this.transferFrom(
            address(this),
            recipient,
            transferAmount
        );
        Assert.ok(okTransferFrom, "transferFrom should return true");

        // 4) Check balances updated correctly
        Assert.equal(
            balanceOf[address(this)],
            contractBefore - transferAmount,
            "Contract balance should decrease by transferAmount"
        );
        Assert.equal(
            balanceOf[recipient],
            transferAmount,
            "Recipient should receive transferAmount"
        );

        // 5) Check allowance was reduced
        Assert.equal(
            allowance[address(this)][address(this)],
            allowanceBefore - transferAmount,
            "Allowance should decrease by transferAmount"
        );
    }
}
