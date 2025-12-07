// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract DAOTreasury {
    struct Proposal {
        address to;              // Recipient of funds
        uint256 amount;          // Transfer amount (Wei)
        string description;      // Proposal details
        uint256 forVotes;        // Votes in favor
        uint256 againstVotes;    // Votes against
        bool executed;           // Execution status
        mapping(address => bool) hasVoted; // Track voter participation
    }
    
    mapping(uint256 => Proposal) public proposals;
    uint256 public nextProposalId; // Auto-incrementing proposal ID
    mapping(address => bool) public isMember; // DAO members list
    
    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, address to, uint256 amount);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support);
    event TransferExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    
    modifier onlyMember() {
        require(isMember[msg.sender], "Only DAO members");
        _;
    }
    
    modifier validProposal(uint256 proposalId) {
        require(proposalId < nextProposalId, "Proposal does not exist");
        require(!proposals[proposalId].executed, "Already executed");
        _;
    }
    
    constructor() {
        isMember[msg.sender] = true;
    }
    
    function addMember(address member) external onlyMember {
        require(member != address(0), "Zero address invalid");
        require(!isMember[member], "Already a member");
        isMember[member] = true;
    }
    
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external onlyMember returns (uint256) {
        require(to != address(0), "Zero address invalid");
        require(amount > 0, "Amount must be > 0");
        require(bytes(description).length > 0, "Description required");
        require(address(this).balance >= amount, "Insufficient treasury balance");
        
        uint256 proposalId = nextProposalId++;
        Proposal storage proposal = proposals[proposalId];
        proposal.to = to;
        proposal.amount = amount;
        proposal.description = description;
        
        emit ProposalCreated(proposalId, msg.sender, to, amount);
        return proposalId;
    }
    
    function vote(uint256 proposalId, bool support) external onlyMember validProposal(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.hasVoted[msg.sender], "Already voted");
        
        if (support) {
            proposal.forVotes++;
        } else {
            proposal.againstVotes++;
        }
        proposal.hasVoted[msg.sender] = true;
        
        emit Voted(proposalId, msg.sender, support);
    }
    
    /**
     * Fix: Move TransferExecuted event before transfer
     * Reason: proposal.executed is set to true before transfer (state modification completed), trigger event first then external call, complying with reentrancy protection best practices
     */
    function executeTransfer(uint256 proposalId) external validProposal(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        uint256 totalVotes = proposal.forVotes + proposal.againstVotes;
        
        require(totalVotes > 0, "No votes cast");
        require(proposal.forVotes > totalVotes / 2, "Majority not reached");
        
        // Step 1: Mark proposal as executed (modify state first)
        proposal.executed = true;
        // Step 2: Emit event (trigger event first)
        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
        // Step 3: Execute external transfer (execute external call last)
        payable(proposal.to).transfer(proposal.amount);
    }
    
    receive() external payable {}
    
    function getProposal(uint256 proposalId) external view validProposal(proposalId) returns (
        address to,
        uint256 amount,
        string memory description,
        uint256 forVotes,
        uint256 againstVotes,
        bool executed
    ) {
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.to,
            proposal.amount,
            proposal.description,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.executed
        );
    }
}