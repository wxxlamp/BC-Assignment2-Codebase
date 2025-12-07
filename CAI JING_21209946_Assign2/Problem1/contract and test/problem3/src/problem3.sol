// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract Treasury {
    struct Proposal {
        uint256 id;
        address proposer;
        address recipient;
        uint256 amount;
        string purpose;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    mapping(address => uint256) public votingPower;
    uint256 public immutable totalVotingPower;
    uint256 public proposalCount;
    uint256 public constant VOTING_THRESHOLD = 50;

    Proposal[] public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    bool private _locked;
    modifier nonReentrant() {
        require(!_locked, "ReentrancyGuard: reentrant call");
        _locked = true;
        _;
        _locked = false;
    }

    modifier onlyMember() {
        require(votingPower[msg.sender] > 0, "Only DAO members can perform this action");
        _;
    }

    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address to,
        uint256 amount,
        string description
    );
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 weight
    );
    event ProposalExecuted(
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount
    );

    constructor() {
        // Initializes the DAO treasury and assigns initial voting power to the deployer
        votingPower[msg.sender] = 1000;
        totalVotingPower = 1000;
    }

    // Creates a proposal specifying the recipient, amount, and purpose
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external onlyMember {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than zero");

        uint256 proposalId = proposalCount++;
        proposals.push(
            Proposal({
                id: proposalId,
                proposer: msg.sender,
                recipient: to,
                amount: amount,
                purpose: description,
                yesVotes: 0,
                noVotes: 0,
                executed: false
            })
        );

        emit ProposalCreated(proposalId, msg.sender, to, amount, description);
    }

    // Records a vote; adds to yesVotes if support = true, else noVotes.
    function vote(uint256 proposalId, bool support) external onlyMember {
        require(proposalId < proposals.length, "Invalid proposal id");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");
        require(votingPower[msg.sender] > 0, "No voting power");

        uint256 power = votingPower[msg.sender];

        if (support) {
            proposal.yesVotes += power;
        } else {
            proposal.noVotes += power;
        }

        hasVoted[proposalId][msg.sender] = true;

        emit VoteCast(proposalId, msg.sender, support, power);
    }

    // Executes a proposal if it passes thresholds
    function executeTransfer(uint256 proposalId)
        external
        onlyMember
        nonReentrant
    {
        require(proposalId < proposals.length, "Invalid proposal id");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(
            proposal.amount <= address(this).balance,
            "Treasury has insufficient funds"
        );

        // Check majority vote: YES > 50% of total voting power
        require(
            proposal.yesVotes * 100 > VOTING_THRESHOLD * totalVotingPower,
            "Proposal did not pass"
        );

        proposal.executed = true;

        emit ProposalExecuted(proposalId, proposal.recipient, proposal.amount);

        payable(proposal.recipient).transfer(proposal.amount);
    }

    // Returns stored proposal details for display and monitoring
    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address proposer,
            address recipient,
            uint256 amount,
            string memory purpose,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        )
    {
        require(
            proposalId < proposalCount,
            "DAOTreasury: Proposal does not exist"
        );

        Proposal storage proposal = proposals[proposalId];

        return (
            proposal.proposer,
            proposal.recipient,
            proposal.amount,
            proposal.purpose,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.executed
        );
    }

    // Accept ETH
    receive() external payable {}
}
