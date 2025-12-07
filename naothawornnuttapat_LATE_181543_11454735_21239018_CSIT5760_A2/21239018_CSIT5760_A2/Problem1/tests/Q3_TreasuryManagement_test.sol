// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../Q3_TreasuryManagement_og.sol";

contract DAOTreasuryTestSuite {
    DAOTreasury dao;
    address admin;
    address member1;
    address member2;
    address recipient;
    uint256 initialEther = 10 ether;

    /// #sender: account-0
    function beforeAll() public {
        admin = TestsAccounts.getAccount(0);
        member1 = TestsAccounts.getAccount(1);
        member2 = TestsAccounts.getAccount(2);
        recipient = TestsAccounts.getAccount(3);

        dao = new DAOTreasury();

        // Fund the contract by sending Ether
        (bool success, ) = address(dao).call{value: initialEther}("");
        require(success, "Failed to fund DAO");

        // Set up voting power for members
        dao.setVotingPower(member1, 30);
        dao.setVotingPower(member2, 20);
    }

    /// #sender: account-0
    function testAdminIsSetCorrectly() public {
        Assert.equal(dao.admin(), admin, "Admin should be set to deployer");
    }

    /// #sender: account-0
    function testInitialVotingPower() public {
        Assert.equal(dao.votingPower(admin), 50, "Admin should have 50 voting power");
        Assert.equal(dao.totalVotingPower(), 50, "Initial total voting power should be 50");
    }

    /// #sender: account-0
    function testSetVotingPower() public {
        uint256 oldPower = dao.votingPower(member1);
        uint256 oldTotal = dao.totalVotingPower();

        dao.setVotingPower(member1, 40);

        Assert.equal(dao.votingPower(member1), 40, "Member1 voting power should be updated");
        Assert.equal(dao.totalVotingPower(), oldTotal - oldPower + 40, "Total voting power should be updated");
    }
}