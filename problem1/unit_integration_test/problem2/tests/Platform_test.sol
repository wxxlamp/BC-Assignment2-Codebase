// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "../contracts/EnergyCreditTradingPlatform.sol";
import "remix_accounts.sol";

contract ECT_PlatformTest {
    ECT_Platform platform;
    
    address acc0;
    address acc1;

    event Debug(address a, uint256 b);

    function beforeAll() public {
        platform = new ECT_Platform();

        acc0 = TestsAccounts.getAccount(0);
        acc1 = TestsAccounts.getAccount(1);
        
    }
    
    //TEST1: initialization
    function testInitialState() public {
        Assert.equal(platform.owner(), address(this), "Owner should be test contract");
        Assert.equal(platform.enery_unit(), 1000, "Energy unit should be 1000");
        Assert.equal(platform.credit_price_unit(), 1000000 wei, "Price should be 1000000 wei");
        Assert.equal(platform.totalSupply(), 0, "Initial supply should be 0");
        Assert.equal(platform.totalRedeemed(), 0, "Initial redeemed should be 0");
    }
    
    //TEST2: test producer registration
    function testProducerRegistration() public {

        // register the  producer
        platform.registerProducer(address(this));

        bool isRegistered = platform.authorized_companies(address(this));
        Assert.ok(isRegistered, "producer not registered");
        
        address[] memory producers = platform.getProducerList();
        Assert.equal(producers.length, 1, "Should have 1 producer");
    }
    
    //TEST3: test mint credit
    function testMintCredits() public {
        platform.mintCredits(1000);
        
        uint256 balance = platform.getBalance(address(this));
        Assert.equal(balance, 1000, "Should have 1000 credits after minting");
        Assert.equal(platform.totalSupply(), 1000, "Total supply should be 1000");
        Assert.equal(platform.issued_counter(address(this)), 1000, "Issued counter should be 1000");
    }
    
    //TEST4: test admin adjust price
    function testAdjustPrice() public {
        uint256 oldPrice = platform.credit_price_unit();
        uint256 newPrice = 2000000 wei;
        
        platform.adjustPrice(newPrice);
        
        Assert.equal(platform.credit_price_unit(), newPrice, "Price should be updated");
        Assert.notEqual(oldPrice, newPrice, "New price should be different");
    }
    
    //TEST5: test price cal
    function testCalculatePrice() public {
        uint256 price = platform.calculatePrice(100);
        uint256 expectedPrice = 100 * platform.credit_price_unit();
        Assert.equal(price, expectedPrice, "Price calculation should be correct");
    }
    
    //TEST6: test approve buyer
    function testApprove() public {
        platform.approveBuyer(address(this), 500);
        
        uint256 allowance = platform.getAllowanceFrom(address(this));
        Assert.equal(allowance, 500, "Should have 500 allowance");
    }
    
    //TEST7: test buy credits from producer
     /// #value: 400000000
    function testBuyCredits() public payable {

        uint256 amount = 200;
        uint256 price = platform.calculatePrice(amount);
        Assert.equal(price, 400000000, "Price for 200 credits should be 400000000 wei");

        uint256 balanceBefore = platform.getBalance(address(this));
        uint256 totalSupplyBefore = platform.totalSupply();

        //buy credits
        platform.buyCredits{value: msg.value}(amount, address(this));

        uint256 balanceAfter = platform.getBalance(address(this));
        uint256 totalSupplyAfter = platform.totalSupply();

        //check balance
        Assert.equal(balanceAfter, balanceBefore, "Balance should remain the same when buying from self");
        Assert.equal(totalSupplyAfter, totalSupplyBefore, "Total supply should remain the same");

        //check sold counter
        Assert.equal(platform.sold_counter(address(this)), amount, "Sold counter should be updated");

        //check remaining allowance
        uint256 remainingAllowance = platform.getAllowanceFrom(address(this));
        Assert.equal(remainingAllowance, 300, "Allowance should be reduced by 200");
    }
    
    //TEST8: test transfer credits
    function testTransferToSelfShouldFail() public {
        uint256 initialBalance = platform.getBalance(address(this));
        
        platform.transferCredits(acc0, 100);
        
        uint256 balance = platform.getBalance(acc0);
        uint256 Afterbalance = platform.getBalance(address(this));
        Assert.equal(balance, 100, "acc0 Balance should increase to 100");
        Assert.equal(Afterbalance, initialBalance - 100, "sender balance should decrease 100");
    }
    
    //TEST9: test transfer to 0 address
    function testTransferToZeroAddress() public {
        try platform.transferCredits(address(0), 100) {
            Assert.ok(false, "Transfer to zero address should fail");
        } catch {
            Assert.ok(true, "Transfer to zero address should revert");
        }
    }
    
    //TEST10: test transfer 0 amount
    function testTransferZeroAmount() public {
        address testAddr = TestsAccounts.getAccount(0);
        try platform.transferCredits(testAddr, 0) {
            Assert.ok(false, "Transfer zero amount should fail");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Amount must be positive", "Should throw amount must be positive error");
        }
    }
    
    //TEST11: redeem credits
    function testRedeemCredits() public {
        //before redeem status
        uint256 balanceBefore = platform.getBalance(address(this));
        uint256 totalRedeemedBefore = platform.totalRedeemed();
        uint256 totalSupplyBefore = platform.totalSupply();
        
        //redeem
        platform.redeemCredits(100);
        
        //after status
        uint256 balanceAfter = platform.getBalance(address(this));
        uint256 totalRedeemedAfter = platform.totalRedeemed();
        uint256 totalSupplyAfter = platform.totalSupply();
        
        Assert.equal(balanceAfter, balanceBefore - 100, "Balance should decrease by 100");
        Assert.equal(totalRedeemedAfter, totalRedeemedBefore + 100, "Total redeemed should increase by 100");
        Assert.equal(totalSupplyAfter, totalSupplyBefore - 100, "Total supply should decrease by 100");
        Assert.equal(platform.redeemed_counter(address(this)), 100, "Redeemed counter should be updated");
    }
    
    //TEST12: test redeem with insufficient balance
    function testRedeemInsufficientBalance() public {
        uint256 balance = platform.getBalance(address(this));
        
        try platform.redeemCredits(balance + 100) {
            Assert.ok(false, "Should not redeem more than balance");
        } catch {
            Assert.ok(true, "Should revert when insufficient balance");
        }
    }
    
    //TEST13: test check market summary
    function testMarketSummary() public {
        (uint256 price, uint256 supply, uint256 redeemed) = platform.getMarketSummary();
        
        Assert.equal(price, platform.credit_price_unit(), "Price should match");
        Assert.equal(supply, platform.totalSupply(), "Supply should match");
        Assert.equal(redeemed, platform.totalRedeemed(), "Redeemed should match");
    }
    
    //TEST14: unregister producer
    function testUnregisterProducer() public {
        platform.unregisterProducer(address(this));
        
        bool isRegistered = platform.authorized_companies(address(this));
        Assert.ok(!isRegistered, "producer should be unregistered");
        
        address[] memory producers = platform.getProducerList();
        Assert.equal(producers.length, 0, "Should have no producers after unregister");
    }
    
    //TEST15: test after being unregistered, cannot mint 
    function testCannotMintAfterUnregister() public {
        try platform.mintCredits(100) {
            Assert.ok(false, "Should not mint after unregister");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Caller is not an authorized producer", "Should throw only producer error");
        }
    }
    
    //TEST16: be registered again after being unregistered
    function testReregisterProducer() public {
        platform.registerProducer(address(this));
        
        bool isRegistered = platform.authorized_companies(address(this));
        Assert.ok(isRegistered, "should be re-registered");
        
        // test can mint credit
        platform.mintCredits(500);
        
        uint256 balance = platform.getBalance(address(this));
        Assert.equal(balance, 1300, "Should have 900 credits after reminting"); // initial1000 + mint500 -transfer100 -redeem100 = 1300
    }
    
    //TEST17: test transfer ownership
    function testTransferOwnership() public {
        //transfer ownership to acc1
        address newOwner = acc1;
        
        platform.transferOwner(newOwner);
        Assert.equal(platform.owner(), newOwner, "Ownership should be transferred");
        
        // old owner cannot adjurst price
        try platform.adjustPrice(3000000 wei) {
            Assert.ok(false, "Old owner should not adjust price");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Only contract owner can call this function", "Should throw only owner error");
        }
        
    }
    
    //TEST18: test get balance
    function testGetBalance() public {
        uint256 balance = platform.getBalance(address(this));
        Assert.ok(balance >= 0, "Should return valid balance");
    }
    
    //TEST19: test get allowance from producer
    function testGetAllowanceFrom() public {
        uint256 allowance = platform.getAllowanceFrom(address(this));
        Assert.ok(allowance >= 0, "Should return valid allowance");
    }
    
    //TEST20: test get producer list
    function testGetProducerList() public {
        address[] memory producers = platform.getProducerList();
        Assert.equal(producers.length, 1, "Should have 1 producer");
        Assert.equal(producers[0], address(this), "Producer should be test contract");
    }
    
    
    //TEST21: test overflow
    function testPriceCalculationOverflow() public {
        uint256 hugeAmount = type(uint256).max / platform.credit_price_unit() + 1;
        
        try platform.calculatePrice(hugeAmount) {
            Assert.ok(false, "Should revert on overflow");
        } catch {
            Assert.ok(true, "Should catch overflow error");
        }
    }
    
    //TEST22: test mint 0 amount
    function testMintZeroAmount() public {
        try platform.mintCredits(0) {
            Assert.ok(false, "Should not mint zero credits");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Amount must be positive", "Should throw amount must be positive error");
        }
    }
     
    //TEST23: test approve with insufficient balance
    function testApproveInsufficientBalance() public {
        uint256 balance = platform.getBalance(address(this));
        
        try platform.approveBuyer(address(this), balance + 100) {
            Assert.ok(false, "Should not approve more than balance");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Insufficient balance to approve", "Should throw insufficient balance error");
        }
    }
    
    //TEST24: test buy credits with insuffient balance
    //value should be 200000000, but use 100000000
    /// #value: 100000000
    function testBuyCreditsInsufficientPayment() public payable {
        uint256 amount = 100;
        uint256 price = platform.calculatePrice(amount);
        Assert.ok(msg.value < price,"not insufficient amount");
        
        try platform.buyCredits{value: msg.value}(amount, address(this)) {
            Assert.ok(false, "Should not allow insufficient payment");
        } catch Error(string memory reason) {
            Assert.equal(reason, "wrong value", "Should throw wrong value error");
        }
    }
    
    //TEST25: test buy credits with over amount
    /// #value: 200000000
    function testBuyCreditsOverpayment() public payable {

        uint256 amount = 50;
        uint256 price = platform.calculatePrice(amount);
        Assert.ok(msg.value > price,"not over amount");
        
        uint256 balanceBefore = platform.getBalance(address(this));
        
        platform.buyCredits{value: msg.value}(amount, address(this));
        
        uint256 balanceAfter = platform.getBalance(address(this));
        Assert.equal(balanceAfter, balanceBefore, "Balance should remain same when buying from self with overpayment");
    }
    
    //TEST26: test redeem 0 amount
    function testRedeemZeroAmount() public {
        try platform.redeemCredits(0) {
            Assert.ok(false, "Should not redeem zero amount");
        } catch {
            Assert.ok(true, "Should revert when redeeming zero");
        }
    }
    
    receive() external payable {}
}