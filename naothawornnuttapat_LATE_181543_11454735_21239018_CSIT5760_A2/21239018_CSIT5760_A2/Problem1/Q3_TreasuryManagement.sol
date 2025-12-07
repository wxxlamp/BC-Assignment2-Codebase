// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

contract DAOTreasury {
    address public immutable admin;

    mapping(address => uint256) public votingPower;
    uint256 public totalVotingPower;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    struct Proposal {
        address payable recipient;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed; // To keep track if the proposal is executed
    }

    Proposal[] public proposals;

    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, address indexed recipient, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 yesVotes, uint256 noVotes);
    event TransferExecuted(uint256 indexed proposalId, address indexed recipient, uint256 amount);
    event VotingPowerUpdated(address indexed member, uint256 oldPower, uint256 newPower);
    event TotalVotingPowerRecomputed(uint256 oldTotal, uint256 newTotal);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    constructor() {
        admin = msg.sender;
        votingPower[msg.sender] = 50;
        totalVotingPower = 50;
    }

    receive() external payable {}

    function proposeTransfer(address payable to, uint256 amount, string memory description) external {
        require(amount <= address(this).balance, "Insufficient funds in treasury");

        Proposal memory newProposal = Proposal(
            to,
            amount,
            description,
            0,
            0,
            false
        );
        
        uint256 proposalId = proposals.length;
        proposals.push(newProposal);

        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
    }

    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Cannot vote on an executed proposal");
        require(votingPower[msg.sender] > 0, "Only members with voting power can vote");
        require(!hasVoted[proposalId][msg.sender], "Member already voted on this proposal");

        uint256 weight = votingPower[msg.sender];
        hasVoted[proposalId][msg.sender] = true;

        if (support) {
            proposal.yesVotes += weight;
        } else {
            proposal.noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, proposal.yesVotes, proposal.noVotes);
    }

    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");

        // Check conditions before transfer executed
        require(totalVotingPower > 0, "Total voting power must be set up");
        require(proposal.yesVotes * 2 > totalVotingPower, "Proposal has not reached 50%+ consensus");
        require(address(this).balance >= proposal.amount, "Insufficient treasury balance for execution");

        proposal.executed = true;

        uint256 amount = proposal.amount;
        address payable recipient = proposal.recipient;
        
        // Clear the amount from proposal to prevent reentrancy
        proposal.amount = 0;

        // Add gas limit
        (bool success, ) = recipient.call{value: amount, gas: 50000}("");
        require(success, "Transfer failed");

        emit TransferExecuted(proposalId, proposal.recipient, proposal.amount);
    }

    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address recipient,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        )
    {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];

        return (
            proposal.recipient,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.executed
        );
    }
    
    function setVotingPower(address member, uint256 newPower) external onlyAdmin {
        uint256 oldPower = votingPower[member];

        // Update new total voting power
        uint256 oldTotal = totalVotingPower;
        totalVotingPower = oldTotal - oldPower + newPower;

        votingPower[member] = newPower;

        emit VotingPowerUpdated(member, oldPower, newPower);
        emit TotalVotingPowerRecomputed(oldTotal, totalVotingPower);
    }
}
