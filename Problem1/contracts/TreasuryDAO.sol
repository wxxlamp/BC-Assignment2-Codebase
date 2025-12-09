// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title TreasuryDAO
/// @notice Simple decentralized treasury: proposals can be created and executed based on token holdings (paid in Ether)
/// @dev This implementation uses an external governance token contract's balanceOf / totalSupply to measure voting power
interface IERC20Basic {
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

contract TreasuryDAO {
    IERC20Basic public governanceToken;
    address public admin;

    struct Proposal {
        address to;
        uint256 amount; // wei
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        uint256 createdAt;
    }

    Proposal[] public proposals;

    // mapping: proposalId => voter => voted?
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    // Events
    event ProposalCreated(uint256 indexed id, address indexed proposer, address to, uint256 amount, string description);
    event Voted(uint256 indexed id, address indexed voter, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed id, address indexed to, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, "only admin");
        _;
    }

    constructor(address tokenAddress) {
        require(tokenAddress != address(0), "zero token");
        governanceToken = IERC20Basic(tokenAddress);
        admin = msg.sender;
    }

    /// @notice Create a proposal (anyone can propose)
    function proposeTransfer(address to, uint256 amount, string calldata description) external {
        require(to != address(0), "zero to");
        require(amount > 0, "amount>0");
        proposals.push(Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false,
            createdAt: block.timestamp
        }));
        uint256 id = proposals.length - 1;
        emit ProposalCreated(id, msg.sender, to, amount, description);
    }

    /// @notice Vote on a proposal based on token holdings (one vote per address)
    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposals.length, "invalid id");
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "already executed");
        require(!hasVoted[proposalId][msg.sender], "already voted");

        uint256 weight = governanceToken.balanceOf(msg.sender);
        require(weight > 0, "no voting power");

        hasVoted[proposalId][msg.sender] = true;
        if (support) {
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);
    }

    /// @notice Execute proposal: executes when yes votes > 50% of total voting power
    function executeTransfer(uint256 proposalId) external {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");

        // Get the total voting rights and calculate whether it exceeds 50%
        uint256 totalVotingPower = governanceToken.totalSupply();
        require(p.yesVotes * 100 > totalVotingPower * 50, "Insufficient support");

        p.executed = true;
        payable(p.to).transfer(p.amount);
        emit ProposalExecuted(proposalId, p.to, p.amount);
    }

    /// @notice Get the number of proposals
    function getProposalCount() external view returns (uint256) {
        return proposals.length;
    }

    /// @notice Receive external funding (DAO members can send ETH directly to the contract)
    receive() external payable {}
    fallback() external payable {}
}
