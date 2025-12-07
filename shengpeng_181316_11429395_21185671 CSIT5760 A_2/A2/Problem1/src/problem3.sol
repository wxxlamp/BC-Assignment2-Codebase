// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title Decentralized Treasury Management (Assignment Version)
/// @notice DAO treasury with token-weighted voting based on ERC20 balances.
contract DecentralizedTreasuryManagement is ERC20 {
    // -------------------------------------------------------------------------
    // Types
    // -------------------------------------------------------------------------

    /// @notice Structure representing a treasury transfer proposal.
    struct Proposal {
        address proposer;      // Address that created the proposal
        address to;            // Recipient of the treasury funds
        uint256 amount;        // Amount of Ether (in wei) to transfer
        string description;    // Human-readable purpose of the transfer
        uint256 yesVotes;      // Accumulated yes-vote token weight
        uint256 noVotes;       // Accumulated no-vote token weight
        bool executed;         // Whether the proposal has been executed
    }

    // -------------------------------------------------------------------------
    // State
    // -------------------------------------------------------------------------

    /// @notice List of all proposals created in the treasury.
    Proposal[] private proposals;

    /// @notice Whether an address has already voted on a given proposal.
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    // -------------------------------------------------------------------------
    // Events
    // -------------------------------------------------------------------------

    /// @notice Emitted whenever the treasury receives new Ether.
    event TreasuryFunded(address indexed from, uint256 amount);

    /// @notice Emitted when a new proposal is created.
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 amount,
        string description
    );

    /// @notice Emitted when a vote is cast on a proposal.
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 weight
    );

    /// @notice Emitted when a proposal is successfully executed.
    event TransferExecuted(
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount
    );

    // -------------------------------------------------------------------------
    // Modifiers
    // -------------------------------------------------------------------------

    /// @dev Restricts a function to token holders only (members).
    modifier onlyMember() {
        require(balanceOf(msg.sender) > 0, "Not a token holder");
        _;
    }

    /// @dev Ensures the proposalId points to an existing proposal.
    modifier validProposal(uint256 proposalId) {
        require(proposalId < proposals.length, "Invalid proposal id");
        _;
    }

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------

    /**
     * @notice Initializes the DAO treasury and mints initial governance tokens.
     * @dev For simplicity, all initial voting power is given to the deployer.
     *      Later, the deployer can distribute tokens to other members.
     */
    constructor() ERC20("DAOGovernanceToken", "DGT") {
        // Example: mint 1,000,000 tokens to the deployer
        uint256 initialSupply = 1_000_000 * 10 ** decimals();
        _mint(msg.sender, initialSupply);
    }

    // -------------------------------------------------------------------------
    // Treasury funding (receive Ether)
    // -------------------------------------------------------------------------

    /// @notice Allow the treasury to receive plain Ether transfers.
    receive() external payable {
        emit TreasuryFunded(msg.sender, msg.value);
    }

    /// @notice Fallback also accepts Ether with arbitrary calldata.
    fallback() external payable {
        emit TreasuryFunded(msg.sender, msg.value);
    }

    // -------------------------------------------------------------------------
    // Core interface
    // -------------------------------------------------------------------------

    /**
     * @notice Creates a proposal specifying the recipient, amount, and purpose.
     * @dev Any token holder (member) can create a proposal.
     * @param to Recipient of the proposed transfer.
     * @param amount Amount of Ether (in wei) to transfer.
     * @param description Human-readable description of the proposal.
     * @return proposalId ID of the newly created proposal.
     */
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external onlyMember returns (uint256 proposalId) {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be greater than zero");

        Proposal memory p = Proposal({
            proposer: msg.sender,
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        });

        proposals.push(p);
        proposalId = proposals.length - 1;

        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
    }

    /**
     * @notice Records a vote on a given proposal.
     * @dev Voting power is determined by the caller's current ERC20 balance.
     *      Each address can vote at most once per proposal.
     * @param proposalId ID of the proposal to vote on.
     * @param support True to vote yes, false to vote no.
     */
    function vote(uint256 proposalId, bool support)
        external
        onlyMember
        validProposal(proposalId)
    {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Proposal already executed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 weight = balanceOf(msg.sender);
        require(weight > 0, "No voting power");

        hasVoted[proposalId][msg.sender] = true;

        if (support) {
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }

        emit VoteCast(proposalId, msg.sender, support, weight);
    }

    /**
     * @notice Executes a transfer if the proposal has majority support.
     * @dev Transfers are executed once yesVotes exceed 50% of total voting power.
     * @param proposalId ID of the proposal to execute.
     */
    function executeTransfer(uint256 proposalId)
        external
        validProposal(proposalId)
    {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Proposal already executed");

        uint256 totalVotingPower = totalSupply();
        require(totalVotingPower > 0, "No voting power in system");

        // yesVotes > 50% of total voting power → pass
        require(
            p.yesVotes * 2 > totalVotingPower,
            "Not enough yes votes"
        );

        require(
            address(this).balance >= p.amount,
            "Insufficient treasury funds"
        );

        p.executed = true;

        (bool ok, ) = payable(p.to).call{value: p.amount}("");
        require(ok, "Ether transfer failed");

        emit TransferExecuted(proposalId, p.to, p.amount);
    }

    /**
     * @notice Returns stored proposal details for display and monitoring.
     * @param proposalId ID of the proposal to query.
     * @return proposer Address that created the proposal.
     * @return to Recipient of the proposed transfer.
     * @return amount Amount of Ether requested.
     * @return description Human-readable description string.
     * @return yesVotes Accumulated yes voting power.
     * @return noVotes Accumulated no voting power.
     * @return executed Whether the proposal has been executed.
     */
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
            bool executed
        )
    {
        Proposal storage p = proposals[proposalId];
        proposer = p.proposer;
        to = p.to;
        amount = p.amount;
        description = p.description;
        yesVotes = p.yesVotes;
        noVotes = p.noVotes;
        executed = p.executed;
    }

    /**
     * @notice Returns the total number of proposals created so far.
     */
    function getProposalCount() external view returns (uint256) {
        return proposals.length;
    }
}
