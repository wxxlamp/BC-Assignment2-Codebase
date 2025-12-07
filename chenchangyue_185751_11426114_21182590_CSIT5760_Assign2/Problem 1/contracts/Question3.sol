// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract TreasuryManagement {
    // Assume this is the governance token for voting power
    IERC20 public immutable governanceToken;

    // Proposal struct
    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    // Proposals array
    Proposal[] public proposals;

    // Total voting power (assumed total supply of governance token)
    function totalVotingPower() public view returns (uint256) {
        return governanceToken.totalSupply();
    }

    // Voted mapping: proposalId => voter => voted
    mapping(uint256 => mapping(address => bool)) private hasVoted;

    // Events
    event ProposalCreated(uint256 indexed proposalId, address to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address voter, bool support, uint256 weight);
    event TransferExecuted(uint256 indexed proposalId, address to, uint256 amount);

    constructor(address _governanceToken) {
        require(_governanceToken != address(0), "Invalid token address");
        governanceToken = IERC20(_governanceToken);
    }

    // Create a proposal
    function proposeTransfer(address to, uint256 amount, string memory description) external {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be greater than 0");
        require(bytes(description).length > 0, "Description cannot be empty");

        uint256 proposalId = proposals.length;
        proposals.push(Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        }));

        emit ProposalCreated(proposalId, to, amount, description);
    }

    // Vote on a proposal
    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage prop = proposals[proposalId];
        require(!prop.executed, "Proposal already executed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 weight = governanceToken.balanceOf(msg.sender);
        require(weight > 0, "No voting power");

        if (support) {
            prop.yesVotes += weight;
        } else {
            prop.noVotes += weight;
        }

        hasVoted[proposalId][msg.sender] = true;
        emit Voted(proposalId, msg.sender, support, weight);
    }

    // Execute transfer if approved
    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal storage prop = proposals[proposalId];
        require(!prop.executed, "Already executed");
        require(address(this).balance >= prop.amount, "Insufficient treasury balance");

        uint256 totalVotes = prop.yesVotes + prop.noVotes;
        require(totalVotes > 0, "No votes yet");
        require(prop.yesVotes > totalVotingPower() / 2, "Majority not reached");

        // Effects: Update state first
        prop.executed = true;

        // Interactions: Transfer Ether
        payable(prop.to).transfer(prop.amount);

        // Emit event last
        emit TransferExecuted(proposalId, prop.to, prop.amount);
    }

    // Get proposal details
    function getProposal(uint256 proposalId) external view returns (address, uint256, string memory, uint256, uint256, bool) {
        require(proposalId < proposals.length, "Invalid proposal ID");
        Proposal memory prop = proposals[proposalId];
        return (prop.to, prop.amount, prop.description, prop.yesVotes, prop.noVotes, prop.executed);
    }

    // Allow receiving Ether
    receive() external payable {}
}