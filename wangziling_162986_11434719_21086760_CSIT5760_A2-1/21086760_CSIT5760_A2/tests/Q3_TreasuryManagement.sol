// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

/// @title Decentralized Treasury Management
/// @notice DAO treasury with token-weighted voting for fund transfers
contract TreasuryManagement {
    
    // --- State Variables ---
    address public owner;
    uint256 public totalVotingPower;
    
    mapping(address => uint256) public votingPower;
    
    struct Proposal {
        uint256 id;
        address payable to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        mapping(address => bool) hasVoted;
    }
    
    mapping(uint256 => Proposal) public proposals;
    uint256 public nextProposalId;
    
    // --- Events ---
    event VotingPowerAssigned(address indexed member, uint256 power);
    event ProposalCreated(uint256 indexed proposalId, address indexed to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event FundsReceived(address indexed from, uint256 amount);
    
    // --- Constructor ---
    constructor() payable {
        owner = msg.sender;
        // Assign initial voting power to deployer
        votingPower[msg.sender] = 100;
        totalVotingPower = 100;
        emit VotingPowerAssigned(msg.sender, 100);
    }
    
    // Allow contract to receive Ether
    receive() external payable {
        emit FundsReceived(msg.sender, msg.value);
    }
    
    // --- Admin: Assign Voting Power ---
    /// @notice Owner can assign voting power to members
    function assignVotingPower(address member, uint256 power) external {
        require(msg.sender == owner, "not owner");
        require(member != address(0), "zero addr");
        require(power > 0, "zero power");
        
        // Adjust total voting power
        totalVotingPower = totalVotingPower - votingPower[member] + power;
        votingPower[member] = power;
        
        emit VotingPowerAssigned(member, power);
    }
    
    // --- Proposal Creation ---
    /// @notice Any member can propose a transfer
    function proposeTransfer(address payable to, uint256 amount, string memory description) external {
        require(votingPower[msg.sender] > 0, "no voting power");
        require(to != address(0), "zero addr");
        require(amount > 0, "zero amount");
        require(amount <= address(this).balance, "insufficient balance");
        require(bytes(description).length > 0, "empty description");
        
        uint256 proposalId = nextProposalId++;
        Proposal storage p = proposals[proposalId];
        p.id = proposalId;
        p.to = to;
        p.amount = amount;
        p.description = description;
        p.executed = false;
        
        emit ProposalCreated(proposalId, to, amount, description);
    }
    
    // --- Voting ---
    /// @notice Vote on a proposal (true = support, false = oppose)
    function vote(uint256 proposalId, bool support) external {
        require(votingPower[msg.sender] > 0, "no voting power");
        Proposal storage p = proposals[proposalId];
        require(proposalId < nextProposalId, "invalid proposal");
        require(!p.executed, "already executed");
        require(!p.hasVoted[msg.sender], "already voted");
        
        p.hasVoted[msg.sender] = true;
        uint256 weight = votingPower[msg.sender];
        
        if (support) {
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }
        
        emit Voted(proposalId, msg.sender, support, weight);
    }
    
    // --- Execution ---
    /// @notice Execute a proposal if it has >50% yes votes
    function executeTransfer(uint256 proposalId) external {
        Proposal storage p = proposals[proposalId];
        require(proposalId < nextProposalId, "invalid proposal");
        require(!p.executed, "already executed");
        
        // Check if proposal passed (>50% of total voting power voted yes)
        require(p.yesVotes * 2 > totalVotingPower, "not enough yes votes");
        
        p.executed = true;
        
        // Transfer funds
        (bool success, ) = p.to.call{value: p.amount}("");
        require(success, "transfer failed");
        
        emit ProposalExecuted(proposalId, p.to, p.amount);
    }
    
    // --- Queries ---
    /// @notice Get proposal details
    function getProposal(uint256 proposalId) external view returns (
        uint256 id,
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        bool executed
    ) {
        require(proposalId < nextProposalId, "invalid proposal");
        Proposal storage p = proposals[proposalId];
        return (p.id, p.to, p.amount, p.description, p.yesVotes, p.noVotes, p.executed);
    }
    
    /// @notice Get treasury balance
    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /// @notice Check if address has voted on a proposal
    function hasVoted(uint256 proposalId, address voter) external view returns (bool) {
        return proposals[proposalId].hasVoted[voter];
    }
}
