// SPDX-License-Identifier: GPL-2.0-or-later
// author: Byron Ding
pragma solidity ^0.8.0;


import { DecentralizedTreasuryManagement } from "../src/problem3.sol";
import { Test } from "forge-std/Test.sol";
// import { console } from "forge-std/console.sol";
import { Vm } from "forge-std/Vm.sol";


contract DecentralizedTreasuryManagementTest is Test {

    DecentralizedTreasuryManagement dtm;

    address constant DEPLOYER = address(0x1000);
    address constant MEMBER1 = address(0x111);
    address constant MEMBER2 = address(0x112);
    // address member3 = address(0x113);
    address constant NON_MEMBER = address(0x114);

    address constant DONATEE = address(0x200);

    function setUp() public {
        // fake the deployer address
        vm.startPrank(DEPLOYER);
        dtm = new DecentralizedTreasuryManagement();
        vm.stopPrank();
    }
    
    // Test receiving Ether into the DAO treasury
    function testReceiveEther() public {
        uint256 depositAmount = 5 ether;
        // Fund an address with Ether for testing
        vm.deal(address(this), depositAmount);

        vm.recordLogs();

        // Deposit Ether into the DAO treasury
        (bool success, ) = address(dtm).call{value: depositAmount}("");
        require(success, "Ether deposit failed");
        
        Vm.Log[] memory logs = vm.getRecordedLogs();
        // check log == TreasuryBalanceReceived(address donator, uint256 amount);
        bool found = false;
        for (uint i = 0; i < logs.length; i++) {
            Vm.Log memory log = logs[i];
            // The first topic is the event signature
            bytes32 eventSignature = keccak256("TreasuryBalanceReceived(address,uint256)");
            if (log.topics[0] == eventSignature) {
                found = true;
                // Decode the event data
                (address donator, uint256 amount) = abi.decode(log.data, (address, uint));
                assertEq(donator, address(this));
                assertEq(amount, depositAmount);
                break;
            }
        }
        assertEq(found, true);
        
        // Check the DAO treasury balance
        uint256 treasuryBalance = address(dtm).balance;
        assertEq(treasuryBalance, depositAmount);

    }

    // Test that a non-member can create a proposal
    function testNonMemberProposeTransferAndGetProposal() public {
        vm.startPrank(NON_MEMBER);
        // propose a revert
        vm.expectRevert(
            "Only member can perform this action"
        );
        dtm.proposeTransfer(DONATEE, 1 ether, "Non-member proposal");
        vm.stopPrank();

        // Now, let the deployer propose a transfer
        // with real money
        vm.startPrank(DEPLOYER);
        vm.expectRevert(
            "Proposal amount exceeds treasury balance"
        );
        dtm.proposeTransfer(DONATEE, 1 ether, "Non-member proposal");
        vm.stopPrank();

        // Initialize the treasury with some Ether
        // fund the contract with 10 ether
        uint256 depositAmount = 10 ether;
        // Give this test contract some ether
        vm.deal(address(this), depositAmount);
        // test receive()
        // Donate to the DAO treasury
        (bool success, ) = address(dtm).call{value: depositAmount}("");
        require(success, "Ether deposit failed");

        // back to 0 balance
        vm.deal(address(this), 0);
        // Give this test contract some ether
        // test fallback()
        vm.deal(address(this), depositAmount);
        // Donate to the DAO treasury
        (success, ) = address(dtm).call{value: depositAmount}("Some Message");
        require(success, "Ether deposit failed");

        // Now, let the deployer propose a transfer 
        // which this time, the DAO has enough balance
        vm.startPrank(DEPLOYER);
        vm.recordLogs();
        dtm.proposeTransfer(DONATEE, 1 ether, "Non-member proposal");
        
        Vm.Log[] memory logs = vm.getRecordedLogs();
        // check log == ProposalCreated(uint256 indexed proposalId,
        //                              address indexed proposer,
        //                              address to,
        //                              uint256 amount,
        //                              string description);
        bool found = false;

        uint256 proposalId;
        address proposer;
        address to;
        uint256 amount;
        string memory description;
        for (uint i = 0; i < logs.length; i++) {
            Vm.Log memory log = logs[i];
            // The first topic is the event signature
            bytes32 eventSignature = keccak256("ProposalCreated(uint256,address,address,uint256,string)");
            if (log.topics[0] == eventSignature) {
                found = true;
                // Decode the event data
                // Only the non-indexed parameters are in data
                (to, amount, description) = abi.decode(log.data, (address, uint256, string));
                // The indexed parameters are in topics
                proposalId = uint256(log.topics[1]);
                proposer = address(uint160(uint256(log.topics[2])));
                require(proposalId == 0, "Unexpected proposalId");
                require(proposer == DEPLOYER, "Unexpected proposer");
                require(to == DONATEE, "Unexpected to address");
                require(amount == 1 ether, "Unexpected amount");
                require(keccak256(abi.encodePacked(description)) == keccak256(abi.encodePacked("Non-member proposal")), "Unexpected description");
                break;
            }
        }
        require(found, "ProposalCreated event not found");


        proposalId = dtm.getProposalCount() - 1;

        // Check that the proposal was created
        uint256 yesVote;
        uint256 noVote;
        bool executed;
        address[] memory voterList;
        (
         to, 
         amount, 
         description,
         yesVote,
         noVote,
         executed,
         voterList
         ) = dtm.getProposal(proposalId);

        assertEq(proposalId, 0);
        assertEq(to, DONATEE);
        assertEq(amount, 1 ether);
        assertEq(description, "Non-member proposal");
        assertEq(yesVote, 0);
        assertEq(noVote, 0);
        assertEq(executed, false);
        assertEq(voterList.length, 0);

        vm.stopPrank();
    }


    // test adding members
    function testAddMemberThenVoteAndExecute() public {
        // get the vote power of deployer
        uint256 deployerPower = dtm.getVotingPower(DEPLOYER);
        // should be 1 gwei
        assertEq(deployerPower, 1 gwei);

        // fake as the deployer
        // use startPrank to keep the same msg.sender
        // prank only keeps for one call
        vm.startPrank(DEPLOYER);
        // add member1, member2 with same Voting Power as deployer
        // 1 / 3 1 / 3 
        // log start
        vm.recordLogs();

        dtm.addMember(MEMBER1, deployerPower);

        // check event AddMember(address member, uint256 votingPower);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        bool found = false;
        for (uint i = 0; i < logs.length; i++) {
            Vm.Log memory log = logs[i];
            // The first topic is the event signature
            bytes32 eventSignature = keccak256("AddMember(address,uint256)");
            if (log.topics[0] == eventSignature) {
                found = true;
                // Decode the event data
                (address member, uint256 votingPower) = abi.decode(log.data, (address, uint256));
                assertEq(member, MEMBER1);
                assertEq(votingPower, deployerPower);
                break;
            }
        }
        assertEq(found, true);

        dtm.addMember(MEMBER2, deployerPower);
        vm.stopPrank();

        assertEq(dtm.getVotingPower(MEMBER1), deployerPower);
        assertEq(dtm.getVotingPower(MEMBER2), deployerPower);


        // check the total voting power
        uint256 totalPower = dtm.getTotalVotingPower();
        // should be 3 gwei now
        assertEq(totalPower, 3 gwei);
        

        // Initialize the treasury with some Ether
        // fund the contract with 10 ether
        uint256 depositAmount = 10 ether;
        // Give this test contract some ether
        vm.deal(address(this), depositAmount);
        // Donate to the DAO treasury
        (bool success, ) = address(dtm).call{value: depositAmount}("");
        require(success, "Ether deposit failed");


        // member1 propose a transfer of 3 ether to address(0x200)
        vm.startPrank(MEMBER1);
        uint256 donateAmount = 3 ether;
        dtm.proposeTransfer(DONATEE, donateAmount, "Transfer 3 ether to 0x200");
        uint256 proposalId = dtm.getProposalCount() - 1;

        // member1 vote yes
        vm.startPrank(MEMBER1);
        dtm.vote(proposalId, true);

        // member1 try to vote again
        // not able to vote twice
        // revert expected
        vm.expectRevert(
            "Member has already voted on this proposal"
            );
        dtm.vote(proposalId, true);
        // vm.stopPrank();

        // member2 vote yes
        vm.startPrank(MEMBER2);
        vm.recordLogs();

        dtm.vote(proposalId, true);

        // trigger event VoteCast(address indexed voter, uint256 indexed proposalId, bool support, uint256 votingPower);
        // and ProposalExecuted(uint256 indexed proposalId, address to, uint256 amount);
        Vm.Log[] memory voteLogs = vm.getRecordedLogs();
        // check log == VoteCast(address indexed voter, uint256 indexed proposalId, bool support, uint256 votingPower);
        // and ProposalExecuted(uint256 indexed proposalId, address to, uint256 amount);
        bool voteFound = false;
        bool executeFound = false;
        for (uint i = 0; i < voteLogs.length; i++) {
            Vm.Log memory log = voteLogs[i];
            // The first topic is the event signature
            bytes32 eventSignature = keccak256("VoteCast(address,uint256,bool,uint256)");
            if (log.topics[0] == eventSignature) {
                voteFound = true;
                // Decode the event data
                (bool support, uint256 votingPower) = abi.decode(log.data, (bool, uint256));
                address voter = address(uint160(uint256(log.topics[1])));
                uint256 pid = uint256(log.topics[2]);
                assertEq(voter, MEMBER2);
                assertEq(pid, proposalId);
                assertEq(support, true);
                assertEq(votingPower, deployerPower);
            } else if (log.topics[0] == keccak256("ProposalExecuted(uint256,address,uint256)")) {
                executeFound = true;
                // Decode the event data
                (address to, uint256 amount) = abi.decode(log.data, (address, uint256));
                uint256 pid = uint256(log.topics[1]);
                assertEq(to, DONATEE);
                assertEq(amount, donateAmount);
            }

            if (voteFound && executeFound) {
                break;
            }
        }
        assertEq(voteFound, true);
        assertEq(executeFound, true);
        vm.stopPrank();

        // Should execute the proposal now
        // 2 / 3 > 50%
        // check the balance of address(0x200)
        uint256 recipientBalance = address(0x200).balance;
        assertEq(recipientBalance, donateAmount);

        // check the treasury balance
        uint256 treasuryBalance = address(dtm).balance;
        assertEq(treasuryBalance, depositAmount - donateAmount);
        // vm.stopPrank();


        // The Deployer try to vote on the executed proposal
        // but the proposal should have been executed already
        // so expect revert
        vm.startPrank(DEPLOYER);
        vm.expectRevert(
            "Proposal is already executed/closed"
            );
        dtm.vote(proposalId, true);
        vm.stopPrank();



        // Test for failed proposal execution
        // non-member propose a transfer of 4 ether to address(0x200)
        vm.startPrank(MEMBER2);
        uint256 failedDonateAmount = 4 ether;
        dtm.proposeTransfer(DONATEE, failedDonateAmount, "Transfer 4 ether to 0x200");
        uint256 failedProposalId = dtm.getProposalCount() - 1;
        vm.stopPrank();

        // member1 vote no
        vm.startPrank(MEMBER1);
        dtm.vote(failedProposalId, false);
        vm.stopPrank();

        // member2 vote no
        vm.startPrank(MEMBER2);
        dtm.vote(failedProposalId, false);
        vm.stopPrank();

        // The Deployer try to execute the failed proposal
        // but the proposal is closed because it did not pass the voting threshold
        // so expect revert
        vm.startPrank(DEPLOYER);
        vm.expectRevert(
            "Proposal is already executed/closed"
            );
        dtm.vote(failedProposalId, true);
        vm.stopPrank();
        
        // check the balance of address(0x200) remains unchanged
        uint256 finalRecipientBalance = address(0x200).balance;
        assertEq(finalRecipientBalance, donateAmount);

        // check the treasury balance remains unchanged
        uint256 finalTreasuryBalance = address(dtm).balance;
        assertEq(finalTreasuryBalance, depositAmount - donateAmount); 
    }
}
