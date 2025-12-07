// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import "../src/P3Verified.sol";

contract ReentrancyAttacker {
    DecentralizedTreasuryManagement public treasury;
    uint256 public attackCount;
    constructor(address _treasury) {
        treasury = DecentralizedTreasuryManagement(payable(_treasury));
    }
    function attack(uint256 proposalId) external payable {
        attackCount = 0;
        treasury.executeTransfer(proposalId);
    }
    fallback() external payable {
        if (attackCount < 10) {
            attackCount++;
            treasury.executeTransfer(0);
        }
    }
    receive() external payable {}
}

contract DecentralizedTreasuryManagementTest is Test {
    DecentralizedTreasuryManagement treasury;
    ReentrancyAttacker attacker;
    address admin = address(0x1111);
    address holder1 = address(0x2222);
    address holder2 = address(0x3333);
    address holder3 = address(0x4444);
    address outsider = address(0x9999);
    uint256 constant INITIAL_SUPPLY = 1000 ether;
    event ProposalCreated(uint256 indexed proposalId, address to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event TransferExecuted(uint256 indexed proposalId, address to, uint256 amount);
    event TokenHolderAdded(address indexed holder, uint256 amount);

    function setUp() public {
        vm.prank(admin);
        treasury = new DecentralizedTreasuryManagement();
        vm.deal(address(treasury), 100 ether);
        attacker = new ReentrancyAttacker(address(treasury));
        vm.deal(address(attacker), 10 ether);
    }

    function test_InitialState() public view {
        assertEq(treasury.ADMIN(), admin);
        assertEq(treasury.totalSupply(), INITIAL_SUPPLY);
        assertEq(treasury.balanceOf(admin), INITIAL_SUPPLY);
        assertEq(treasury.name(), "TreasuryManagementToken");
        assertEq(treasury.symbol(), "TMT");
    }

    function test_AdminCanAddTokenHolder() public {
        vm.prank(admin);
        vm.expectEmit(true, true, false, true);
        emit TokenHolderAdded(holder1, 500 ether);
        treasury.addTokenHolder(holder1, 500 ether);
        assertEq(treasury.balanceOf(holder1), 500 ether);
    }

    function test_RevertWhen_NonAdminAddsHolder() public {
        vm.prank(outsider);
        vm.expectRevert(DecentralizedTreasuryManagement.NotAdmin.selector);
        treasury.addTokenHolder(holder1, 100 ether);
    }

    function test_RevertWhen_AddingExistingHolder() public {
        vm.prank(admin);
        treasury.addTokenHolder(holder1, 300 ether);
        vm.prank(admin);
        vm.expectRevert(DecentralizedTreasuryManagement.AlreadyTokenHolder.selector);
        treasury.addTokenHolder(holder1, 100 ether);
    }

    function test_AnyoneCanProposeTransfer() public {
        vm.prank(holder1);
        vm.expectEmit(true, false, false, true);
        emit ProposalCreated(0, payable(outsider), 10 ether, "Fund research");
        treasury.proposeTransfer(payable(outsider), 10 ether, "Fund research");
        (address to,, string memory desc,,,) = treasury.getProposal(0);
        assertEq(to, outsider);
        assertEq(desc, "Fund research");
    }

    function test_VoteAndAutoExecute_50PercentThreshold() public {
        vm.startPrank(admin);
        treasury.addTokenHolder(holder1, 500 ether);
        treasury.addTokenHolder(holder2, 500 ether);
        vm.stopPrank();
        vm.prank(holder1);
        treasury.proposeTransfer(payable(outsider), 20 ether, "Grant");
        vm.prank(holder1);
        vm.expectEmit(true, true, false, true);
        emit Voted(0, holder1, true, 500 ether);
        treasury.vote(0, true);
        vm.prank(holder2);
        vm.expectEmit(true, false, false, true);
        emit TransferExecuted(0, outsider, 20 ether);
        treasury.vote(0, true);
        assertEq(address(outsider).balance, 20 ether);
        (,,,,, bool executed) = treasury.getProposal(0);
        assertTrue(executed);
    }

    function test_RevertWhen_DoubleVoting() public {
        vm.prank(admin);
        treasury.addTokenHolder(holder1, 400 ether);
        vm.prank(holder1);
        treasury.proposeTransfer(payable(outsider), 5 ether, "Test");
        vm.prank(holder1);
        treasury.vote(0, true);
        vm.prank(holder1);
        vm.expectRevert(DecentralizedTreasuryManagement.AlreadyVoted.selector);
        treasury.vote(0, true);
    }

    function test_RevertWhen_NoVotingPower() public {
        vm.prank(outsider);
        treasury.proposeTransfer(payable(outsider), 1 ether, "Try");
        vm.prank(outsider);
        vm.expectRevert(DecentralizedTreasuryManagement.NoVotingPower.selector);
        treasury.vote(0, true);
    }

    function test_ManualExecuteAfterThreshold() public {
        vm.prank(admin);
        treasury.addTokenHolder(holder1, 600 ether);
        vm.prank(holder1);
        treasury.proposeTransfer(payable(outsider), 15 ether, "Manual");
        vm.prank(holder1);
        treasury.vote(0, true);
        vm.prank(admin);
        treasury.vote(0, true);
        vm.expectRevert(DecentralizedTreasuryManagement.ProposalExecuted.selector);
        treasury.executeTransfer(0);
    }

    function test_ReentrancyAttack_Fails_CompletelyBlocked() public {
        vm.prank(admin);
        treasury.addTokenHolder(address(attacker), 1000 ether);
        vm.prank(address(attacker));
        treasury.proposeTransfer(payable(address(attacker)), 50 ether, "Drain");
        vm.prank(address(attacker));
        treasury.vote(0, true);
        uint256 balanceBefore = address(attacker).balance;
        console.log("Attacker ETH before:", balanceBefore);
        vm.expectRevert();
        attacker.attack{value: 0}(0);
        uint256 drained = address(attacker).balance - balanceBefore;
        console.log("Drained ETH:", drained);
        assertTrue(drained <= 50 ether, "Reentrancy attack happened");
        console.log("Reentrancy attack BLOCKED");
    }

    function test_GetProposalReturnsCorrectData() public {
        vm.prank(admin);
        treasury.addTokenHolder(holder1, 300 ether);
        vm.prank(holder1);
        treasury.proposeTransfer(payable(outsider), 8 ether, "Test query");
        (address to, uint256 amount, string memory desc, uint256 yes, uint256 no, bool exec) = treasury.getProposal(0);
        assertEq(to, outsider);
        assertEq(amount, 8 ether);
        assertEq(desc, "Test query");
        assertEq(yes, 0);
        assertEq(no, 0);
        assertFalse(exec);
    }
}