// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @title Struct to represent a proposal for fund transfer
struct Proposal {
    uint256 id; /// @dev Unique identifier for the proposal
    uint256 createdAt; /// @dev Timestamp when the proposal was created
    address proposer; /// @dev Address of the proposer
    address payable to; /// @dev Address to which funds will be transferred
    uint256 amount; /// @dev Amount of funds to transfer
    string description; /// @dev Description of the proposal
    /*
     * Mappings to track votes for and against the proposal
     */
    mapping(address => uint256) votesFor;
    mapping(address => uint256) votesAgainst;
    /*
     * Arrays to track addresses that voted for and against
     */
    address[] totalVotesFor;
    address[] totalVotesAgainst;
    /*
     * Total voting power for and against the proposal
     */
    uint256 totalVotesForPower;
    uint256 totalVotesAgainstPower;
    bool executed; // @dev Flag to indicate if the proposal has been executed
}

/// @title Interface defining the functions for fund management
interface IFundsManagement {
    /**
     * @notice Propose a fund transfer
     * @param to Address to transfer funds to
     * @param amount Amount of funds to transfer
     * @param description Description of the proposal
     * @return proposalId Unique identifier for the proposal
     */
    function proposeTransfer(
        address payable to,
        uint256 amount,
        string memory description
    ) external returns (uint256 proposalId);

    /**
     * @notice Vote on a proposal
     * @param proposalId ID of the proposal to vote on
     * @param support True if voting in favor, false otherwise
     */
    function vote(uint256 proposalId, bool support) external;

    /**
     * @notice Execute a fund transfer manually
     * @param proposalId ID of the proposal to execute
     */
    function executeTransfer(uint256 proposalId) external;

    /**
     * @notice Retrieve details of a proposal
     * @param proposalId ID of the proposal to retrieve
     * @return id Proposal ID
     * @return proposer Address of the proposer
     * @return to Address to transfer funds to
     * @return amount Amount of funds to transfer
     * @return description Description of the proposal
     * @return totalVotesFor Addresses that voted in favor
     * @return totalVotesAgainst Addresses that voted against
     * @return executed Whether the proposal has been executed
     */
    function getProposal(
        uint256 proposalId
    )
        external
        view
        returns (
            uint256 id,
            address proposer,
            address payable to,
            uint256 amount,
            string memory description,
            address[] memory totalVotesFor,
            address[] memory totalVotesAgainst,
            bool executed
        );
}

/// @title Contract for managing treasury funds and proposals
contract TreasuryManagement is IFundsManagement {
    // Immutable parameters for voting period and quorum percentage
    uint256 public immutable VOTING_PERIOD = 14 days;
    uint256 public immutable QUORUM_PERCENTAGE = 50; // 50%

    // Proposal management variables
    uint256 public proposalCount; // Counter for proposals
    mapping(uint256 => Proposal) public proposals; // Mapping of proposal ID to Proposal struct

    // Funds management variables
    uint256 public fundsAvailable; // Total funds available in the contract

    // Voting power management variables
    mapping(address => uint256) public votingPower; // Voting power of each address
    uint256 public totalVotingPower; // Total voting power in the system

    // Modifiers to enforce specific conditions

    /**
     * @dev Ensure the proposal ID is valid
     */
    modifier onlyValidProposal(uint256 proposalId) {
        require(proposalId < proposalCount, "Invalid proposal ID");
        _;
    }

    /**
     * @dev Ensure the voting period is still active
     */
    modifier onlyDuringVotingPeriod(uint256 proposalId) {
        Proposal storage proposal = proposals[proposalId];
        require(
            block.timestamp <= proposal.createdAt + VOTING_PERIOD,
            "Voting period has ended"
        );
        _;
    }

    /**
     * @dev Ensure the voting period has ended
     */
    modifier onlyAfterVotingPeriod(uint256 proposalId) {
        Proposal storage proposal = proposals[proposalId];
        require(
            block.timestamp > proposal.createdAt + VOTING_PERIOD,
            "Voting period not ended"
        );
        _;
    }

    /**
     * @dev Ensure the caller has voting power
     */
    modifier onlyWithVotingPower() {
        require(votingPower[msg.sender] > 0, "No voting power");
        _;
    }

    /**
     * @dev Ensure the proposal has not been executed
     */
    modifier onlyNotExecuted(uint256 proposalId) {
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        _;
    }

    /**
     * @dev Ensure the caller has not already voted on the proposal
     */
    modifier onlyNotVoted(uint256 proposalId, bool support) {
        Proposal storage proposal = proposals[proposalId];
        require(
            proposal.votesFor[msg.sender] == 0 &&
                proposal.votesAgainst[msg.sender] == 0,
            "Already voted"
        );
        _;
    }

    // Events to log important actions

    /**
     * @notice Event emitted when a proposal is created
     */
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 amount,
        string description
    );

    /**
     * @notice Event emitted when a vote is cast
     */
    event Voted(
        uint256 indexed proposalId,
        address indexed voter,
        bool support
    );

    /**
     * @notice Event emitted when a transfer is executed
     */
    event TransferExecuted(
        address indexed executor,
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount,
        bool success
    );

    // Constructor to initialize state variables
    constructor() {
        proposalCount = 0;
        fundsAvailable = 0;
        totalVotingPower = 0;
    }

    /**
     * @notice Propose a fund transfer
     */
    function proposeTransfer(
        address payable to,
        uint256 amount,
        string memory description
    ) external override returns (uint256 proposalId) {
        proposalId = proposalCount++;
        Proposal storage newProposal = proposals[proposalId];

        newProposal.id = proposalId;
        newProposal.createdAt = block.timestamp;
        newProposal.proposer = msg.sender;
        newProposal.to = to;
        newProposal.amount = amount;
        newProposal.description = description;
        newProposal.executed = false;

        emit ProposalCreated(proposalId, msg.sender, to, amount, description);

        return proposalId;
    }

    /**
     * @notice Vote on a proposal
     */
    function vote(
        uint256 proposalId,
        bool support
    )
        external
        override
        onlyValidProposal(proposalId)
        onlyWithVotingPower
        onlyNotExecuted(proposalId)
        onlyNotVoted(proposalId, support)
        onlyDuringVotingPeriod(proposalId)
    {
        Proposal storage proposal = proposals[proposalId];
        uint256 power = votingPower[msg.sender];

        unchecked {
            if (support) {
                proposal.votesFor[msg.sender] = power;
                proposal.totalVotesForPower += power;
                proposal.totalVotesFor.push(msg.sender);
            } else {
                proposal.votesAgainst[msg.sender] = power;
                proposal.totalVotesAgainstPower += power;
                proposal.totalVotesAgainst.push(msg.sender);
            }
        }

        emit Voted(proposalId, msg.sender, support);
        // Automatic execution check
        _executeTransferInternal(address(this), proposalId);
    }

    /**
     * @notice Execute a fund transfer manually
     */
    function executeTransfer(
        uint256 proposalId
    )
        external
        override
        onlyValidProposal(proposalId)
        onlyNotExecuted(proposalId)
    {
        _executeTransferInternal(msg.sender, proposalId);
    }

    /**
     * @notice Retrieve details of a proposal
     */
    function getProposal(
        uint256 proposalId
    )
        external
        view
        override
        returns (
            uint256 id,
            address proposer,
            address payable to,
            uint256 amount,
            string memory description,
            address[] memory totalVotesFor,
            address[] memory totalVotesAgainst,
            bool executed
        )
    {
        Proposal storage proposal = proposals[proposalId];
        id = proposal.id;
        proposer = proposal.proposer;
        to = proposal.to;
        amount = proposal.amount;
        description = proposal.description;
        totalVotesFor = proposal.totalVotesFor;
        totalVotesAgainst = proposal.totalVotesAgainst;
        executed = proposal.executed;

        return (
            id,
            proposer,
            to,
            amount,
            description,
            totalVotesFor,
            totalVotesAgainst,
            executed
        );
    }

    /**
     * @notice Default payable function to receive funds
     */
    receive() external payable {
        // Increase available funds
        uint256 newFunds = msg.value;
        fundsAvailable += newFunds;
        // Increase voting power of sender
        votingPower[msg.sender] += newFunds;
        totalVotingPower += newFunds;
    }

    /**
     * @notice Cleanup proposal after voting period ended and if not executed
     */
    function cleanupProposal(
        uint256 proposalId
    ) external onlyAfterVotingPeriod(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        // Clearing a struct that contains mappings via `delete` can be error-prone.
        // Instead, clear non-mapping fields and mark the proposal as executed/cleaned.
        proposal.totalVotesForPower = 0;
        proposal.totalVotesAgainstPower = 0;
        delete proposal.totalVotesFor;
        delete proposal.totalVotesAgainst;
        proposal.amount = 0;
        proposal.description = "";
        proposal.executed = true;
    }

    /**
     * @dev Internal function to execute transfer only if quorum is met
     */
    function _executeTransferInternal(
        address executor,
        uint256 proposalId
    ) private onlyValidProposal(proposalId) onlyNotExecuted(proposalId) {
        Proposal storage proposal = proposals[proposalId];
        // Check if for votes power is more than quorum
        require(
            proposal.totalVotesForPower >=
                (totalVotingPower * QUORUM_PERCENTAGE) / 100,
            "Quorum not reached"
        );
        // Check if enough funds
        require(fundsAvailable >= proposal.amount, "Not enough funds");
        // Effects: decrease available funds and mark proposal executed
        fundsAvailable -= proposal.amount;
        proposal.executed = true;

        // Interaction: execute transfer to recipient
        (bool success, ) = proposal.to.call{value: proposal.amount}("");
        // Emit event about transfer result
        emit TransferExecuted(
            executor,
            proposalId,
            proposal.to,
            proposal.amount,
            success
        );
        if (!success) {
            revert("Transfer failed");
        }
    }
}
