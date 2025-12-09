// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

contract DAOTreasury {
    // ---------------- Core variables ----------------
    address public immutable owner;
    IERC20 public immutable voteToken;

    uint256 public totalProposals;
    uint256 public constant PROPOSAL_DURATION = 7 days; // 🔹 Adjustable time limit

    bool public paused; // 🔹 Emergency stop flag

    struct Proposal {
        address creator;
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 createdAt;
        bool completed;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public voted;

    // ---------------- Events ----------------
    event NewProposal(
        uint256 indexed id,
        address indexed creator,
        address indexed to,
        uint256 amount,
        string description,
        uint256 createdAt
    );
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 power);
    event PaymentSent(uint256 indexed proposalId, address indexed to, uint256 amount);
    event FundsAdded(address indexed from, uint256 amount);
    event Paused(address indexed by);
    event Unpaused(address indexed by);

    // ---------------- Modifiers ----------------
    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier validId(uint256 id) {
        require(id > 0 && id <= totalProposals, "Invalid proposal ID");
        _;
    }

    modifier notCompleted(uint256 id) {
        require(!proposals[id].completed, "Proposal already executed");
        _;
    }

    modifier notPaused() {
        require(!paused, "DAO Treasury is paused");
        _;
    }

    constructor(address token) {
        require(token != address(0), "Token address required");
        owner = msg.sender;
        voteToken = IERC20(token);
    }

    // ---------------- Receive ETH ----------------
    receive() external payable {
        emit FundsAdded(msg.sender, msg.value);
    }

    // ---------------- Proposal creation ----------------
    function proposePayment(
        address to,
        uint256 amount,
        string calldata description
    ) external notPaused {
        require(to != address(0), "Invalid target address");
        require(amount > 0, "Amount must be positive");
        require(voteToken.balanceOf(msg.sender) > 0, "Must hold tokens to propose");

        uint256 proposalId = ++totalProposals;

        proposals[proposalId] = Proposal({
            creator: msg.sender,
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            createdAt: block.timestamp,
            completed: false
        });

        emit NewProposal(proposalId, msg.sender, to, amount, description, block.timestamp);
    }

    // ---------------- Voting ----------------
    function vote(uint256 proposalId, bool support)
        external
        validId(proposalId)
        notCompleted(proposalId)
        notPaused
    {
        require(!voted[proposalId][msg.sender], "Already voted");

        Proposal storage p = proposals[proposalId];
        require(block.timestamp <= p.createdAt + PROPOSAL_DURATION, "Voting period expired");

        uint256 votingPower = voteToken.balanceOf(msg.sender);
        require(votingPower > 0, "No voting power");

        voted[proposalId][msg.sender] = true;

        if (support) {
            p.yesVotes += votingPower;
        } else {
            p.noVotes += votingPower;
        }

        emit Voted(proposalId, msg.sender, support, votingPower);
    }

    // ---------------- Execute proposal ----------------
    function executePayment(uint256 proposalId)
        external
        validId(proposalId)
        notCompleted(proposalId)
        notPaused
    {
        Proposal storage p = proposals[proposalId];
        require(block.timestamp <= p.createdAt + PROPOSAL_DURATION, "Proposal expired");

        uint256 totalVotes = p.yesVotes + p.noVotes;
        uint256 tokenSupply = voteToken.totalSupply();

        require(totalVotes > 0, "No votes cast");

        // 🔹 Stricter integer comparison:  yesVotes * 2 > totalSupply
        require(p.yesVotes * 2 > tokenSupply, "Insufficient yes votes to pass");
        require(address(this).balance >= p.amount, "Treasury insufficient");

        // Checks–Effects–Interactions
        p.completed = true;

        emit PaymentSent(proposalId, p.to, p.amount);

        (bool sent, ) = p.to.call{value: p.amount}("");
        require(sent, "Payment transfer failed");
    }

    // ---------------- Emergency control ----------------
    function pause() external onlyOwner {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyOwner {
        paused = false;
        emit Unpaused(msg.sender);
    }

    // ---------------- View functions ----------------
    function getProposal(uint256 id)
        external
        view
        validId(id)
        returns (
            address creator,
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            uint256 createdAt,
            bool completed
        )
    {
        Proposal storage p = proposals[id];
        return (
            p.creator,
            p.to,
            p.amount,
            p.description,
            p.yesVotes,
            p.noVotes,
            p.createdAt,
            p.completed
        );
    }

    function hasVoted(uint256 id, address voter)
        external
        view
        validId(id)
        returns (bool)
    {
        return voted[id][voter];
    }

    function getVotingPower(address user) external view returns (uint256) {
        return voteToken.balanceOf(user);
    }

    function treasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function getStatus(uint256 id) external view validId(id) returns (string memory) {
        Proposal storage p = proposals[id];

        if (p.completed) return "Executed";
        if (block.timestamp > p.createdAt + PROPOSAL_DURATION) return "Expired";

        uint256 supply = voteToken.totalSupply();
        if (p.yesVotes * 2 > supply) return "Ready to execute";
        if (p.noVotes * 2 > supply) return "Rejected";

        return "Voting in progress";
    }
}
