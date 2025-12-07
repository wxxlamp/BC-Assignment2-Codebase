// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Decentralized Treasury Management
 * @dev A contract for managing shared funds through token-weighted voting
 */
contract TreasuryManager {
    // Proposal structure
    struct Proposal {
        address proposer;          // Address of the proposer
        address recipient;         // Recipient address
        uint256 amount;            // Amount to transfer
        string description;        // Proposal description
        uint256 forVotes;          // Total votes in favor
        uint256 againstVotes;      // Total votes against
        uint256 startTime;         // Proposal start time
        uint256 endTime;           // Proposal end time
        bool executed;             // Whether proposal was executed
        mapping(address => bool) hasVoted; // Track if address has voted
    }
    
    // State variables
    address public immutable owner;
    uint256 public totalVotingPower; // Total voting power in the system
    uint256 public proposalCount;    // Counter for proposals
    uint256 public constant VOTING_DURATION = 7 days; // Voting period duration
    uint256 public constant QUORUM_THRESHOLD = 50;    // Majority threshold percentage
    
    // Voting power mapping
    mapping(address => uint256) public votingPower;
    
    // Proposals mapping
    mapping(uint256 => Proposal) public proposals;
    
    // Events
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address recipient,
        uint256 amount,
        string description
    );
    event Voted(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower
    );
    event ProposalExecuted(
        uint256 indexed proposalId,
        address indexed recipient,
        uint256 amount
    );
    event TreasuryFunded(
        address indexed from,
        uint256 amount
    );
    event VotingPowerUpdated(
        address indexed member,
        uint256 newPower
    );
    
    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this");
        _;
    }
    
    modifier onlyMember() {
        require(votingPower[msg.sender] > 0, "Only members can call this");
        _;
    }
    
    modifier validProposal(uint256 proposalId) {
        require(proposalId < proposalCount, "Invalid proposal ID");
        _;
    }
    
    modifier activeProposal(uint256 proposalId) {
        require(!proposals[proposalId].executed, "Proposal already executed");
        require(block.timestamp <= proposals[proposalId].endTime, "Voting period ended");
        _;
    }
    
    /**
     * @dev Constructor that initializes the contract
     */
    constructor() {
        owner = msg.sender;
        // Deployer gets initial voting power
        _updateVotingPower(msg.sender, 1000);
    }
    
    /**
     * @dev Function to receive Ether
     */
    receive() external payable {
        emit TreasuryFunded(msg.sender, msg.value);
    }
    
    /**
     * @dev Create a fund transfer proposal
     * @param to Recipient address
     * @param amount Amount to transfer
     * @param description Proposal description
     * @return proposalId The ID of the created proposal
     */
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external onlyMember returns (uint256) {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than 0");
        require(amount <= address(this).balance, "Insufficient treasury balance");
        require(bytes(description).length > 0, "Description cannot be empty");
        
        uint256 proposalId = proposalCount;
        Proposal storage newProposal = proposals[proposalId];
        
        newProposal.proposer = msg.sender;
        newProposal.recipient = to;
        newProposal.amount = amount;
        newProposal.description = description;
        newProposal.startTime = block.timestamp;
        newProposal.endTime = block.timestamp + VOTING_DURATION;
        newProposal.executed = false;
        newProposal.forVotes = 0;
        newProposal.againstVotes = 0;
        
        proposalCount++;
        
        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
        return proposalId;
    }
    
    /**
     * @dev Vote on a proposal
     * @param proposalId ID of the proposal to vote on
     * @param support Whether to support the proposal (true = for, false = against)
     */
    function vote(uint256 proposalId, bool support) 
        external 
        validProposal(proposalId)
        activeProposal(proposalId)
        onlyMember 
    {
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.hasVoted[msg.sender], "Already voted on this proposal");
        
        uint256 power = votingPower[msg.sender];
        require(power > 0, "No voting power");
        
        proposal.hasVoted[msg.sender] = true;
        
        if (support) {
            proposal.forVotes += power;
        } else {
            proposal.againstVotes += power;
        }
        
        emit Voted(proposalId, msg.sender, support, power);
        
        // Auto-execute if proposal meets passing criteria
        if (_isProposalPassing(proposalId)) {
            _executeProposal(proposalId);
        }
    }
    
    /**
     * @dev Execute a passed proposal
     * @param proposalId ID of the proposal to execute
     */
    function executeTransfer(uint256 proposalId) 
        external 
        validProposal(proposalId)
        onlyOwner
    {
        require(!proposals[proposalId].executed, "Proposal already executed");
        require(_isProposalPassing(proposalId), "Proposal did not pass");
        
        _executeProposal(proposalId);
    }
    
    /**
     * @dev Get proposal details
     * @param proposalId ID of the proposal
     * @return proposer Address of the proposer
     * @return recipient Recipient address
     * @return amount Transfer amount
     * @return description Proposal description
     * @return forVotes Votes in favor
     * @return againstVotes Votes against
     * @return startTime Proposal start time
     * @return endTime Proposal end time
     * @return executed Whether proposal was executed
     */
    function getProposal(uint256 proposalId) 
        external 
        view 
        validProposal(proposalId)
        returns (
            address proposer,
            address recipient,
            uint256 amount,
            string memory description,
            uint256 forVotes,
            uint256 againstVotes,
            uint256 startTime,
            uint256 endTime,
            bool executed
        )
    {
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.proposer,
            proposal.recipient,
            proposal.amount,
            proposal.description,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.startTime,
            proposal.endTime,
            proposal.executed
        );
    }
    
    /**
     * @dev Update member voting power (owner only)
     * @param member Address of the member
     * @param newPower New voting power for the member
     */
    function updateVotingPower(address member, uint256 newPower) external onlyOwner {
        require(member != address(0), "Invalid member address");
        _updateVotingPower(member, newPower);
    }
    
    /**
     * @dev Internal function to update voting power
     * @param member Address of the member
     * @param newPower New voting power
     */
    function _updateVotingPower(address member, uint256 newPower) internal {
        uint256 oldPower = votingPower[member];
        votingPower[member] = newPower;
        totalVotingPower = totalVotingPower - oldPower + newPower;
        
        emit VotingPowerUpdated(member, newPower);
    }
    
    /**
     * @dev Internal function to check if a proposal is passing
     * @param proposalId ID of the proposal to check
     * @return bool Whether the proposal is passing
     */
    function _isProposalPassing(uint256 proposalId) internal view returns (bool) {
        Proposal storage proposal = proposals[proposalId];
        
        if (totalVotingPower == 0) return false;
        
        uint256 quorum = (proposal.forVotes * 100) / totalVotingPower;
        return quorum > QUORUM_THRESHOLD;
    }
    
    /**
     * @dev Internal function to execute a proposal
     * @param proposalId ID of the proposal to execute
     */
    function _executeProposal(uint256 proposalId) internal {
        Proposal storage proposal = proposals[proposalId];
        
        require(address(this).balance >= proposal.amount, "Insufficient contract balance");
        
        proposal.executed = true;
        
        emit ProposalExecuted(proposalId, proposal.recipient, proposal.amount);

        (bool success, ) = proposal.recipient.call{value: proposal.amount}("");
        require(success, "Transfer failed");
    }
    
    /**
     * @dev Get the contract's treasury balance
     * @return Current balance of the treasury
     */
    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /**
     * @dev Get voting power of a member
     * @param member Address of the member
     * @return Voting power of the member
     */
    function getVotingPower(address member) external view returns (uint256) {
        return votingPower[member];
    }
}