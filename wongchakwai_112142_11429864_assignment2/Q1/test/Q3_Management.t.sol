// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.4.22 <0.9.0;

import "../contracts/Q3_Management.sol";

contract testSuiteQ3 {
    receive() external payable {}

    function testProposeAndGet() public {
        TreasuryManagement tm = new TreasuryManagement();

        uint256 amount = 1 ether;
        uint256 pid = tm.proposeTransfer(
            payable(address(2)),
            amount,
            "transfer to 2"
        );

        (
            uint256 id,
            address proposer,
            address payable to,
            uint256 amt,
            string memory description,
            address[] memory totalVotesFor,
            address[] memory totalVotesAgainst,
            bool executed
        ) = tm.getProposal(pid);

        // use returned arrays to avoid unused-variable compile errors
        require(totalVotesFor.length >= 0, "");
        require(totalVotesAgainst.length >= 0, "");

        require(id == pid, "Proposal id mismatch");
        require(
            proposer == address(this),
            "Proposer should be this test contract"
        );
        require(to == payable(address(2)), "Target address mismatch");
        require(amt == amount, "Amount mismatch");
        require(
            keccak256(abi.encodePacked(description)) ==
                keccak256(abi.encodePacked("transfer to 2")),
            "Description mismatch"
        );
        require(executed == false, "Proposal should not be executed yet");
    }

    function testDepositAndVoteExecutesTransfer() public {
        TreasuryManagement tm = new TreasuryManagement();

        uint256 amount = 1 ether;
        uint256 pid = tm.proposeTransfer(
            payable(address(this)),
            amount,
            "pay me"
        );

        // send funds to the treasury so fundsAvailable and votingPower are increased
        (bool ok, ) = address(tm).call{value: amount}("");
        require(ok, "funding tm failed");

        // verify funds and voting power updated
        require(tm.fundsAvailable() == amount, "fundsAvailable mismatch");
        require(
            tm.votingPower(address(this)) == amount,
            "votingPower mismatch"
        );
        require(tm.totalVotingPower() == amount, "totalVotingPower mismatch");

        // voting should succeed and trigger execution (quorum reached)
        tm.vote(pid, true);

        (, , , uint256 amt, , , , bool executed) = tm.getProposal(pid);

        require(executed == true, "Proposal should be executed after vote");
        require(tm.fundsAvailable() == 0, "fundsAvailable should be decreased");
        require(amt == amount, "proposal amount mismatch");
    }

    function testVoteWithoutVotingPowerReverts() public {
        TreasuryManagement tm = new TreasuryManagement();

        uint256 pid = tm.proposeTransfer(payable(address(2)), 1 ether, "to 2");

        // call vote without funding (no voting power) - expect revert
        (bool success, ) = address(tm).call(
            abi.encodeWithSelector(tm.vote.selector, pid, true)
        );
        require(
            success == false,
            "vote should have reverted due to no voting power"
        );
    }
}
