pragma solidity >=0.4.22 <0.9.0;

// This import is automatically injected by Remix
import "remix_tests.sol";

// This import is required to use custom transaction context
// Although it may fail compilation in 'Solidity Compiler' plugin
// But it will work fine in 'Solidity Unit Testing' plugin
import "remix_accounts.sol";
import "../Escrow.sol";

// File name has to end with '_test.sol', this file can contain more than one testSuite contracts
contract testSuite4 is multi_escrow {
    constructor()
        multi_escrow(
            TestsAccounts.getAccount(0),
            TestsAccounts.getAccount(1),
            TestsAccounts.getAccount(2)
        )
    {}
    //fail: since the test account is not in the escrow
    /// #sender: account-5
    /// #value: 100
    function checkauthorized() public {
        deposit();
        Assert.ok(true, "This test case should be fail");
    }
    //pass
    /// #sender: account-0
    /// #value: 100
    function checkdeposit() public payable {
        deposit();
    }
    //pass
    function testCheckEscrowStatus() public {
        string memory status = this.getEscrowStatus();
        Assert.equal(status, "Pending", "Escrow status should be Pending");
    }
    //pass
    /// #sender: account-0
    function checkapprovalrelease() public {
        approveRelease();
        Assert.equal(
            approvallist[TestsAccounts.getAccount(0)],
            true,
            "The approval list should be true"
        );
    }
    //pass
    /// #sender: account-1
    function checkapprovalreleaseac1() public {
        approveRelease();
        Assert.equal(
            approvallist[TestsAccounts.getAccount(0)],
            true,
            "The approval list should be true"
        );
    }
    //pass
    function checkfinalizeRelease() public {
        uint256 bal = TestsAccounts.getAccount(0).balance - 100;
        finalizeRelease();
        string memory status = this.getEscrowStatus();
        Assert.equal(
            status,
            "Funds Released",
            "Escrow status should be Pending"
        );
        Assert.equal(
            bal + 100,
            TestsAccounts.getAccount(0).balance,
            "The balance should be increased 100"
        );
    }
}
