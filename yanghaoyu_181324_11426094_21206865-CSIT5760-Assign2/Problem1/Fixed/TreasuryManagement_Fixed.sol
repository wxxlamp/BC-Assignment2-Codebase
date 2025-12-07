// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
contract TreasuryManagement {
    // Struct Definitions
    /**
     * @dev Proposal structure
     * @param to Recipient address of funds
     * @param amount Transfer amount (in Wei)
     * @param description Proposal description
     * @param proposer Address of the proposer
     * @param createdAt Proposal creation timestamp
     * @param executableAt Timestamp when the proposal can be executed (24h after creation)
     * @param yesVotes Weighted yes votes
     * @param noVotes Weighted no votes
     * @param executed Whether the proposal is executed
     */
    struct Proposal {
        address to;
        uint256 amount;
        string description;
        address proposer;
        uint256 createdAt;
        uint256 executableAt; // New: Timelock timestamp (fix V4)
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }
    // State Variables
    Proposal[] private _proposals; // Array of proposals
    uint256 public nextProposalId; // Next proposal ID (starts at 0)
    uint256 public constant TIME_LOCK_DURATION = 24 hours; // New: 24h timelock (fix V4)
    
    // Voting power: address → weight (simplified: initially assignable by admin)
    mapping(address => uint256) private _votingPower;
    // Voting record: proposal ID → address → has voted
    mapping(uint256 => mapping(address => bool)) private _hasVoted;
    // Total voting power (for 50% threshold calculation)
    uint256 public totalVotingPower;
    // Events
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 amount,
        string description,
        uint256 timestamp,
        uint256 executableAt
    );
    event Voted(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower,
        uint256 timestamp
    );
    event TransferExecuted(
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount,
        uint256 timestamp
    );
    // Modifiers
    /**
     * @dev Ensures the proposal exists and is not executed
     * @param proposalId ID of the proposal
     */
    modifier validProposal(uint256 proposalId) {
        require(proposalId < nextProposalId, "Treasury: Proposal does not exist");
        require(!_proposals[proposalId].executed, "Treasury: Proposal already executed");
        _;
    }
    /**
     * @dev Ensures the caller has voting power
     */
    modifier hasVotingPower() {
        require(_votingPower[msg.sender] > 0, "Treasury: No voting power");
        _;
    }
    // Constructor
    /**
     * @dev Initialization: deployer gets initial voting power (extensible to batch assignment)
     * @param initialVotingPower Initial voting power for deployer
     */
    constructor(uint256 initialVotingPower) {
        require(initialVotingPower > 0, "Treasury: Initial voting power must be positive");
        _votingPower[msg.sender] = initialVotingPower;
        totalVotingPower = initialVotingPower;
    }
    // Core Functions
    /**
     * @dev Creates a fund transfer proposal (any member with voting power)
     * @param to Recipient address
     * @param amount Transfer amount (in Wei)
     * @param description Proposal description
     * @return proposalId ID of the new proposal
     */
    function proposeTransfer(
        address to,
        uint256 amount,
        string calldata description
    ) external hasVotingPower returns (uint256) {
        require(to != address(0), "Treasury: Zero address invalid");
        require(amount > 0, "Treasury: Amount must be positive");
        require(bytes(description).length > 0 && bytes(description).length <= 500, "Treasury: Invalid description length");
        require(address(this).balance >= amount, "Treasury: Insufficient treasury balance");
        uint256 proposalId = nextProposalId;
        unchecked {
            nextProposalId++;
        }
        uint256 executableAt = block.timestamp + TIME_LOCK_DURATION; // Set timelock (fix V4)
        _proposals.push(Proposal({
            to: to,
            amount: amount,
            description: description,
            proposer: msg.sender,
            createdAt: block.timestamp,
            executableAt: executableAt,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        }));
        emit ProposalCreated(
            proposalId,
            msg.sender,
            to,
            amount,
            description,
            block.timestamp,
            executableAt
        );
        return proposalId;
    }
    /**
     * @dev Votes on a proposal (one vote per address)
     * @param proposalId ID of the proposal
     * @param support Vote for (true) / against (false)
     */
    function vote(uint256 proposalId, bool support) external hasVotingPower validProposal(proposalId) {
        require(!_hasVoted[proposalId][msg.sender], "Treasury: Already voted");
        uint256 voterPower = _votingPower[msg.sender];
        Proposal storage proposal = _proposals[proposalId];
        if (support) {
            unchecked {
                proposal.yesVotes += voterPower;
            }
        } else {
            unchecked {
                proposal.noVotes += voterPower;
            }
        }
        _hasVoted[proposalId][msg.sender] = true;
        emit Voted(
            proposalId,
            msg.sender,
            support,
            voterPower,
            block.timestamp
        );
    }
    /**
     * @dev Executes a proposal (requires ≥50% yes votes and timelock expiration)
     * @param proposalId ID of the proposal
     */
    function executeTransfer(uint256 proposalId) external validProposal(proposalId) {
        Proposal storage proposal = _proposals[proposalId];
        // Verify timelock expiration (fix V4)
        require(block.timestamp >= proposal.executableAt, "Treasury: Time lock not expired");
        uint256 totalVotes = proposal.yesVotes + proposal.noVotes;
        // Verify: yes votes > 50% of total voting power (avoids tie)
        require(proposal.yesVotes > totalVotingPower / 2, "Treasury: Proposal not approved");
        require(address(this).balance >= proposal.amount, "Treasury: Insufficient treasury balance");
        // Mark as executed
        proposal.executed = true;
        // Transfer funds
        (bool transferSuccess, ) = proposal.to.call{value: proposal.amount}("");
        require(transferSuccess, "Treasury: Transfer failed");
        emit TransferExecuted(
            proposalId,
            proposal.to,
            proposal.amount,
            block.timestamp
        );
    }
    // Management Functions (Extended)
    /**
     * @dev Grants voting power (only initial admin; extensible to DAO vote)
     * @param account Target address
     * @param power Voting power to grant
     */
    function grantVotingPower(address account, uint256 power) external {
        require(msg.sender == _proposals[0].proposer, "Treasury: Only initial admin"); // Simplified: only deployer
        require(account != address(0), "Treasury: Zero address invalid");
        require(power > 0, "Treasury: Power must be positive");
        unchecked {
            _votingPower[account] += power;
            totalVotingPower += power;
        }
    }
    // Query Functions
    /**
     * @dev Gets proposal details
     * @param proposalId ID of the proposal
     * @return Complete proposal information
     */
    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        require(proposalId < nextProposalId, "Treasury: Proposal does not exist");
        return _proposals[proposalId];
    }
    /**
     * @dev Queries voting power of an address
     * @param account Address to query
     * @return Voting weight
     */
    function getVotingPower(address account) external view returns (uint256) {
        return _votingPower[account];
    }
    /**
     * @dev Receives DAO fund donations
     */
    receive() external payable {}
}