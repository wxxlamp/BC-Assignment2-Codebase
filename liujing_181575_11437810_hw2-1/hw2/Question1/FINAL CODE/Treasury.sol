// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract Treasury {
     struct Proposal {
        address proposer; 
        address to; 
        uint256 amount; 
        string description; 
        uint256 yesVotes; 
        uint256 noVotes; 
        mapping(address => bool) hasVoted; 
        bool executed; 
    } 

    ERC20 public votingToken;
    Proposal[] public proposals;
    uint256 public totalVotingPower;

    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, address to, uint256 amount);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 votingPower);
    event TransferExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);

    constructor(address _votingToken) {
        votingToken = ERC20(_votingToken);
        totalVotingPower = votingToken.totalSupply();
    }

    function proposeTransfer(address to, uint256 amount, string memory description) external {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be positive");
        require(votingToken.balanceOf(msg.sender) > 0, "Only token holders can propose");

        Proposal storage newProposal = proposals.push();
        newProposal.proposer = msg.sender;
        newProposal.to = to;
        newProposal.amount = amount;
        newProposal.description = description;
        newProposal.executed = false;

        uint256 proposalId = proposals.length - 1;
        emit ProposalCreated(proposalId, msg.sender, to, amount);
    }

    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.hasVoted[msg.sender], "Already voted");
        require(!proposal.executed, "Proposal already executed");

        uint256 voterPower = votingToken.balanceOf(msg.sender);
        require(voterPower > 0, "No voting power");

        if (support) {
            proposal.yesVotes += voterPower;
        } else {
            proposal.noVotes += voterPower;
        }
        proposal.hasVoted[msg.sender] = true;

        emit Voted(proposalId, msg.sender, support, voterPower);
    }

    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(address(this).balance >= proposal.amount, "Insufficient treasury funds");

        require(proposal.yesVotes > totalVotingPower / 2, "Not enough yes votes");

        (bool success, ) = proposal.to.call{value: proposal.amount}("");
        require(success, "Transfer failed");

        proposal.executed = true;
        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
    }

    function getProposal(uint256 proposalId) external view returns (
        address proposer,
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        bool executed
    ) {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.proposer,
            proposal.to,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.executed
        );
    }

    receive() external payable {}
}