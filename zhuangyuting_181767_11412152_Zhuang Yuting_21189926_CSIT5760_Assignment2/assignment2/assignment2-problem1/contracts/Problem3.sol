// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26; 
/**
 * ✔ FIX (V4): Updated from ^0.8.20 → ^0.8.26 to avoid Solidity compiler bugs
 */

/// @title Simple Treasury with token-weighted proposals and voting (Problem 3)
/// @author Zhuang Yuting
/// @notice DAO treasury where members can propose and vote on fund transfers using token-weighted voting
contract TreasuryDAO {
    /**
     * ✔ FIX (V5): admin should be immutable
     *   Prevents unexpected reassignment & saves gas
     */
    address public immutable admin;

    uint256 public totalVotingPower;

    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        mapping(address => bool) hasVoted;
    }

    Proposal[] private proposals;
    uint256 public proposalCount;

    mapping(address => uint256) public votingPower;

    // Events
    event ProposalCreated(uint256 proposalId, address indexed proposer, address to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event Deposited(address indexed from, uint256 amount);

    /**
     * ✔ FIX (V1): Missing event for a critical state update
     */
    event TotalVotingPowerUpdated(uint256 oldTotal, uint256 newTotal);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Admin only");
        _;
    }

    constructor() {
        admin = msg.sender; // immutable assignment
        totalVotingPower = 1000;
        votingPower[admin] = totalVotingPower;
    }

    /// @notice Deposit Ether into the treasury
    function deposit() external payable {
        require(msg.value > 0, "No ETH sent");
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Create a transfer proposal
    function proposeTransfer(address to, uint256 amount, string memory description)
        external
        returns (uint256)
    {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be > 0");

        Proposal storage p = proposals.push();
        p.to = to;
        p.amount = amount;
        p.description = description;

        uint256 pid = proposalCount;
        proposalCount += 1;

        emit ProposalCreated(pid, msg.sender, to, amount, description);
        return pid;
    }

    /// @notice Vote on a proposal with your token-weighted power
    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposalCount, "Invalid proposal");

        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");

        uint256 weight = votingPower[msg.sender];
        require(weight > 0, "No voting power");
        require(!p.hasVoted[msg.sender], "Already voted");

        p.hasVoted[msg.sender] = true;

        if (support) {
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);
    }

    /// @notice Execute transfer if yesVotes > 50% of total voting power
    function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposalCount, "Invalid proposal");
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");
        require(address(this).balance >= p.amount, "Insufficient treasury balance");

        // yesVotes > 50%
        require(p.yesVotes * 100 > totalVotingPower * 50, "Not enough yes votes");

        /**
         * ✔ FIX (V2: Reentrancy)
         *   Follow the Checks-Effects-Interactions pattern:
         *   1. state update
         *   2. event emit (safe)
         *   3. external transfer last
         */
        p.executed = true; // EFFECT: update state first
        emit ProposalExecuted(proposalId, p.to, p.amount); // safe before external call

        // INTERACTION: external call last
        payable(p.to).transfer(p.amount);
    }

    /// @notice Read proposal details (excluding mapping)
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
        require(proposalId < proposalCount, "Invalid proposal");

        Proposal storage p = proposals[proposalId];
        return (p.to, p.amount, p.description, p.yesVotes, p.noVotes, p.executed);
    }

    /// @notice Admin can assign voting power
    function assignVotingPower(address account, uint256 power) external onlyAdmin {
        require(account != address(0), "Zero address");
        votingPower[account] = power;
    }

    /// @notice Admin can update the total voting power
    function setTotalVotingPower(uint256 newTotal) external onlyAdmin {
        require(newTotal > 0, "Must be > 0");

        /**
         * ✔ FIX (V1): Missing event for state variable update
         */
        emit TotalVotingPowerUpdated(totalVotingPower, newTotal);

        totalVotingPower = newTotal;
    }
}
