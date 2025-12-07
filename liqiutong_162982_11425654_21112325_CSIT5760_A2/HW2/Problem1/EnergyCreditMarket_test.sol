// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/EnergyCreditMarket.sol";

contract EnergyCreditMarketTest {
    EnergyCreditMarket market;

    address admin;
    address producer;
    address other;

    /// Runs once before all tests
    function beforeAll() public {
        admin = address(this);          // deployer / admin
        producer = address(0x1);
        other = address(0x2);
    }

    /// Fresh contract before each test
    function beforeEach() public {
        // initial price = 1 wei (just for testing)
        market = new EnergyCreditMarket(1);
    }

    function testInitialState() public {
        Assert.equal(market.admin(), admin, "Admin mismatch");
        Assert.equal(market.pricePerCredit(), uint256(1), "Initial price mismatch");

        Assert.equal(market.totalSupply(), uint256(0), "totalSupply should be 0");
        Assert.equal(market.totalMinted(), uint256(0), "totalMinted should be 0");
        Assert.equal(market.totalSold(), uint256(0), "totalSold should be 0");
        Assert.equal(market.totalRedeemed(), uint256(0), "totalRedeemed should be 0");
    }

    function testRegisterProducerAndMintCredits() public {
        // admin (this contract) registers producer address(this)
        market.registerProducer(address(this));

        Assert.ok(market.isProducer(address(this)), "address(this) should be producer");

        // mint 100 credits as producer
        market.mintCredits(100);

        uint256 bal = market.balances(address(this));
        Assert.equal(bal, uint256(100), "Producer balance mismatch");

        Assert.equal(market.totalSupply(), uint256(100), "totalSupply mismatch");
        Assert.equal(market.totalMinted(), uint256(100), "totalMinted mismatch");
    }

    function testMintCreditsFailsIfNotProducer() public {
        // address(this) has NOT been registered as producer yet
        (bool success, ) = address(market).call(
            abi.encodeWithSignature("mintCredits(uint256)", 50)
        );
        Assert.ok(!success, "mintCredits should fail for non-producer");
    }

    function testTransferCreditsAndRedeem() public {
        // setup: this contract becomes producer and mints credits to itself
        market.registerProducer(address(this));
        market.mintCredits(100);

        // transfer 40 credits to `other`
        market.transferCredits(other, 40);

        uint256 balSender = market.balances(address(this));
        uint256 balOther = market.balances(other);

        Assert.equal(balSender, uint256(60), "Sender balance after transfer mismatch");
        Assert.equal(balOther, uint256(40), "Recipient balance after transfer mismatch");

        // redeem 10 credits from sender
        market.redeemCredits(10);

        uint256 balAfterRedeem = market.balances(address(this));
        Assert.equal(balAfterRedeem, uint256(50), "Balance after redeem mismatch");

        // totalRedeemed should track redeemed amount
        Assert.equal(market.totalRedeemed(), uint256(10), "totalRedeemed mismatch");
    }

    function testBuyCreditsWithIncorrectEthReverts() public {
        // Even without producer setup, we can test the require(msg.value == cost)
        uint256 amount = 10;
        uint256 cost = market.pricePerCredit() * amount;
        Assert.ok(cost > 0, "Cost should be > 0 in this test");

        // Call buyCredits with wrong msg.value (here 0), it should revert
        (bool success, ) = address(market).call(
            abi.encodeWithSignature("buyCredits(uint256)", amount)
        );
        Assert.ok(!success, "buyCredits with incorrect ETH should fail");
    }

    function testGetMarketSummary() public {
        // basic sanity check of summary output
        uint256 price;
        uint256 supply;
        uint256 redeemed;

        (price, supply, redeemed) = market.getMarketSummary();

        Assert.equal(price, market.pricePerCredit(), "Summary price mismatch");
        Assert.equal(supply, market.totalSupply(), "Summary supply mismatch");
        Assert.equal(redeemed, market.totalRedeemed(), "Summary redeemed mismatch");
    }

    function testWithdrawZeroAmountSucceeds() public {
        // Only admin can withdraw; admin is address(this)
        // With zero amount, the require(amount <= balance) always passes,
        // and no real ETH moves, but we still exercise the function path.
        market.withdraw(payable(address(0x1234)), 0);
        Assert.ok(true, "withdraw with zero amount executed");
    }

    // allow this contract to receive ETH if ever needed
    receive() external payable {}
}