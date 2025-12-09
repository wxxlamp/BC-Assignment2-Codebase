// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/TreasuryDAO.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockToken is ERC20 {
    constructor() ERC20("Mock Governance", "GOV") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract TreasuryManagementTest is Test {
    TreasuryManagement treasury;
    MockToken token;

    address alice = address(0x1);
    address bob = address(0x2);
    address charlie = address(0x3);

    function setUp() public {
        token = new MockToken();
 
        treasury = new TreasuryManagement(address(token));

        token.mint(alice, 100 ether); 
        token.mint(bob, 50 ether);   

        vm.deal(address(treasury), 100 ether);
    }


    function testInitialization() public {
        assertEq(address(treasury.governanceToken()), address(token));
        assertEq(treasury.owner(), address(this));
    }

    function testProposeTransfer() public {
        vm.startPrank(alice); 
        uint256 pid = treasury.proposeTransfer(charlie, 10 ether, "Pay Charlie");
        vm.stopPrank();

        (uint256 id, address proposer, address to, uint256 amount,, uint256 yesVotes,,,) = treasury.getProposal(pid);
        
        assertEq(id, 0);
        assertEq(proposer, alice);
        assertEq(to, charlie);
        assertEq(amount, 10 ether);
        assertEq(yesVotes, 0); 
    }

    function testProposeNotTokenHolderRevert() public {
        vm.prank(charlie);
        vm.expectRevert("Not a token holder"); 
        treasury.proposeTransfer(alice, 1 ether, "Scam");
    }


    function testVoting() public {
        vm.prank(alice);
        treasury.proposeTransfer(charlie, 10 ether, "Pay Charlie");

        vm.prank(alice);
        treasury.vote(0, true);

        vm.prank(bob);
        treasury.vote(0, false);

        (,,,,, uint256 yesVotes, uint256 noVotes,,) = treasury.getProposal(0);

        assertEq(yesVotes, 100 ether, "Alice votes count mismatch");
        assertEq(noVotes, 50 ether, "Bob votes count mismatch");
    }

    function testCannotVoteTwice() public {
        vm.prank(alice);
        treasury.proposeTransfer(charlie, 10 ether, "Pay Charlie");

        vm.startPrank(alice);
        treasury.vote(0, true);

        vm.expectRevert("Already voted");
        treasury.vote(0, true);
        vm.stopPrank();
    }

    // --- Happy Path ---
    function testExecuteTransfer() public {
        vm.prank(alice);
        treasury.proposeTransfer(charlie, 10 ether, "Pay Charlie");

        vm.prank(alice);
        treasury.vote(0, true);
        vm.prank(bob);
        treasury.vote(0, false);

        vm.warp(block.timestamp + 3 days + 1);

        uint256 preBalance = charlie.balance;
        treasury.executeTransfer(0);

        (,,,,,,,, bool executed) = treasury.getProposal(0);
        assertTrue(executed, "Proposal should be marked executed");
        assertEq(charlie.balance, preBalance + 10 ether, "Charlie received funds");
    }

    // --- Edge Cases ---

    function testCannotExecuteEarly() public {
        vm.prank(alice);
        treasury.proposeTransfer(charlie, 10 ether, "Pay Charlie");

        vm.prank(alice);
        treasury.vote(0, true);

        vm.expectRevert("Voting ongoing");
        treasury.executeTransfer(0);
    }

    function testCannotExecuteIfRejected() public {
        vm.prank(alice);
        treasury.proposeTransfer(charlie, 10 ether, "Pay Charlie");

        token.mint(bob, 100 ether); 
        
        vm.prank(alice); 
        treasury.vote(0, true);
        
        vm.prank(bob); 
        treasury.vote(0, false);

        vm.warp(block.timestamp + 3 days + 1);

        vm.expectRevert("Proposal not approved");
        treasury.executeTransfer(0);
    }

    
    function testVulnerability_DoubleVoting() public {
        vm.prank(alice);
        treasury.proposeTransfer(charlie, 10 ether, "Attack Proposal");

        vm.prank(alice);
        treasury.vote(0, true);

        vm.prank(alice);
        token.transfer(bob, 100 ether);

        vm.prank(bob);
        treasury.vote(0, true);

        (,,,,, uint256 yesVotes,,,) = treasury.getProposal(0);

        
        console.log("Total Yes Votes:", yesVotes);
        console.log("Real Token Supply:", token.totalSupply());

        assertGt(yesVotes, token.totalSupply(), "VULNERABILITY: More votes than tokens exist!");
    }
}