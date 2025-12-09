// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./GovernanceToken.sol";

/**
 * @title TreasuryDAO
 * @dev Decentralized treasury management system with token-weighted voting.
 *      Allows members to propose fund transfers, vote using token-weighted power,
 *      and automatically execute transfers upon majority approval (50% threshold).
 */
contract TreasuryDAO {
    GovernanceToken public governanceToken;
    uint256 public proposalCounter;
    address public admin;

    struct Proposal {
        address to;
        uint256 amount;
        string description;
        bool executed;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 createdAt;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event ProposalCreated(uint256 indexed id, address indexed proposer, address to, uint256 amount, string description);
    event Voted(uint256 indexed id, address indexed voter, bool support, uint256 weight);
    event TransferExecuted(uint256 indexed id, address to, uint256 amount);

    /**
     * @dev Initializes the DAO treasury and assigns initial voting power to deployer
     */
    constructor() {
        admin = msg.sender;
        governanceToken = new GovernanceToken();
        // Grant initial voting power to deployer (1000 tokens)
        governanceToken.mint(msg.sender, 1000e18);
    }

    /**
     * @dev Mints new governance tokens (admin only, for testing/distribution purposes)
     * @param to Recipient address
     * @param amount Amount of tokens to mint
     */
    function mintGovernanceTokens(address to, uint256 amount) external {
        require(msg.sender == admin, "Only admin can mint");
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be greater than zero");
        governanceToken.mint(to, amount);
    }

    /**
     * @dev Allows the contract to receive Ether from DAO contributions
     */
    receive() external payable {}

    /**
     * @dev Creates a new proposal for fund transfer
     * @param to Recipient address for the transfer
     * @param amount Amount of Ether to transfer (in Wei)
     * @param description Description of the proposal purpose
     * @notice Only members with voting power can create proposals
     */
    function proposeTransfer(address to, uint256 amount, string memory description) external {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than zero");
        require(governanceToken.balanceOf(msg.sender) > 0, "No voting power");
        proposalCounter += 1;
        proposals[proposalCounter] = Proposal({
            to: to,
            amount: amount,
            description: description,
            executed: false,
            yesVotes: 0,
            noVotes: 0,
            createdAt: block.timestamp
        });
        emit ProposalCreated(proposalCounter, msg.sender, to, amount, description);
    }

    /**
     * @dev Records a vote on a proposal
     * @param proposalId ID of the proposal to vote on
     * @param support true for yes vote, false for no vote
     * @notice Voting power is proportional to token holdings
     * @notice Each address can only vote once per proposal
     */
    function vote(uint256 proposalId, bool support) external {
        Proposal storage p = proposals[proposalId];
        require(p.to != address(0), "Invalid proposal");
        require(!p.executed, "Proposal already executed");
        require(!hasVoted[proposalId][msg.sender], "Already voted");
        uint256 weight = governanceToken.balanceOf(msg.sender);
        require(weight > 0, "No voting power");
        hasVoted[proposalId][msg.sender] = true;
        if (support) {
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }
        emit Voted(proposalId, msg.sender, support, weight);
    }

    /**
     * @dev Executes a proposal if it has received majority approval (>50% of total voting power)
     * @param proposalId ID of the proposal to execute
     * @notice Requires yesVotes > totalPower / 2
     * @notice Can only be executed once per proposal
     */
    function executeTransfer(uint256 proposalId) external {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");
        require(p.to != address(0), "Invalid proposal");
        uint256 totalPower = governanceToken.totalSupply();
        require(p.yesVotes > totalPower / 2, "Proposal not approved (needs >50%)");
        p.executed = true;
        uint256 amt = p.amount;
        require(address(this).balance >= amt, "Insufficient treasury funds");
        payable(p.to).transfer(amt);
        emit TransferExecuted(proposalId, p.to, amt);
    }

    /**
     * @dev Returns stored proposal details for display and monitoring
     * @param proposalId ID of the proposal to query
     * @return to Recipient address
     * @return amount Transfer amount
     * @return description Proposal description
     * @return executed Whether the proposal has been executed
     * @return yesVotes Total yes votes (weighted)
     * @return noVotes Total no votes (weighted)
     * @return createdAt Timestamp when proposal was created
     */
    function getProposal(uint256 proposalId) external view returns (address to, uint256 amount, string memory description, bool executed, uint256 yesVotes, uint256 noVotes, uint256 createdAt) {
        Proposal storage p = proposals[proposalId];
        return (p.to, p.amount, p.description, p.executed, p.yesVotes, p.noVotes, p.createdAt);
    }
}

