// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import "@openzeppelin/contracts/utils/Nonces.sol";

/// @title Renewable Energy Credit Token (REC)
contract GovernanceToken is ERC20, ERC20Permit, ERC20Votes {
    constructor() ERC20("GovernanceToken", "GT") ERC20Permit("GovernanceToken") {
        _mint(msg.sender, 1_000_000 ether); 
    }

    // The functions below are overrides required by Solidity.
 
    function _update(address from, address to, uint256 amount) internal override(ERC20, ERC20Votes) {
        super._update(from, to, amount);
    }
 
    function nonces(address owner) public view virtual override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}

/// @title Decentralized Energy Credit Trading Platform
contract TreasuryDAO {
    GovernanceToken immutable public governanceToken;

    enum ProposalStatus { Voting, Executed, Rejected }

    struct Proposal {
        uint256 id;
        address proposer;
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        ProposalStatus status;
        uint256 snapshotBlock;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    uint256 public proposalCount;

    event ProposalCreated(uint256 proposalId, address proposer, address to, uint256 amount, string description);
    event Voted(uint256 proposalId, address voter, bool support, uint256 weight);
    event TransferExecuted(uint256 proposalId, address to, uint256 amount);
    event Rejected(uint256 proposalId);

    constructor(address _governanceToken) payable  {
        governanceToken = GovernanceToken(_governanceToken);
    }

    /// @notice Create a new transfer proposal
    function proposeTransfer(address to, uint256 amount, string memory description) external {
        require(governanceToken.getVotes(msg.sender) > 0, "No voting power");
        require(address(this).balance >= amount, "Insufficient treasury funds");

        proposalCount++;
        Proposal memory prop = Proposal({
            id: proposalCount,
            proposer: msg.sender,
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            status: ProposalStatus.Voting,
            snapshotBlock: block.number
        });
        proposals[proposalCount] = prop;

        emit ProposalCreated(proposalCount, msg.sender, to, amount, description);
    }

    /// @notice Cast a vote on a proposal
    function vote(uint256 proposalId, bool support) external {
        Proposal storage prop = proposals[proposalId];
        require(prop.id != 0, "Proposal not found");
        require(prop.status == ProposalStatus.Voting, "Proposal closed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 weight = governanceToken.getPastVotes(msg.sender, prop.snapshotBlock);
        require(weight > 0, "No voting power at snapshot");

        hasVoted[proposalId][msg.sender] = true;

        if (support) {
            prop.yesVotes += weight;
        } else {
            prop.noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);

        _checkProposalStatus(proposalId);
    }

    // Internal function to check proposal status after each vote
    function _checkProposalStatus(uint256 proposalId) internal {
        Proposal storage prop = proposals[proposalId];
        uint256 total = governanceToken.getPastTotalSupply(prop.snapshotBlock);

        if (prop.yesVotes > total / 2) {
            _executeTransfer(proposalId);
        } else if (prop.noVotes > total / 2) {
            prop.status = ProposalStatus.Rejected;
            emit Rejected(proposalId);
        }
    }

    // Internal function to execute a transfer once approved
    function _executeTransfer(uint256 proposalId) internal {
        Proposal storage prop = proposals[proposalId];
        require(prop.status == ProposalStatus.Voting, "Not executable");

        prop.status = ProposalStatus.Executed;
        // payable(prop.to).transfer(prop.amount);
        // Fix
        (bool ok, ) = payable(prop.to).call{ value: prop.amount }("");
        require(ok, "Transfer failed");

        emit TransferExecuted(proposalId, prop.to, prop.amount);
    }

    /// @notice Allows the DAO treasury to receive Ether
    receive() external payable {}

    /// @notice Returns details of a proposal
    function getProposal(uint256 proposalId) external view returns (
        uint256 id,
        address proposer,
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        ProposalStatus status,
        uint256 snapshotBlock
    ) {
        Proposal storage prop = proposals[proposalId];
        return (
            prop.id,
            prop.proposer,
            prop.to,
            prop.amount,
            prop.description,
            prop.yesVotes,
            prop.noVotes,
            prop.status,
            prop.snapshotBlock
        );
    }
}

