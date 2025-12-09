// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol"; // this import is automatically injected by Remix
import "remix_accounts.sol";
import "../Q2_EnergyCreditTrade.sol";


/// @notice Used to create a target address that will reject Ether during withdraw
contract RejectEther {
    receive() external payable {
        revert("no ether");
    }
}

/// @notice Test contract inheriting EnergyCreditTrade
/// Note: The constructor sets admin to this test contract itself
contract EnergyCreditTradeTest is EnergyCreditTrade {
    address acc0;
    address acc1;
    address acc2;

    constructor() EnergyCreditTrade(1 ether) {
        admin = address(this);
    }

    function beforeAll() public {
        acc0 = TestsAccounts.getAccount(0);
        acc1 = TestsAccounts.getAccount(1);
        acc2 = TestsAccounts.getAccount(2);
    }

    /// ============ Unit Test: constructor & getMarketSummary ============
    function testConstructorAndSummary() public {
        Assert.equal(admin, address(this), "admin should be this test contract");
        Assert.equal(priceWei, 1 ether, "initial price should be 1 ether");
        Assert.equal(totalSupply, 0, "initial totalSupply should be 0");
        Assert.equal(totalRedeemed, 0, "initial totalRedeemed should be 0");

        (uint256 p, uint256 s, uint256 r) = this.getMarketSummary();
        Assert.equal(p, priceWei, "summary price mismatch");
        Assert.equal(s, totalSupply, "summary supply mismatch");
        Assert.equal(r, totalRedeemed, "summary redeemed mismatch");
    }

    function testRegisterProducerAndMintSuccess() public {
        // admin == address(this), so registration can proceed directly
        this.registerProducer(acc1);
        Assert.equal(isProducer[acc1], true, "producer should be registered");

        // Also make this test contract a producer to allow minting later
        isProducer[address(this)] = true;
        uint256 oldSupply = totalSupply;

        this.mintCredits(100);
        Assert.equal(totalSupply, oldSupply + 100, "totalSupply should increase after mint");

        (, uint256 s, ) = this.getMarketSummary();
        Assert.equal(s, totalSupply, "summary supply should equal totalSupply");
    }

    /// ============ Unit Test: registerProducer with zero address ============
    function testRegisterProducerZeroAddressReverts() public {
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("registerProducer(address)", address(0))
        );
        Assert.ok(!ok, "registerProducer(0) should revert");
    }

    /// ============ Unit Test: setPrice success & newPrice = 0 failure ============
    function testSetPriceFlow() public {
        // Success path: admin sets new price
        uint256 newPrice = 2;
        this.setPrice(newPrice);
        Assert.equal(priceWei, newPrice, "price should be updated");

        // Invalid price 0 → should revert
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("setPrice(uint256)", 0)
        );
        Assert.ok(!ok, "setPrice(0) should revert");
    }

    /// ============ Unit Test: mintCredits permissions & amount = 0 ============
    function testMintPermissionsAndAmount() public {
        // Create a new standalone instance m; its admin is also this contract
        EnergyCreditTrade m = new EnergyCreditTrade(1);

        // Not a producer yet → mint should fail
        (bool ok1, ) = address(m).call(
            abi.encodeWithSignature("mintCredits(uint256)", 10)
        );
        Assert.ok(!ok1, "mint as non-producer should revert");

        // Register this test contract as producer via admin
        m.registerProducer(address(this));

        // amount = 0 should fail
        (bool ok2, ) = address(m).call(
            abi.encodeWithSignature("mintCredits(uint256)", 0)
        );
        Assert.ok(!ok2, "mint 0 should revert");

        // Normal mint
        m.mintCredits(50);
        Assert.equal(m.totalSupply(), 50, "supply after mint in m should be 50");
    }

    /// ============ Unit Test: buyCredits: amount=0 & Not enough Ether ============
    function testBuyCreditsRevertsInvalidAndNotEnoughEth() public {
        EnergyCreditTrade m = new EnergyCreditTrade(1);

        // amount = 0 → "Invalid amount"
        (bool ok1, ) = address(m).call(
            abi.encodeWithSignature("buyCredits(uint256)", 0)
        );
        Assert.ok(!ok1, "buyCredits(0) should revert");

        // amount > 0 but msg.value = 0 < cost → "Not enough Ether"
        (bool ok2, ) = address(m).call(
            abi.encodeWithSignature("buyCredits(uint256)", 1)
        );
        Assert.ok(!ok2, "buyCredits(1) with 0 ETH should revert");
    }

    /// ============ Unit Test: buyCredits: Not enough total supply ============
    function testBuyCreditsRevertsNotEnoughSupply() public {
        // Modify priceWei & totalSupply directly in the inherited instance to cover the branch
        priceWei = 0;       // cost = amount * priceWei = 0
        totalSupply = 0;    // no supply

        // amount > 0, cost = 0, msg.value = 0, passes Ether check
        // But require(totalSupply > amount) triggers revert
        (bool ok, ) = address(this).call(
            abi.encodeWithSignature("buyCredits(uint256)", 1)
        );
        Assert.ok(!ok, "buyCredits with supply=0 should revert");
    }

    /// ============ Unit Test: buyCredits success (priceWei = 0 and enough supply) ============
    function testBuyCreditsSuccessWithZeroPrice() public {
        // Fake a state: enough supply and price=0, so no real ETH needed
        priceWei = 0;
        totalSupply = 50;

        this.buyCredits(10); // msg.value = 0, cost = 0, totalSupply > 10 → success
        Assert.equal(totalSupply, 40, "totalSupply should decrease by amount");
    }

    /// ============ Unit Test: transferCredits various branches ============
    function testTransferCreditsRevertsAndSuccess() public {
        // Create fresh instance
        EnergyCreditTrade m = new EnergyCreditTrade(1);

        // 1) recipient = zero address
        (bool ok1, ) = address(m).call(
            abi.encodeWithSignature("transferCredits(address,uint256)", address(0), 10)
        );
        Assert.ok(!ok1, "transfer to zero address should revert");

        // 2) insufficient balance
        (bool ok2, ) = address(m).call(
            abi.encodeWithSignature("transferCredits(address,uint256)", acc1, 1)
        );
        Assert.ok(!ok2, "transfer with insufficient balance should revert");

        // 3) Success path: register as producer + mint first
        m.registerProducer(address(this));
        m.mintCredits(20);

        // Then transfer credits; should not revert
        m.transferCredits(acc1, 5);
        // Cannot read private balanceOf, but no revert is sufficient
    }

    /// ============ Unit Test: redeemCredits branches ============
    function testRedeemCreditsRevertsAndSuccess() public {
        // 1) redeem with zero balance → revert
        EnergyCreditTrade m1 = new EnergyCreditTrade(1);
        (bool ok1, ) = address(m1).call(
            abi.encodeWithSignature("redeemCredits(uint256)", 10)
        );
        Assert.ok(!ok1, "redeem with zero balance should revert");

        // 2) Normal flow: register -> mint -> redeem
        EnergyCreditTrade m2 = new EnergyCreditTrade(1);
        m2.registerProducer(address(this));
        m2.mintCredits(100);

        uint256 oldRedeemed = m2.totalRedeemed();
        m2.redeemCredits(30);
        Assert.equal(m2.totalRedeemed(), oldRedeemed + 30, "totalRedeemed should increase by 30");
    }

    /// ============ Unit Test: withdraw permissions, zero address, insufficient balance, transfer failure ============
    /// #sender: account-2
    function testWithdrawOnlyAdminAndOtherReverts() public {
        // Target address = zero address
        (bool ok2, ) = address(this).call(
            abi.encodeWithSignature("withdraw(address,uint256)", address(0), 0)
        );
        Assert.ok(!ok2, "withdraw to zero address should revert");

        // amount > contract balance (0) → revert
        (bool ok3, ) = address(this).call(
            abi.encodeWithSignature("withdraw(address,uint256)", payable(acc1), 1)
        );
        Assert.ok(!ok3, "withdraw with insufficient balance should revert");

        // Non-admin call (via direct call to this contract) → should fail
        withdraw(payable(acc2), 1);
    }

    /// ============ Unit Test: withdraw success (amountWei = 0 will still execute full logic) ============
    function testWithdrawSuccess() public {
        // When amountWei = 0, balance >= 0 always holds, and receiver can accept an empty transfer
        this.withdraw(payable(acc0), 0);
        // No revert → success path covered
    }

    /// ============ Integration Test: full lifecycle (register -> mint -> buy -> transfer -> redeem -> withdraw) ============
    function testIntegrationLifecycle() public {
        // Reset state (simply overwrite variables; allowed only in test)
        priceWei = 1;
        totalSupply = 0;
        totalRedeemed = 0;

        // 1) Register producer & mint
        this.registerProducer(acc1);
        isProducer[address(this)] = true;
        this.mintCredits(100);                // supply = 100

        // 2) Fake price = 0 to avoid real ETH transfer
        priceWei = 0;
        totalSupply = 100;

        // 3) “Buy” credits (cost = 0)
        this.buyCredits(30);                  // supply = 70

        // 4) Transfer & redeem (just require no revert)
        this.transferCredits(acc2, 10);
        this.redeemCredits(5);                // totalRedeemed += 5

        // 5) Admin withdraw amount=0
        this.withdraw(payable(acc0), 0);

        // 6) Check summary values match state variables
        (uint256 p, uint256 s, uint256 r) = this.getMarketSummary();
        Assert.equal(p, priceWei, "integration: price mismatch");
        Assert.equal(s, totalSupply, "integration: supply mismatch");
        Assert.equal(r, totalRedeemed, "integration: redeemed mismatch");
    }

}
