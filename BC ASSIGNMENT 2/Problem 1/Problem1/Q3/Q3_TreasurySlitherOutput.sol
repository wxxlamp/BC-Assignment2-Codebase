// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract DAOTreasury {
    // ============================================================
    // State Variables
    // ============================================================
    
    address public immutable token;
    uint256 public constant PROPOSAL_DURATION = 7 days;
    
    struct PaymentProposal {
        address to;
        uint256 amount;
        string description;
        uint256 createdAt;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        mapping(address => bool) hasVoted;
    }
    
    PaymentProposal[] public proposals;
    uint256 public tokenSupply;
    mapping(address => uint256) public tokenBalances;
    
    // ============================================================
    // Events
    // ============================================================
    
    event ProposalCreated(uint256 proposalId, address indexed to, uint256 amount, string description);
    event Voted(uint256 proposalId, address indexed voter, bool support);
    event PaymentExecuted(uint256 proposalId, address indexed to, uint256 amount);
    
    // ============================================================
    // Modifiers
    // ============================================================
    
    modifier onlyTokenHolder() {
        require(tokenBalances[msg.sender] > 0, "Not a token holder");
        _;
    }
    
    modifier validProposal(uint256 proposalId) {
        require(proposalId < proposals.length, "Invalid proposal ID");
        _;
    }
    
    // ============================================================
    // Constructor
    // ============================================================
    
    constructor(address _token) {
        token = _token;
    }
    
    // ============================================================
    // Core Functions
    // ============================================================
    
    function createPaymentProposal(
        address to,
        uint256 amount,
        string calldata description
    ) external onlyTokenHolder returns (uint256) {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be positive");
        
        uint256 proposalId = proposals.length;
        
        PaymentProposal storage newProposal = proposals.push();
        newProposal.to = to;
        newProposal.amount = amount;
        newProposal.description = description;
        newProposal.createdAt = block.timestamp;
        
        emit ProposalCreated(proposalId, to, amount, description);
        return proposalId;
    }
    
    function vote(uint256 proposalId, bool support) 
        external 
        validProposal(proposalId) 
        onlyTokenHolder 
    {
        PaymentProposal storage p = proposals[proposalId];
        
        // Using block.timestamp with sufficient duration to minimize risks
        require(block.timestamp <= p.createdAt + PROPOSAL_DURATION, "Voting period expired");
        require(!p.hasVoted[msg.sender], "Already voted");
        
        p.hasVoted[msg.sender] = true;
        
        if (support) {
            p.yesVotes += tokenBalances[msg.sender];
        } else {
            p.noVotes += tokenBalances[msg.sender];
        }
        
        emit Voted(proposalId, msg.sender, support);
    }
    
    function executePayment(uint256 proposalId) 
        external 
        validProposal(proposalId) 
    {
        PaymentProposal storage p = proposals[proposalId];
        
        require(!p.executed, "Already executed");
        require(block.timestamp <= p.createdAt + PROPOSAL_DURATION, "Proposal expired");
        require(p.yesVotes * 2 > tokenSupply, "Insufficient yes votes to pass");
        require(address(this).balance >= p.amount, "Treasury insufficient");
        
        p.executed = true;
        
        // Using transfer for safer ETH transfers with limited gas
        // This prevents reentrancy and ensures predictable behavior
        payable(p.to).transfer(p.amount);
        
        emit PaymentExecuted(proposalId, p.to, p.amount);
    }
    
    // ============================================================
    // Token Management
    // ============================================================
    
    function updateTokenSupply(uint256 newSupply) external {
        // Implementation depends on your token integration
        tokenSupply = newSupply;
    }
    
    function updateTokenBalance(address holder, uint256 balance) external {
        // Implementation depends on your token integration
        tokenBalances[holder] = balance;
    }
    
    // Allow contract to receive ETH
    receive() external payable {}
    
    // ============================================================
    // View Functions
    // ============================================================
    
    function getProposalCount() external view returns (uint256) {
        return proposals.length;
    }
    
    function getProposal(uint256 proposalId) 
        external 
        view 
        validProposal(proposalId) 
        returns (
            address to,
            uint256 amount,
            string memory description,
            uint256 createdAt,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        ) 
    {
        PaymentProposal storage p = proposals[proposalId];
        return (
            p.to,
            p.amount,
            p.description,
            p.createdAt,
            p.yesVotes,
            p.noVotes,
            p.executed
        );
    }
    
    function getStatus(uint256 proposalId) 
        external 
        view 
        validProposal(proposalId) 
        returns (string memory) 
    {
        PaymentProposal storage p = proposals[proposalId];
        
        if (p.executed) {
            return "Executed";
        }
        
        // Using block.timestamp with awareness of minimal risks
        if (block.timestamp > p.createdAt + PROPOSAL_DURATION) {
            return "Expired";
        }
        
        return "Active";
    }
    
    function hasVoted(uint256 proposalId, address voter) 
        external 
        view 
        validProposal(proposalId) 
        returns (bool) 
    {
        return proposals[proposalId].hasVoted[voter];
    }
}