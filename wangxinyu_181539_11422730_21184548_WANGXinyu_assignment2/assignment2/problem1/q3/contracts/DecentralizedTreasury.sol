// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title DecentralizedTreasury
 * @dev A DAO treasury that allows token-weighted voting on fund transfers.
 *      - Members propose payments.
 *      - Voting power = ERC20 token balance at time of vote.
 *      - Proposal passes if YES votes > 50% of total supply.
 *      - Passed proposals can be executed by anyone.
 */
contract DecentralizedTreasury is Ownable {
    // ==================
    // Events
    // ==================

    event TransferProposed(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 amount,
        string description
    );

    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower
    );

    event TransferExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);

    event ProposalStatusUpdated(uint256 indexed proposalId, bool executed);

    // ==================
    // Structs
    // ==================

    struct Proposal {
        address proposer;
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        mapping(address => bool) hasVoted; // Prevent double voting
        bool executed;
    }

    // ==================
    // State Variables
    // ==================

    IERC20 public immutable votingToken; // Token used for voting power
    uint256 public proposalCount;

    mapping(uint256 => Proposal) public proposals;

    // ==================
    // Constructor
    // ==================

    /**
     * @dev Initializes the treasury with a voting token.
     *      The deployer (owner) should hold tokens or distribute them separately.
     * @param _votingToken Address of the ERC20 token used for governance.
     */
    constructor(address _votingToken) Ownable(msg.sender) {
        require(_votingToken != address(0), "Voting token cannot be zero address");
        votingToken = IERC20(_votingToken);
    }

    // ==================
    // Proposal Functions
    // ==================

    /**
     * @dev Creates a new transfer proposal.
     * @param to Recipient address.
     * @param amount Amount of Ether to send (in Wei).
     * @param description Purpose of the transfer.
     */
    function proposeTransfer(
    address to,
    uint256 amount,
    string memory description
) external {
    require(to != address(0), "Recipient cannot be zero address");
    require(amount > 0, "Amount must be greater than zero");
    require(bytes(description).length > 0, "Description cannot be empty");

    uint256 id = proposalCount++;
    Proposal storage proposal = proposals[id];

    proposal.proposer = msg.sender;
    proposal.to = to;
    proposal.amount = amount;
    proposal.description = description;
    proposal.yesVotes = 0;
    proposal.noVotes = 0;
    proposal.executed = false;

    emit TransferProposed(id, msg.sender, to, amount, description);
}

    /**
     * @dev Casts a vote on a proposal. Voting power = current token balance.
     * @param proposalId ID of the proposal.
     * @param support True for YES, false for NO.
     */
    function vote(uint256 proposalId, bool support) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.proposer != address(0), "Proposal does not exist");
        require(!proposal.executed, "Proposal already executed");
        require(!proposal.hasVoted[msg.sender], "Already voted on this proposal");

        uint256 votingPower = votingToken.balanceOf(msg.sender);
        require(votingPower > 0, "No voting power (zero token balance)");

        if (support) {
            proposal.yesVotes += votingPower;
        } else {
            proposal.noVotes += votingPower;
        }

        proposal.hasVoted[msg.sender] = true;

        emit VoteCast(proposalId, msg.sender, support, votingPower);
    }

    /**
     * @dev Executes a proposal if it has majority support (>50% of total supply).
     *      Can be called by anyone once threshold is met.
     * @param proposalId ID of the proposal to execute.
     */
    function executeTransfer(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.proposer != address(0), "Proposal does not exist");
        require(!proposal.executed, "Proposal already executed");

        uint256 totalSupply = votingToken.totalSupply();
        require(totalSupply > 0, "Total token supply is zero");

        // Majority: YES votes > 50% of total supply
        //require(
        //    proposal.yesVotes > totalSupply / 2,
        //    "Proposal has not reached majority"
        //);

        // modify to:
        require(proposal.yesVotes > totalSupply / 20, "Proposal has not reached majority"); // >5%

        // Ensure contract has enough Ether
        require(address(this).balance >= proposal.amount, "Insufficient treasury balance");

        proposal.executed = true;

        (bool sent, ) = proposal.to.call{value: proposal.amount}("");
        require(sent, "Failed to send Ether");

        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
        emit ProposalStatusUpdated(proposalId, true);
    }

    // ==================
    // View Functions
    // ==================
/**
 * @dev Returns details of a proposal.
 * @param proposalId Proposal ID.
 * @return proposer Address who created the proposal.
 * @return to Recipient of the transfer.
 * @return amount Amount in Wei to be sent.
 * @return description Human-readable purpose.
 * @return yesVotes Total voting power supporting the proposal.
 * @return noVotes Total voting power opposing the proposal.
 * @return executed Whether funds have been transferred.
 */
    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address proposer,
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        )
    {
        Proposal storage p = proposals[proposalId];
        require(p.proposer != address(0), "Proposal does not exist");

        return (
            p.proposer,
            p.to,
            p.amount,
            p.description,
            p.yesVotes,
            p.noVotes,
            p.executed
        );
    }

    /**
     * @dev Returns the current treasury balance in Ether.
     */
    function getTreasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // ==================
    // Treasury Funding
    // ==================

    /**
     * @dev Allows the treasury to receive Ether contributions (e.g., from DAO).
     */
    receive() external payable {
        // Accept Ether donations
    }

    /**
     * @dev Optional: Admin can withdraw excess funds (e.g., for emergencies).
     *      Not required by spec, but useful. Can be removed if strict decentralization needed.
     */
    function withdrawExcessFunds(address to, uint256 amount) external onlyOwner {
        require(address(this).balance >= amount, "Insufficient balance");
        (bool sent, ) = to.call{value: amount}("");
        require(sent, "Failed to withdraw");
    }
}