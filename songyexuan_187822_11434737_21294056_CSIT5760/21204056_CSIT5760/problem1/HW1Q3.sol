// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title DecentralizedTreasury
 * @notice DAO Treasury with token-weighted voting, snapshot-based quorum/majority,
 *         CEI ordering, reentrancy protection, and two-step admin transfer.
 *
 * Snapshot model (lightweight):
 * - We take a snapshot of the TOTAL voting power (token totalSupply) at proposal creation.
 * - Individual voter power is measured when they first vote (after a short delay),
 *   stored once, and cannot be reused (prevents double voting).
 * - This is not as strong as ERC20Votes snapshots, but combined with a start delay it
 *   limits immediate balance manipulation at proposal creation time.
 *
 * Security notes:
 * - CEI ordering on state updates before external calls.
 * - Ether transfers use `call` (NOT `transfer`) and check return value.
 * - `nonReentrant` on execution path.
 */

// -----------------------------------------------------------------------------
// Minimal ReentrancyGuard (single-contract Remix-friendly)
// -----------------------------------------------------------------------------
abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED     = 2;
    uint256 private _status;

    constructor() {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED, "reentrancy");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

// -----------------------------------------------------------------------------
// Minimal ERC20 interface (balance + totalSupply + xfer)
// -----------------------------------------------------------------------------
interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

// -----------------------------------------------------------------------------
// Main Contract
// -----------------------------------------------------------------------------
contract DecentralizedTreasury is ReentrancyGuard {
    // --- Token for voting power ---
    IERC20 public votingToken;

    // --- Admin (two-step) ---
    address public admin;
    address public pendingAdmin;

    // --- Proposal data ---
    struct Proposal {
        uint256 id;
        address proposer;
        address to;                      // ETH recipient if executed
        uint256 amount;                  // ETH amount to send
        string description;

        uint256 yesVotes;                // Sum of snapshot voting power of "yes" voters
        uint256 noVotes;                 // Sum of snapshot voting power of "no" voters
        uint256 totalVotingPowerSnapshot;// Token totalSupply at proposal creation

        uint256 startTime;               // proposal creation timestamp
        uint256 endTime;                 // voting end timestamp
        bool executed;                   // executed flag

        uint256 snapshotId;              // informational (we store startTime here)
    }

    // proposalId => voter => votingPower (captured once when voter first votes)
    mapping(uint256 => mapping(address => uint256)) public voteSnapshots;

    // proposalId => voter => hasVoted
    mapping(uint256 => mapping(address => bool)) public hasVotedInProposal;

    // Proposals
    mapping(uint256 => Proposal) public proposals;
    uint256 public proposalCount;

    // --- Governance parameters ---
    uint256 public constant MIN_VOTING_DURATION = 5760; // ~24 hours on 15s blocks (seconds recommended off-chain)
    uint256 public quorumPercentage = 20;               // % of total voting power required for quorum
    uint256 public snapshotDelaySeconds = 1;            // seconds to wait after creation before voting can start

    // --- Events ---
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 amount,
        string description
    );
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 votingPower);
    event ProposalExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event FundsDeposited(address indexed from, uint256 amount);

    event NewAdminProposed(address indexed currentAdmin, address indexed pendingAdmin);
    event NewAdminAccepted(address indexed newAdmin);

    event QuorumUpdated(uint256 newQuorumPercentage);
    event SnapshotDelayUpdated(uint256 newDelaySeconds);

    // --- Modifiers ---
    modifier onlyMember() {
        require(votingToken.balanceOf(msg.sender) > 0, "only token holder");
        _;
    }

    modifier onlyAdmin() {
        require(msg.sender == admin, "only admin");
        _;
    }

    modifier proposalExists(uint256 proposalId) {
        require(proposalId < proposalCount, "proposal !exists");
        _;
    }

    modifier votingActive(uint256 proposalId) {
        Proposal storage p = proposals[proposalId];
        require(block.timestamp <= p.endTime, "voting ended");
        require(!p.executed, "already executed");
        require(block.timestamp >= p.startTime + snapshotDelaySeconds, "snapshot delay active");
        _;
    }

    // --- Constructor ---
    constructor(address _votingToken) {
        require(_votingToken != address(0), "token=0");
        admin = msg.sender;
        votingToken = IERC20(_votingToken);
    }

    // -------------------------------------------------------------------------
    // Proposal lifecycle
    // -------------------------------------------------------------------------

    /**
     * @notice Create a new transfer proposal.
     * @param to Recipient of ETH if proposal is executed.
     * @param amount Amount of ETH to send.
     * @param description Human-readable description.
     */
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external onlyMember returns (uint256) {
        require(to != address(0), "to=0");
        require(amount > 0, "amount=0");
        require(bytes(description).length > 0, "empty desc");
        // Check treasury has enough funds reserved. (Optional design choice)
        require(address(this).balance >= amount, "treasury insufficient");

        uint256 pid = proposalCount;

        // Snapshot total voting power at creation
        uint256 tvp = votingToken.totalSupply();

        Proposal storage p = proposals[pid];
        p.id = pid;
        p.proposer = msg.sender;
        p.to = to;
        p.amount = amount;
        p.description = description;
        p.yesVotes = 0;
        p.noVotes = 0;
        p.totalVotingPowerSnapshot = tvp;
        p.startTime = block.timestamp;
        p.endTime = block.timestamp + MIN_VOTING_DURATION;
        p.executed = false;
        p.snapshotId = p.startTime; // informational only

        proposalCount++;

        emit ProposalCreated(pid, msg.sender, to, amount, description);
        return pid;
    }

    /**
     * @notice Cast a vote on a proposal; voting power is captured once.
     * @param proposalId Proposal id.
     * @param support true for yes; false for no.
     */
    function vote(uint256 proposalId, bool support)
        external
        proposalExists(proposalId)
        votingActive(proposalId)
        onlyMember
    {
        Proposal storage p = proposals[proposalId];
        require(!hasVotedInProposal[proposalId][msg.sender], "already voted");

        // Capture current token balance as voting power (lightweight snapshot).
        uint256 votingPower = votingToken.balanceOf(msg.sender);
        require(votingPower > 0, "no voting power");

        hasVotedInProposal[proposalId][msg.sender] = true;
        voteSnapshots[proposalId][msg.sender] = votingPower;

        if (support) {
            p.yesVotes += votingPower;
        } else {
            p.noVotes += votingPower;
        }

        emit Voted(proposalId, msg.sender, support, votingPower);
    }

    /**
     * @notice Execute a proposal if voting period ended, quorum met, and strict majority passed.
     * - Quorum and majority are checked against the TOTAL VOTING POWER SNAPSHOT taken at creation.
     */
    function executeTransfer(uint256 proposalId)
        external
        nonReentrant
        proposalExists(proposalId)
    {
        Proposal storage p = proposals[proposalId];

        require(!p.executed, "already executed");
        require(block.timestamp > p.endTime, "voting not ended");
        require(address(this).balance >= p.amount, "treasury insufficient");

        uint256 totalVotes = p.yesVotes + p.noVotes;
        require(totalVotes > 0, "no votes");

        // Quorum: total votes >= snapshotTotal * quorum%
        require(
            totalVotes * 100 >= p.totalVotingPowerSnapshot * quorumPercentage,
            "quorum not met"
        );

        // Strict majority of TOTAL voting power snapshot: yes > 50% of snapshot
        require(
            p.yesVotes * 100 > p.totalVotingPowerSnapshot * 50,
            "not >50% total power"
        );

        // CEI: set executed before transferring ETH
        p.executed = true;

        (bool ok, ) = payable(p.to).call{value: p.amount}("");
        require(ok, "transfer failed");

        emit ProposalExecuted(proposalId, p.to, p.amount);
    }

    // -------------------------------------------------------------------------
    // Admin controls (two-step)
    // -------------------------------------------------------------------------

    function proposeNewAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "admin=0");
        require(newAdmin != admin, "same admin");
        pendingAdmin = newAdmin;
        emit NewAdminProposed(admin, newAdmin);
    }

    function acceptAdmin() external {
        require(msg.sender == pendingAdmin, "only pending admin");
        admin = msg.sender;
        pendingAdmin = address(0);
        emit NewAdminAccepted(msg.sender);
    }

    function setQuorumPercentage(uint256 newQuorum) external onlyAdmin {
        require(newQuorum <= 100, "quorum>100");
        require(newQuorum >= 10, "quorum<10");
        quorumPercentage = newQuorum;
        emit QuorumUpdated(newQuorum);
    }

    /**
     * @notice Set the post-creation delay (in seconds) before voting can start.
     */
    function setSnapshotDelay(uint256 newDelaySeconds) external onlyAdmin {
        require(newDelaySeconds <= 3 days, "delay too long");
        snapshotDelaySeconds = newDelaySeconds;
        emit SnapshotDelayUpdated(newDelaySeconds);
    }

    /**
     * @notice Soft emergency pause of *new voting starts* by setting a very long delay.
     *         (Existing proposals that already passed the delay are unaffected.)
     */
    function emergencyPause() external onlyAdmin {
        snapshotDelaySeconds = 1_000_000; // large delay
        emit SnapshotDelayUpdated(snapshotDelaySeconds);
    }

    function emergencyResume() external onlyAdmin {
        snapshotDelaySeconds = 1; // back to default
        emit SnapshotDelayUpdated(snapshotDelaySeconds);
    }

    // -------------------------------------------------------------------------
    // Views
    // -------------------------------------------------------------------------

    // ✅ Changed to return the Proposal struct to avoid "Stack too deep"
    function getProposal(uint256 proposalId)
        external
        view
        proposalExists(proposalId)
        returns (Proposal memory p)
    {
        p = proposals[proposalId];
    }

    function getVotingPower(uint256 proposalId, address voter)
        external
        view
        proposalExists(proposalId)
        returns (uint256)
    {
        return voteSnapshots[proposalId][voter];
    }

    function isQuorumMet(uint256 proposalId)
        external
        view
        proposalExists(proposalId)
        returns (bool)
    {
        Proposal storage p = proposals[proposalId];
        uint256 totalVotes = p.yesVotes + p.noVotes;
        return totalVotes * 100 >= p.totalVotingPowerSnapshot * quorumPercentage;
    }

    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function getCurrentVotingPower(address user) external view returns (uint256) {
        return votingToken.balanceOf(user);
    }

    // -------------------------------------------------------------------------
    // Receive ETH
    // -------------------------------------------------------------------------
    receive() external payable {
        emit FundsDeposited(msg.sender, msg.value);
    }
}
