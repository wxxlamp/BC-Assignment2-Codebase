// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Decentralized Treasury Management
 * Simple DAO-style treasury with token-weighted voting on transfers.
 *
 * Features
 *  - Members create transfer proposals.
 *  - Members vote with weight equal to their votingPower.
 *  - A proposal can be executed once yesVotes > 50% of totalVotingPower.
 *  - Contract can receive and hold ETH as treasury funds.
 */
contract TreasuryDAO {
    
    // Voting power (simple built-in governance token)
    mapping(address => uint256) public votingPower;
    uint256 public totalVotingPower;

    address public admin; // deployer, can allocate voting power (optional helper)
    
    // Proposal storage
    struct Proposal {
        address to;          // receiver of funds
        uint256 amount;      // ETH amount (in wei)
        string description;  // human-readable purpose
        uint256 yesVotes;    // sum of weights supporting
        uint256 noVotes;     // sum of weights opposing
        bool executed;       // has transfer been executed?
        uint256 createdAt;   // timestamp for auditing
    }

    Proposal[] private proposals;

    // proposalId => voter => hasVoted
    mapping(uint256 => mapping(address => bool)) public hasVoted;

   
    // Events
 
    event VotingPowerAssigned(address indexed member, uint256 amount);
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 amount,
        string description
    );
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 weight
    );
    event TransferExecuted(
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount
    );

    // ---------------------------------------------------------------------
    // Modifiers
    // ---------------------------------------------------------------------
    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyMember() {
        require(votingPower[msg.sender] > 0, "No voting power");
        _;
    }

   
    // Constructor / funding

    /**
     * Initializes the treasury and assigns all initial voting power
     * to the deployer (who can later redistribute it).
     */
    constructor() payable {
        admin = msg.sender;
        uint256 initialPower = 100; // arbitrary total voting power
        votingPower[msg.sender] = initialPower;
        totalVotingPower = initialPower;
        emit VotingPowerAssigned(msg.sender, initialPower);
    }

    /**
     * Allow contract to receive ETH directly (treasury funding).
     */
    receive() external payable {}

    /**
     * Admin can assign additional voting power to a member.
     * @dev Optional helper to simulate token-weighted governance.
     */
    function assignVotingPower(address member, uint256 amount)
        external
        onlyAdmin
    {
        require(member != address(0), "Zero address");
        require(amount > 0, "Amount must be > 0");

        votingPower[member] += amount;
        totalVotingPower += amount;

        emit VotingPowerAssigned(member, amount);
    }

    // ---------------------------------------------------------------------
    // Governance core
    // ---------------------------------------------------------------------

    /**
     * Any member can propose a transfer from the treasury.
     * @param to Recipient of funds.
     * @param amount Amount of ETH (in wei) to send.
     * @param description Text describing the purpose of the transfer.
     * @return proposalId Index of the newly created proposal.
     */
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external onlyMember returns (uint256 proposalId) {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be > 0");

        proposalId = proposals.length;
        proposals.push(
            Proposal({
                to: to,
                amount: amount,
                description: description,
                yesVotes: 0,
                noVotes: 0,
                executed: false,
                createdAt: block.timestamp
            })
        );

        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
    }

    /**
     * Vote on a proposal with token-weighted voting power.
     * @param proposalId ID of the proposal to vote on.
     * @param support True to vote yes, false to vote no.
     */
    function vote(uint256 proposalId, bool support) external onlyMember {
        require(proposalId < proposals.length, "Invalid proposalId");

        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 weight = votingPower[msg.sender];
        hasVoted[proposalId][msg.sender] = true;

        if (support) {
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }

        emit VoteCast(proposalId, msg.sender, support, weight);
    }

    /**
     * Executes a transfer if yesVotes exceed 50% of total voting power.
     * @param proposalId ID of the proposal to execute.
     */
    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposals.length, "Invalid proposalId");

        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");

        // Yes votes must be strictly greater than 50% of total voting power
        require(
            p.yesVotes * 2 > totalVotingPower,
            "Not enough yes votes"
        );

        require(address(this).balance >= p.amount, "Insufficient treasury");

        p.executed = true;

        (bool ok, ) = p.to.call{value: p.amount}("");
        require(ok, "Transfer failed");

        emit TransferExecuted(proposalId, p.to, p.amount);
    }

    /**
     * Returns stored proposal details for display and monitoring.
     * @param proposalId ID of the proposal.
     */
    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed,
            uint256 createdAt
        )
    {
        require(proposalId < proposals.length, "Invalid proposalId");
        Proposal storage p = proposals[proposalId];
        return (
            p.to,
            p.amount,
            p.description,
            p.yesVotes,
            p.noVotes,
            p.executed,
            p.createdAt
        );
    }

    /**
     * Total number of proposals created so far.
     */
    function proposalCount() external view returns (uint256) {
        return proposals.length;
    }
}