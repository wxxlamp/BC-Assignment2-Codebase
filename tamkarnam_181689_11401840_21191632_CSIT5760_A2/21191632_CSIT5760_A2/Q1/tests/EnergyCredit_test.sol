pragma solidity ^0.8.26;
import "remix_tests.sol";
import "remix_accounts.sol";
import "../Energy Credit.sol";

contract testSuite2 is EnergyCredit {
    constructor() EnergyCredit(10) {
        // Make this test contract the owner
        _transferOwnership(address(this));
        // or, if only public:
        // transferOwnership(address(this));
    }
    //fail:as the producer cannot be the owner of the contract
    function testownerproducer()public{
        registerProducer(address(this));
        Assert.ok(false,"the test case should be fail");
    }

    // PASS: Tests the initial total supply
    function testgettotalsupply() public {
        Assert.equal(
            1000 * 10 ** 18,
            this.totalSupply(),
            "totalSupply should match initial value"
        );
    }

    // PASS: Registers a producer and verifies
    function testRegisterProducer() public {
        address producer = TestsAccounts.getAccount(0);
        this.registerProducer(producer);
        Assert.ok(isProducer(producer), "producer should be registered");
    }

    // PASS: Verifies the deployer is not automatically a producer
    function testIsProducerDeployer() public {
        bool expected = false;
        bool actual = isProducer(address(this));
        Assert.equal(actual, expected, "The deployer should not be producer");
    }

    //PASS
    /// #sender: account-0
    function testmintcredit() public {
        address producer = TestsAccounts.getAccount(1);
        this.registerProducer(producer); // Registers account-1, not account-0
        mintCredits(100); // Called by account-0 who is not a producer
        Assert.equal(
            100,
            this.balanceOf(TestsAccounts.getAccount(1)),
            "Producer should have 100 credits after minting"
        );
    }
    //PASS

    /// #sender: account-0
    function testredeemcredit() public {
        redeemCredits(100);
        Assert.equal(
            100,
            this.balanceOf(TestsAccounts.getAccount(0)),
            "Producer should have 100 credits after redeem"
        );
        Assert.equal(
            100,
            redeemCounter,
            "redeemCounter should be 100 after redeem"
        );
    }
    //PASS

    /// #sender: account-2
    /// #value: 500
    function testbuycredit() public payable {
        buyCredits(TestsAccounts.getAccount(0), 50);
        Assert.equal(
            50,
            this.balanceOf(TestsAccounts.getAccount(2)),
            "The balance of account 2 should be 200 after buy credits"
        );
    }
    //PASS
    /// #sender: account-2
    function testtransfercredit() public payable {
        transferCredits(TestsAccounts.getAccount(3), 50);
        Assert.equal(
            50,
            this.balanceOf(TestsAccounts.getAccount(3)),
            "The balance of account 2 should be 200 after buy credits"
        );
    }

    // PASS: Retrieves market summary with expected values
    function testGetMarketSummary() public {
        (uint256 price, uint256 totalSupply, uint256 totalRedeemed) = this
            .getMarketSummary();
        Assert.equal(price, 10, "price should match expected value");
        Assert.equal(
            totalRedeemed,
            100, // FAIL: totalRedeemed is likely 0 since previous redeem failed
            "totalRedeemed should match expected value"
        );
    }

    // PASS: Tests the approve function
    function testapprove() public {
        bool okApprove = this.approve(TestsAccounts.getAccount(3), 10);
        Assert.ok(okApprove, "The approve should be succeed");
    }

    //PASS
    function testtransferCreditsFrom() public {
        this.transferCreditsFrom(
            TestsAccounts.getAccount(3),
            TestsAccounts.getAccount(2),
            5
        );
        Assert.equal(
            this.balanceOf(TestsAccounts.getAccount(3)),
            45,
            "3 balance should match expected value"
        );
        Assert.equal(
            this.balanceOf(TestsAccounts.getAccount(2)),
            5,
            "2 balance should match expected value"
        );
    }
}
