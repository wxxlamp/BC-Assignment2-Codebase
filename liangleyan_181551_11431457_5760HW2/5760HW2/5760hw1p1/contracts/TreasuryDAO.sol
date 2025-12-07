// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract TreasuryDAO {
    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(address => uint256) public votingPower;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    uint256 public proposalCount;
    uint256 public totalVotingPower;

    event ProposalCreated(uint256 id, address proposer, address to, uint256 amount, string description);
    event Voted(uint256 id, address voter, bool support, uint256 weight);
    event TransferExecuted(uint256 id, address to, uint256 amount);

    constructor() payable {
        votingPower[msg.sender] = 100; // Initial token/vote allocation
        totalVotingPower = 100;
    }

    receive() external payable {}

    function proposeTransfer(address to, uint256 amount, string memory description) external {
        require(votingPower[msg.sender] > 0, "Not a member");

        proposals[proposalCount] = Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        });

        emit ProposalCreated(proposalCount, msg.sender, to, amount, description);
        proposalCount++;
    }

    function vote(uint256 id, bool support) external {
        require(votingPower[msg.sender] > 0, "No voting power");
        require(!hasVoted[id][msg.sender], "Already voted");

        Proposal storage p = proposals[id];

        hasVoted[id][msg.sender] = true;

        uint256 weight = votingPower[msg.sender];
        if (support) p.yesVotes += weight;
        else p.noVotes += weight;

        emit Voted(id, msg.sender, support, weight);
    }

    function executeTransfer(uint256 id) external {
        Proposal storage p = proposals[id];

        require(!p.executed, "Already executed");
        require(p.yesVotes * 2 > totalVotingPower, "Not enough yes votes");
        require(address(this).balance >= p.amount, "Insufficient treasury");

        p.executed = true;
        payable(p.to).transfer(p.amount);

        emit TransferExecuted(id, p.to, p.amount);
    }

    function getProposal(uint256 id)
        external
        view
        returns (address, uint256, string memory, uint256, uint256, bool)
    {
        Proposal storage p = proposals[id];
        return (p.to, p.amount, p.description, p.yesVotes, p.noVotes, p.executed);
    }
}
