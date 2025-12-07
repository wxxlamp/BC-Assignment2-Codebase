// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract DecentralizedTreasuryManagement is ERC20 {
    uint256 public constant MIN_VOTE_THRESHOLD_PERCENT = 50;
    address public immutable ADMIN;
    struct Proposal {
        address payable to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }
    Proposal[] public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    error NotAdmin();
    error AlreadyTokenHolder();
    error ProposalExecuted();
    error AlreadyVoted();
    error NoVotingPower();
    error InsufficientVotes();
    error InsufficientTreasuryBalance();

    event ProposalCreated(uint256 indexed proposalId, address to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event TransferExecuted(uint256 indexed proposalId, address to, uint256 amount);
    event TokenHolderAdded(address indexed holder, uint256 amount);

    constructor() ERC20("TreasuryManagementToken", "TMT") {
        ADMIN = msg.sender;
        _mint(msg.sender, 1000 ether);
    }

    function addTokenHolder(address holder, uint256 amount) external {
        if (msg.sender != ADMIN) revert NotAdmin();
        if (balanceOf(holder) > 0) revert AlreadyTokenHolder();
        _mint(holder, amount);
        emit TokenHolderAdded(holder, amount);
    }

    function proposeTransfer(
        address payable to,
        uint256 amount,
        string memory description
    ) external {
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

    function vote(uint256 proposalId, bool support) external {
        Proposal storage prop = proposals[proposalId];
        if (prop.executed) revert ProposalExecuted();
        if (hasVoted[proposalId][msg.sender]) revert AlreadyVoted();
        uint256 weight = balanceOf(msg.sender);
        if (weight == 0) revert NoVotingPower();
        if (support) {
            prop.yesVotes += weight;
        } else {
            prop.noVotes += weight;
        }
        hasVoted[proposalId][msg.sender] = true;
        emit Voted(proposalId, msg.sender, support, weight);
        uint256 threshold = (totalSupply() * MIN_VOTE_THRESHOLD_PERCENT) / 100;
        if (prop.yesVotes >= threshold) {
            _executeTransfer(proposalId);
        }
    }

    function executeTransfer(uint256 proposalId) external {
        _executeTransfer(proposalId);
    }

    function _executeTransfer(uint256 proposalId) private {
        Proposal storage prop = proposals[proposalId];
        if (prop.executed) revert ProposalExecuted();
        uint256 threshold = (totalSupply() * MIN_VOTE_THRESHOLD_PERCENT) / 100;
        if (prop.yesVotes < threshold) revert InsufficientVotes();
        if (address(this).balance < prop.amount) revert InsufficientTreasuryBalance();
        prop.executed = true;
        prop.to.transfer(prop.amount);
        emit TransferExecuted(proposalId, prop.to, prop.amount);
    }

    function getProposal(uint256 proposalId) external view returns (
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        bool executed
    ) {
        Proposal storage prop = proposals[proposalId];
        return (prop.to, prop.amount, prop.description, prop.yesVotes, prop.noVotes, prop.executed);
    }

    receive() external payable {}
}