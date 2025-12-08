// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title TreasuryManagement
 * @dev A minimal decentralized treasury management contract.
 * Members gain voting power by funding the contract (wei = voting power).
 * Members can create transfer proposals, cast token-weighted votes, and
 * execute approved proposals which send ETH from the contract to a recipient.
 *
 * NOTE: This implementation is intentionally simple for teaching/demo purposes
 * and omits many production-ready safety checks (e.g. timelocks, quorum,
 * duplicate-proposal prevention, reentrancy guards). Use with caution.
 */
contract TreasuryManagement {
    /**
     * @dev Proposal stores a single transfer request and voting tallies.
     * "hasVoted" is a mapping inside the struct to track which addresses
     * have already voted on this specific proposal.
     */
    struct Proposal {
        address to; // recipient of the transfer
        uint256 amount; // amount (in wei) to transfer if approved
        string description; // human-readable description of the proposal
        uint256 yesVotes; // total voting power that voted yes
        uint256 noVotes; // total voting power that voted no
        bool executed; // whether the proposal has been executed
        mapping(address => bool) hasVoted; // per-proposal voter tracking
    }

    // proposal id => Proposal
    mapping(uint256 => Proposal) public proposals;

    // member address => voting power (in wei). Voting power is gained by
    // sending ETH to the contract (constructor or receive()).
    mapping(address => uint256) public votingPower;

    // monotonically increasing counter for proposal ids
    uint256 public proposalCount;

    // cached total voting power across all members (sum of all votingPower)
    uint256 public totalVotingPower;

    /// @notice Emitted when a new proposal is created
    event ProposalCreated(uint256 indexed proposalId, address indexed to, uint256 amount, string description);

    /// @notice Emitted when a member casts a vote
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);

    /// @notice Emitted after a successful execution of an approved proposal
    event ProposalExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);

    /// @notice Emitted when voting power is granted to a member (via funding)
    event VotingPowerGranted(address indexed member, uint256 amount);

    /// @notice Emitted when the treasury receives ETH
    event TreasuryFunded(address indexed funder, uint256 amount);

    constructor() payable {
        // If constructor is funded, grant the deployer initial voting power
        if (msg.value > 0) {
            votingPower[msg.sender] = msg.value;
            totalVotingPower = msg.value;
            emit VotingPowerGranted(msg.sender, msg.value);
            emit TreasuryFunded(msg.sender, msg.value);
        }
    }

    receive() external payable {
        // Accept ETH and translate it 1:1 into voting power for the sender
        require(msg.value > 0, "Must send wei to gain voting power");
        votingPower[msg.sender] += msg.value;
        totalVotingPower += msg.value;

        // Emit both events so off-chain services can track funding and grants
        emit VotingPowerGranted(msg.sender, msg.value);
        emit TreasuryFunded(msg.sender, msg.value);
    }

    function proposeTransfer(address to, uint256 amount, string memory description) external {
        // Only members with voting power can create proposals
        require(votingPower[msg.sender] > 0, "No voting power");
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be greater than 0");

        // allocate a new proposal id (post-increment)
        uint256 proposalId = proposalCount++;
        Proposal storage proposal = proposals[proposalId];

        // initialize proposal fields. The nested mapping `hasVoted` is empty by default.
        proposal.to = to;
        proposal.amount = amount;
        proposal.description = description;
        proposal.executed = false;

        emit ProposalCreated(proposalId, to, amount, description);
    }

    function vote(uint256 proposalId, bool support) external {
        // Basic sanity checks
        require(proposalId < proposalCount, "Invalid proposal");
        require(votingPower[msg.sender] > 0, "No voting power");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");

        // Each address may only vote once per proposal
        require(!proposal.hasVoted[msg.sender], "Already voted");
        proposal.hasVoted[msg.sender] = true;

        // Voting power is weighted by how much ETH the voter previously sent
        uint256 weight = votingPower[msg.sender];
        if (support) {
            proposal.yesVotes += weight;
        } else {
            proposal.noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);
    }

    function executeTransfer(uint256 proposalId) external {
        // Validate proposal id
        require(proposalId < proposalCount, "Invalid proposal");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");

        // Simple majority rule: more than 50% of total voting power must vote yes
        require(proposal.yesVotes > totalVotingPower / 2, "Insufficient votes");

        // Ensure treasury has enough ETH
        require(address(this).balance >= proposal.amount, "Insufficient treasury balance");

        // Mark executed before external call to reduce reentrancy risk (minor protection)
        proposal.executed = true;

        // Emit executed event before performing the external call so Slither
        // doesn't flag the event-after-call pattern (the require will revert
        // and the event if the call fails).
        emit ProposalExecuted(proposalId, proposal.to, proposal.amount);

        // Forward the funds to the recipient. Using .call to forward gas and allow
        // interactions with contracts; revert if transfer fails.
        payable(proposal.to).transfer(proposal.amount);
    }

    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        )
    {
        // Return a copy of the proposal fields that are safe to expose.
        require(proposalId < proposalCount, "Invalid proposal");
        Proposal storage proposal = proposals[proposalId];
        return
            (proposal.to, proposal.amount, proposal.description, proposal.yesVotes, proposal.noVotes, proposal.executed);
    }

    function hasVoted(uint256 proposalId, address voter) external view returns (bool) {
        require(proposalId < proposalCount, "Invalid proposal");
        return proposals[proposalId].hasVoted[voter];
    }

    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
