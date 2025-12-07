// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/Question_3.sol";

contract Question3IntegrationTest {

    DecentralizedTreasuryManagement dao;
    address account1;

    function beforeAll() public {
        account1 = TestsAccounts.getAccount(1);
    }

    /// #value: 2000000000000000000
    function beforeEach() public payable {
        // Create DAO with 2 ETH sent to constructor
        dao = new DecentralizedTreasuryManagement{value: msg.value}();
    }

    /// #sender: account-0
    function testDAOFullFlowAndSafetyChecks() public {
        // 1. 建立提案
        dao.proposeTransfer(account1, 1000000000000000000, "Test proposal");

        // 2. 加權力畀 account-1
        dao.addVotingPower(account1, 500);

        // 3. 投贊成票（權重計算）
        dao.vote(0, true);  // account-0: 1000 yes (now 1000 > 50% of 1500 since we need >750)

        // 4. Execute transfer (should succeed now with balance)
        dao.executeTransfer(0);
        Assert.equal(dao.executed(0), true, "executed successfully");

        // 5. 其他邏輯正確
        Assert.equal(dao.yesVotes(0), 1000, "weighted voting correct");
        Assert.equal(dao.totalVotingPower(), 1500, "total power correct");

        // 6. 提案內容正確
        (uint256 id, address to, uint256 amt, string memory desc) = dao.getProposal(0);
        Assert.equal(id, 0, "ID correct");
        Assert.equal(to, account1, "receiver correct");
        Assert.equal(amt, 1000000000000000000, "amount correct");
        Assert.equal(desc, "Test proposal", "description correct");
    }
}