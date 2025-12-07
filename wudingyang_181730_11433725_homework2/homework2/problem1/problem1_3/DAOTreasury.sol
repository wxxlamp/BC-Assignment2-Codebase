// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title Decentralized DAO treasury with token-weighted voting and auto-executed transfers
contract DAOTreasury is AccessControl, ReentrancyGuard { // ← 继承 ReentrancyGuard
    /// Proposal status: PENDING (voting open), PASSED (voted yes), EXECUTED (funds sent), FAILED (voted no)
    enum ProposalStatus { PENDING, PASSED, EXECUTED, FAILED }

    /// Proposal structure: stores details, votes, and voting status
    struct Proposal {
        address proposer;       // Address of the proposal creator
        address to;             // Recipient of the proposed fund transfer
        uint256 amount;         // Proposed transfer amount (in Wei)
        string description;     // Proposal purpose/description
        uint256 yesVotes;       // Total voting power for the proposal
        uint256 noVotes;        // Total voting power against the proposal
        ProposalStatus status;  // Current status of the proposal
        mapping(address => bool) hasVoted; // Tracks addresses that have voted (prevents double-voting)
    }

    /// ERC20 token used for voting (voting power = token balance)
    ERC20 public immutable votingToken;
    /// Counter for proposal IDs (ensures unique IDs for each proposal)
    uint256 private _proposalIdCounter;
    /// Maps proposal ID to Proposal details
    mapping(uint256 => Proposal) private _proposals;
    /// Proposal passes if yes votes > 50% of total votes
    uint256 public constant PASS_THRESHOLD = 50;

    /// Emitted when a new proposal is created (for audit tracking)
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address to,
        uint256 amount,
        string description
    );
    /// Emitted when a vote is cast (records voter, stance, and voting power)
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower
    );
    /// Emitted when a proposal's funds are successfully transferred
    event ProposalExecuted(uint256 indexed proposalId, address to, uint256 amount);

    /**
     * @param _votingToken Address of the ERC20 token used for voting
     * Initializes voting token and grants admin role to contract deployer
     */
    constructor(ERC20 _votingToken) {
        require(address(_votingToken) != address(0), "Voting token address cannot be zero");
        votingToken = _votingToken;
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    /// Restricts function calls to only proposals in "PENDING" status
    modifier onlyPendingProposal(uint256 proposalId) {
        require(_proposals[proposalId].status == ProposalStatus.PENDING, "Proposal is not pending");
        _;
    }

    /**
     * @param to Recipient address of the proposed transfer
     * @param amount Proposed transfer amount (Wei)
     * @param description Proposal purpose (non-empty)
     * @return Unique ID of the new proposal
     * Creates a new fund transfer proposal (only DAO members with voting tokens can propose)
     */
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external returns (uint256) {
        require(to != address(0), "Recipient address cannot be zero");
        require(amount > 0, "Proposal amount must be greater than zero");
        require(bytes(description).length > 0, "Description cannot be empty");
        require(votingToken.balanceOf(msg.sender) > 0, "Proposer must hold voting tokens");
        require(address(this).balance >= amount, "Treasury balance insufficient for proposal");

        uint256 proposalId = _proposalIdCounter++;
        Proposal storage proposal = _proposals[proposalId];
        proposal.proposer = msg.sender;
        proposal.to = to;
        proposal.amount = amount;
        proposal.description = description;
        proposal.status = ProposalStatus.PENDING;

        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
        return proposalId;
    }

    /**
     * @param proposalId ID of the proposal to vote on
     * @param support True = vote for the proposal; False = vote against
     * Casts a vote for a pending proposal (voting power = caller's token balance)
     */
    function vote(uint256 proposalId, bool support) external onlyPendingProposal(proposalId) {
        Proposal storage proposal = _proposals[proposalId];
        require(!proposal.hasVoted[msg.sender], "You have already voted for this proposal");

        uint256 votingPower = votingToken.balanceOf(msg.sender);
        require(votingPower > 0, "Voter must hold voting tokens");

        if (support) {
            proposal.yesVotes += votingPower;
        } else {
            proposal.noVotes += votingPower;
        }
        proposal.hasVoted[msg.sender] = true;

        emit VoteCast(proposalId, msg.sender, support, votingPower);
    }

    /**
     * @param proposalId ID of the proposal to execute
     * Executes fund transfer if proposal passes (yes votes > 50% of total votes)
     */
    function executeTransfer(uint256 proposalId)
        external
        nonReentrant // ← 使用 OpenZeppelin 的防重入修饰符
    {
        Proposal storage proposal = _proposals[proposalId];
        require(proposal.status == ProposalStatus.PENDING, "Proposal is not pending");

        uint256 totalVotes = proposal.yesVotes + proposal.noVotes;
        require(totalVotes > 0, "No votes cast for this proposal");

        uint256 yesRatio = (proposal.yesVotes * 100) / totalVotes;
        require(yesRatio > PASS_THRESHOLD, "Proposal did not pass the threshold");

        // 状态先更新为 PASSED（防止重入时重复执行）
        proposal.status = ProposalStatus.PASSED;

        (bool success, ) = payable(proposal.to).call{value: proposal.amount}("");
        require(success, "Fund transfer failed");

        proposal.status = ProposalStatus.EXECUTED;
        emit ProposalExecuted(proposalId, proposal.to, proposal.amount);
    }

    /**
     * @param proposalId ID of the proposal to query
     * @return proposer Address of the proposal creator
     * @return to Recipient address of the proposed transfer
     * @return amount Proposed transfer amount (in Wei)
     * @return description Purpose of the proposal
     * @return yesVotes Total voting power in favor of the proposal
     * @return noVotes Total voting power against the proposal
     * @return status Current status of the proposal (PENDING/PASSED/EXECUTED/FAILED)
     */
    function getProposal(uint256 proposalId) external view returns (
        address proposer,
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        ProposalStatus status
    ) {
        Proposal storage proposal = _proposals[proposalId];
        return (
            proposal.proposer,
            proposal.to,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.status
        );
    }

    /// Receives ETH donations to the DAO treasury
    receive() external payable {}
}