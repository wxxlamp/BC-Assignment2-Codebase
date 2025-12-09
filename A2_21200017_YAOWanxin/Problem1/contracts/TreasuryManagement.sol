// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title TreasuryManagement
 * @dev DAO treasury with token-weighted voting for fund transfers
 */
contract TreasuryManagement {
    // Proposal structure
    struct Proposal {
        address proposer;
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 creationTime;
        bool executed;
        mapping(address => bool) hasVoted;
    }
    
    // State variables
    mapping(uint256 => Proposal) public proposals;
    mapping(address => uint256) public votingPower;
    uint256 public totalVotingPower;
    uint256 public proposalCount;
    uint256 public constant VOTING_PERIOD = 5 minutes;
    uint256 public constant QUORUM_THRESHOLD = 50; // 50%
    
    // Events
    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, address to, uint256 amount, string description);
    event VoteCast(uint256 indexed proposalId, address indexed voter, bool support, uint256 votingPower);
    event TransferExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event VotingPowerUpdated(address indexed member, uint256 newPower);
    
    // Modifiers
    modifier onlyMember() {
        require(votingPower[msg.sender] > 0, "Only members with voting power can perform this action");
        _;
    }
    
    modifier validProposal(uint256 proposalId) {
        require(proposalId < proposalCount, "Invalid proposal ID");
        _;
    }
    
    modifier votingActive(uint256 proposalId) {
        require(block.timestamp <= proposals[proposalId].creationTime + VOTING_PERIOD, "Voting period has ended");
        require(!proposals[proposalId].executed, "Proposal already executed");
        _;
    }
    
    /**
     * @dev Initialize treasury with initial voting power for deployer
     */
    constructor() {
        // Give deployer initial voting power
        _updateVotingPower(msg.sender, 1000);
    }
    
    /**
     * @dev Create a new transfer proposal
     * @param to Recipient address
     * @param amount Amount to transfer
     * @param description Purpose of the transfer
     * @return proposalId The ID of the created proposal
     */
    function proposeTransfer(address to, uint256 amount, string memory description) 
        external 
        onlyMember 
        returns (uint256 proposalId) 
    {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than 0");
        require(bytes(description).length > 0, "Description cannot be empty");
        require(address(this).balance >= amount, "Insufficient treasury funds");
        
        proposalId = proposalCount++;
        Proposal storage newProposal = proposals[proposalId];
        
        newProposal.proposer = msg.sender;
        newProposal.to = to;
        newProposal.amount = amount;
        newProposal.description = description;
        newProposal.creationTime = block.timestamp;
        
        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
    }
    
    /**
     * @dev Vote on a proposal
     * @param proposalId ID of the proposal to vote on
     * @param support True for yes, false for no
     */
    function vote(uint256 proposalId, bool support) 
        external 
        validProposal(proposalId) 
        votingActive(proposalId) 
        onlyMember 
    {
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.hasVoted[msg.sender], "Already voted on this proposal");
        
        uint256 power = votingPower[msg.sender];
        
        if (support) {
            proposal.yesVotes += power;
        } else {
            proposal.noVotes += power;
        }
        
        proposal.hasVoted[msg.sender] = true;
        
        emit VoteCast(proposalId, msg.sender, support, power);
    }
    
    /**
     * @dev Execute a successful transfer proposal
     * @param proposalId ID of the proposal to execute
     */
    function executeTransfer(uint256 proposalId) external validProposal(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        
        // Checks
        require(!proposal.executed, "Proposal already executed");
        require(block.timestamp > proposal.creationTime + VOTING_PERIOD, "Voting period not ended");
        
        uint256 totalVotes = proposal.yesVotes + proposal.noVotes;
        uint256 yesPercentage = (proposal.yesVotes * 100) / totalVotes;
        
        require(yesPercentage > QUORUM_THRESHOLD, "Proposal did not pass quorum threshold");
        require(address(this).balance >= proposal.amount, "Insufficient treasury funds");
        
        // Effects
        proposal.executed = true;
        
        // Emit event before external call
        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
        
        // Interactions
        payable(proposal.to).transfer(proposal.amount);
    }
    
    // /**
    //  * @dev Get proposal details
    //  * @param proposalId ID of the proposal
    //  * @return All proposal details
    //  */
    function getProposal(uint256 proposalId) 
        external 
        view 
        validProposal(proposalId) 
        returns (
            address proposer,
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            uint256 creationTime,
            bool executed
        ) 
    {
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.proposer,
            proposal.to,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.creationTime,
            proposal.executed
        );
    }
    
    /**
     * @dev Update voting power for a member (in real DAO, this would be based on token balance)
     * @param member Address to update
     * @param newPower New voting power
     */
    function updateVotingPower(address member, uint256 newPower) external {
        // In a real implementation, this would have access control
        // For this assignment, I just make it publicly callable but emit event
        _updateVotingPower(member, newPower);
    }
    
    function _updateVotingPower(address member, uint256 newPower) internal {
        require(member != address(0), "Invalid member address");
        
        totalVotingPower = totalVotingPower - votingPower[member] + newPower;
        votingPower[member] = newPower;
        
        emit VotingPowerUpdated(member, newPower);
    }
    
    /**
     * @dev Receive Ether to fund treasury
     */
    receive() external payable {}
    
    /**
     * @dev Get treasury balance
     * @return Current Ether balance
     */
    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }
}