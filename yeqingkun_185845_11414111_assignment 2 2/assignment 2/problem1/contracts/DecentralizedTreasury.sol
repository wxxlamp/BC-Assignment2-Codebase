// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title DecentralizedTreasury
 * @dev DAO treasury management system with token-weighted voting
 * @notice Allows members to propose transfers and vote, auto-executes when majority approves
 */
contract DecentralizedTreasury {
    // Proposal struct
    struct Proposal {
        uint256 id;
        address proposer;
        address payable recipient;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        uint256 createdAt;
        mapping(address => bool) hasVoted;
    }
    
    // State variables
    address public owner;
    uint256 public proposalCount;
    uint256 public totalVotingPower;
    
    // Voting power for each member
    mapping(address => uint256) public votingPower;
    
    // Proposal mapping
    mapping(uint256 => Proposal) public proposals;
    
    // Execution threshold (50% + 1)
    uint256 public constant EXECUTION_THRESHOLD_PERCENT = 50;
    
    // Events
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed recipient,
        uint256 amount,
        string description,
        uint256 timestamp
    );
    
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower,
        uint256 timestamp
    );
    
    event ProposalExecuted(
        uint256 indexed proposalId,
        address indexed recipient,
        uint256 amount,
        uint256 timestamp
    );
    
    event VotingPowerAssigned(
        address indexed member,
        uint256 power,
        uint256 timestamp
    );
    
    event FundsReceived(
        address indexed from,
        uint256 amount,
        uint256 timestamp
    );
    
    /**
     * @dev Constructor initializes treasury
     */
    constructor() {
        owner = msg.sender;
        // Assign initial voting power to deployer
        votingPower[msg.sender] = 100;
        totalVotingPower = 100;
        
        emit VotingPowerAssigned(msg.sender, 100, block.timestamp);
    }
    
    /**
     * @dev Modifier: Check if caller has voting power
     */
    modifier hasMembership() {
        require(votingPower[msg.sender] > 0, "No voting power");
        _;
    }
    
    /**
     * @dev Modifier: Only owner can access
     */
    modifier onlyOwner() {
        require(msg.sender == owner, "Unauthorized: Only owner");
        _;
    }
    
    /**
     * @dev Allow contract to receive Ether
     */
    receive() external payable {
        emit FundsReceived(msg.sender, msg.value, block.timestamp);
    }
    
    /**
     * @dev Assign voting power to member (only owner can call)
     * @param member Member address
     * @param power Voting power to assign
     */
    function assignVotingPower(address member, uint256 power) external onlyOwner {
        require(member != address(0), "Invalid member address");
        require(power > 0, "Power must be greater than zero");
        
        uint256 oldPower = votingPower[member];
        votingPower[member] = power;
        
        // Update total voting power
        if (power > oldPower) {
            totalVotingPower += (power - oldPower);
        } else {
            totalVotingPower -= (oldPower - power);
        }
        
        emit VotingPowerAssigned(member, power, block.timestamp);
    }
    
    /**
     * @dev Create new funding proposal
     * @param to Recipient address
     * @param amount Transfer amount (Wei)
     * @param description Purpose of transfer
     * @return proposalId Created proposal ID
     */
    function proposeTransfer(
        address payable to,
        uint256 amount,
        string memory description
    ) external hasMembership returns (uint256) {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than zero");
        require(amount <= address(this).balance, "Insufficient treasury balance");
        require(bytes(description).length > 0, "Description cannot be empty");
        require(bytes(description).length <= 500, "Description too long");
        
        uint256 proposalId = proposalCount++;
        Proposal storage newProposal = proposals[proposalId];
        
        newProposal.id = proposalId;
        newProposal.proposer = msg.sender;
        newProposal.recipient = to;
        newProposal.amount = amount;
        newProposal.description = description;
        newProposal.yesVotes = 0;
        newProposal.noVotes = 0;
        newProposal.executed = false;
        newProposal.createdAt = block.timestamp;
        
        emit ProposalCreated(
            proposalId,
            msg.sender,
            to,
            amount,
            description,
            block.timestamp
        );
        
        return proposalId;
    }
    
    /**
     * @dev Vote on proposal
     * @param proposalId Proposal ID to vote on
     * @param support True for yes, false for no
     */
    function vote(uint256 proposalId, bool support) external hasMembership {
        require(proposalId < proposalCount, "Proposal does not exist");
        
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(!proposal.hasVoted[msg.sender], "Already voted");
        
        uint256 voterPower = votingPower[msg.sender];
        proposal.hasVoted[msg.sender] = true;
        
        if (support) {
            proposal.yesVotes += voterPower;
        } else {
            proposal.noVotes += voterPower;
        }
        
        emit VoteCast(
            proposalId,
            msg.sender,
            support,
            voterPower,
            block.timestamp
        );
    }
    
    /**
     * @dev Execute proposal if threshold reached
     * @param proposalId Proposal ID to execute
     */
    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposalCount, "Proposal does not exist");
        
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(address(this).balance >= proposal.amount, "Insufficient treasury balance");
        
        // Check if proposal has majority approval (>50% of total voting power)
        uint256 threshold = (totalVotingPower * EXECUTION_THRESHOLD_PERCENT) / 100;
        require(proposal.yesVotes > threshold, "Proposal not approved");
        
        // Mark as executed before transfer (reentrancy protection)
        proposal.executed = true;
        
        // Execute transfer
        (bool success, ) = proposal.recipient.call{value: proposal.amount}("");
        require(success, "Transfer failed");
        
        emit ProposalExecuted(
            proposalId,
            proposal.recipient,
            proposal.amount,
            block.timestamp
        );
    }
    
    /**
     * @dev Return proposal details
     * @param proposalId Proposal ID
     * @return id Proposal ID
     * @return proposer Proposer address
     * @return recipient Recipient address
     * @return amount Transfer amount
     * @return description Proposal description
     * @return yesVotes Total yes votes
     * @return noVotes Total no votes
     * @return executed Whether executed
     * @return createdAt Creation timestamp
     */
    function getProposal(uint256 proposalId) external view returns (
        uint256 id,
        address proposer,
        address recipient,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        bool executed,
        uint256 createdAt
    ) {
        require(proposalId < proposalCount, "Proposal does not exist");
        
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.id,
            proposal.proposer,
            proposal.recipient,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.executed,
            proposal.createdAt
        );
    }
    
    /**
     * @dev Check if address has voted on proposal
     * @param proposalId Proposal ID
     * @param voter Address to check
     * @return True if address has voted
     */
    function hasVoted(uint256 proposalId, address voter) external view returns (bool) {
        require(proposalId < proposalCount, "Proposal does not exist");
        return proposals[proposalId].hasVoted[voter];
    }
    
    /**
     * @dev Return treasury balance
     * @return Balance (Wei)
     */
    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /**
     * @dev Return voting statistics for proposal
     * @param proposalId Proposal ID
     * @return yesVotes Total yes votes
     * @return noVotes Total no votes
     * @return totalPower Total voting power in DAO
     * @return approvalPercentage Approval percentage
     */
    function getVotingStats(uint256 proposalId) external view returns (
        uint256 yesVotes,
        uint256 noVotes,
        uint256 totalPower,
        uint256 approvalPercentage
    ) {
        require(proposalId < proposalCount, "Proposal does not exist");
        
        Proposal storage proposal = proposals[proposalId];
        uint256 percentage = totalVotingPower > 0 
            ? (proposal.yesVotes * 100) / totalVotingPower 
            : 0;
        
        return (
            proposal.yesVotes,
            proposal.noVotes,
            totalVotingPower,
            percentage
        );
    }
}
