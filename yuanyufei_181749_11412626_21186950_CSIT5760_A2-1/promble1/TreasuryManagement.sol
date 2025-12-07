// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Import ERC20 interface for token-weighted voting
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract TreasuryManagement {
    // Governance token contract for voting power calculation
    IERC20 public governanceToken;
    
    // Struct to represent a funding proposal
    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        uint256 endTime;
    }
    
    // Array to store all proposals
    Proposal[] public proposals;
    
    // Mapping to track voting status (proposalId => voter => voted)
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    
    // Treasury balance tracking
    uint256 public treasuryBalance;
    
    // Voting duration (e.g., 7 days)
    uint256 public constant VOTING_DURATION = 7 days;
    
    // Events for proposal lifecycle tracking
    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, address to, uint256 amount, string description);
    event VoteCast(uint256 indexed proposalId, address indexed voter, bool support, uint256 votingPower);
    event TransferExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event TreasuryDeposited(address indexed from, uint256 amount);
    
    // Constructor: initialize with governance token address
    constructor(address _governanceToken) {
        governanceToken = IERC20(_governanceToken);
    }
    
    // Allow contract to receive ETH
    receive() external payable {
        treasuryBalance += msg.value;
        emit TreasuryDeposited(msg.sender, msg.value);
    }
    
    // Create a new funding proposal
    function proposeTransfer(address to, uint256 amount, string memory description) external {
        require(amount <= treasuryBalance, "Insufficient treasury balance");
        require(amount > 0, "Amount must be greater than zero");
        require(to != address(0), "Invalid recipient address");
        
        uint256 proposalId = proposals.length;
        proposals.push(Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false,
            endTime: block.timestamp + VOTING_DURATION
        }));
        
        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
    }
    
    // Vote on a proposal with token-weighted voting power
    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        require(block.timestamp <= proposal.endTime, "Voting period has ended");
        require(!hasVoted[proposalId][msg.sender], "Already voted on this proposal");
        
        uint256 votingPower = governanceToken.balanceOf(msg.sender);
        require(votingPower > 0, "No voting power");
        
        hasVoted[proposalId][msg.sender] = true;
        
        if (support) {
            proposal.yesVotes += votingPower;
        } else {
            proposal.noVotes += votingPower;
        }
        
        emit VoteCast(proposalId, msg.sender, support, votingPower);
    }
    
    // Execute transfer if proposal passes
    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(block.timestamp > proposal.endTime, "Voting period not ended");
        
        uint256 totalVotes = proposal.yesVotes + proposal.noVotes;
        require(totalVotes > 0, "No votes cast");
        require(proposal.yesVotes * 100 > totalVotes * 50, "Majority not achieved");
        
        proposal.executed = true;
        treasuryBalance -= proposal.amount;
        payable(proposal.to).transfer(proposal.amount);
        
        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
    }
    
    // Get proposal details for display
    function getProposal(uint256 proposalId) external view returns (
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        bool executed,
        uint256 endTime
    ) {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.to,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.executed,
            proposal.endTime
        );
    }
    
    // Get total number of proposals
    function getProposalCount() external view returns (uint256) {
        return proposals.length;
    }
}