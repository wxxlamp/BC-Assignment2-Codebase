// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract Treasury {
    address public admin;

    uint256 public totalVotingPower;
    mapping(address => uint256) public votingPower;

    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    mapping(uint256 => Proposal) public proposals;
    uint256 public proposalCount;

    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event ProposalCreated(uint256 proposalId, address to, uint256 amount, string description);
    event Voted(uint256 proposalId, address indexed voter, bool support, uint256 votingPower);
    event TransferExecuted(uint256 proposalId, address to, uint256 amount);
    event VotingPowerUpdated(address indexed member, uint256 oldPower, uint256 newPower);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    constructor() {
        admin = msg.sender;

        totalVotingPower = 100;
        votingPower[msg.sender] = totalVotingPower;
    }

    function setVotingPower(address member, uint256 power) external onlyAdmin {
        require(member != address(0), "Invalid member");

        uint256 oldPower = votingPower[member];

        totalVotingPower = totalVotingPower - oldPower + power;
        votingPower[member] = power;

        emit VotingPowerUpdated(member, oldPower, power);
    }

    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external {
        require(votingPower[msg.sender] > 0, "No voting power");
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be > 0");

        proposalCount++;
        proposals[proposalCount] = Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        });

        emit ProposalCreated(proposalCount, to, amount, description);
    }

    function vote(uint256 proposalId, bool support) external {
        require(votingPower[msg.sender] > 0, "No voting power");
        require(proposalId > 0 && proposalId <= proposalCount, "Invalid proposal");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Already executed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        hasVoted[proposalId][msg.sender] = true;

        uint256 power = votingPower[msg.sender];
        if (support) {
            proposal.yesVotes += power;
        } else {
            proposal.noVotes += power;
        }

        emit Voted(proposalId, msg.sender, support, power);
    }

    function executeTransfer(uint256 proposalId) external {
        require(proposalId > 0 && proposalId <= proposalCount, "Invalid proposal");
        Proposal storage proposal = proposals[proposalId];

        require(!proposal.executed, "Already executed");
        require(address(this).balance >= proposal.amount, "Insufficient funds");

        require(proposal.yesVotes * 2 > totalVotingPower, "Not enough yes votes");

        proposal.executed = true;

        (bool success, ) = proposal.to.call{value: proposal.amount}("");
        require(success, "Transfer failed");

        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
    }

    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        )
    {
        require(proposalId > 0 && proposalId <= proposalCount, "Invalid proposal");

        Proposal storage p = proposals[proposalId];
        return (p.to, p.amount, p.description, p.yesVotes, p.noVotes, p.executed);
    }

    receive() external payable {}
}
