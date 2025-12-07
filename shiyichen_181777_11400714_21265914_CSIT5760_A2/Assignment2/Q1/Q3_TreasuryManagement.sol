// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
// FIX (Slither): Avoid ^0.8.20 due to known severe compiler issues.

import "./IERC20.sol";

contract TreasuryManagement {
    IERC20 public governanceToken;

    // FIX (Slither): totalVotingPower is set once in the constructor → mark as immutable.
    uint256 public immutable totalVotingPower;

    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    Proposal[] private _proposals;

    // proposalId => voter => voted or not
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount,
        string description
    );
    event Voted(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower
    );
    event Executed(
        uint256 indexed proposalId,
        address indexed to,
        uint256 amount
    );

    // Simple reentrancy guard for executeTransfer (Slither reported reentrancy).
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "ReentrancyGuard: reentrant call");
        locked = true;
        _;
        locked = false;
    }

    constructor(address _governanceToken) {
        require(_governanceToken != address(0), "Invalid token");
        governanceToken = IERC20(_governanceToken);

        // totalVotingPower is assumed to be the total supply of the governance token.
        totalVotingPower = governanceToken.totalSupply();
    }

    // ========= Treasury funding =========

    // Allow the contract to receive ETH so that proposals can transfer it out.
    receive() external payable {}

    // Optional helper to deposit ETH explicitly.
    function deposit() external payable {
        // No extra logic; ETH just accumulates in the contract.
    }

    // ========= Governance logic =========

    function createProposal(
        address to,
        uint256 amount,
        string calldata description
    ) external returns (uint256 proposalId) {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Invalid amount");

        Proposal memory p = Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        });

        _proposals.push(p);
        proposalId = _proposals.length - 1;

        emit ProposalCreated(proposalId, to, amount, description);
    }

    function vote(uint256 proposalId, bool support) external {
        // FIX (Slither: tautology/contradiction):
        // proposalId is uint256, so "proposalId >= 0" is always true.
        // Remove the redundant part and keep only the bounds check.
        require(
            proposalId < _proposals.length,
            "Invalid proposal ID"
        );

        Proposal storage p = _proposals[proposalId];

        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 votingPower = governanceToken.balanceOf(msg.sender);
        require(votingPower > 0, "No voting power");

        hasVoted[proposalId][msg.sender] = true;

        if (support) {
            p.yesVotes += votingPower;
        } else {
            p.noVotes += votingPower;
        }

        emit Voted(proposalId, msg.sender, support, votingPower);
    }

    function executeTransfer(uint256 proposalId) external nonReentrant {
        require(
            proposalId < _proposals.length,
            "Invalid proposal ID"
        );

        Proposal storage p = _proposals[proposalId];

        require(!p.executed, "Already executed");
        require(p.to != address(0), "Invalid recipient");
        require(p.amount > 0, "Invalid amount");
        require(address(this).balance >= p.amount, "Insufficient balance");

        // Common approval condition: yesVotes strictly greater than noVotes.
        require(p.yesVotes > p.noVotes, "Proposal not approved");

        // FIX (Slither: reentrancy in executeTransfer):
        // Use Checks-Effects-Interactions:
        // mark as executed BEFORE transferring ETH.
        p.executed = true;

        // FIX (Slither: low-level call):
        // Replace "p.to.call{value: p.amount}()" with transfer.
        payable(p.to).transfer(p.amount);

        emit Executed(proposalId, p.to, p.amount);
    }

    // ========= View helpers =========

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
        require(proposalId < _proposals.length, "Invalid proposal ID");

        Proposal storage p = _proposals[proposalId];
        return (
            p.to,
            p.amount,
            p.description,
            p.yesVotes,
            p.noVotes,
            p.executed
        );
    }

    function proposalsCount() external view returns (uint256) {
        return _proposals.length;
    }
}
