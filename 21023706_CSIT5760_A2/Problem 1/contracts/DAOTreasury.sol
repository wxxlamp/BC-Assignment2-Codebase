// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @author LAM Calvin, SID:21023706

// My Test:
// Environment: REMIX VM (Prague)
// Member:["0x5B38Da6a701c568545dCfcB03FcB875f56beddC4", "0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2", "0x4B20993Bc481177ec7E8f571ceCaE8A9e22C02db", "0x78731D3Ca6b7E34aC0F824c42a7cC18A495cabaB", "0x617F2E2fD72FD9D5503197092aC168c91465E7f2"]
// weight:[100,200,150,300,20], Total:770
// Tested Proposed Receiver: 0x17F6AD8Ef982297579C203069C1DbfFE4348c372

contract DAOTreasury {
    // Proposal structure
    struct Proposal {
        address proposer;
        address recipient;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        uint256 createTime;
        uint256 executeTime;
        mapping(address => bool) voted;
    }

    // State
    uint256 private totalVotingPower;              // sum of all voter weights
    mapping(address => uint256) private votingPower; // individual voting weights
    mapping(uint256 => Proposal) private proposals;
    uint256 private proposalCount;

    // Events
    event ProposalCreated(
        uint256 proposalId,
        address proposer,
        address recipient,
        uint256 amount,
        string description,
        uint256 time
    );
    event Voted(uint256 proposalId, address voter, bool support, uint256 weight);
    event TransferExecuted(uint256 proposalId, address recipient, uint256 amount, uint256 time);

    // Accept Ether as DAO funding
    // Use the VM provide and transact ETH for testing at the low level interactions sections
    receive() external payable {}

    // Constructor: assigns initial voting power
    constructor(address[] memory members, uint256[] memory weights) {
        uint256 len = members.length;
        require(len == weights.length, "Length mismatch");

        for (uint256 i = 0; i < len; ) {
            address member = members[i];
            uint256 weight = weights[i];

            votingPower[member] = weight;
            totalVotingPower += weight;

            unchecked {
                i++;
            }
        }
    }

    // Proposal creation
    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external returns (uint256) {
        require(votingPower[msg.sender] > 0, "Not a DAO member"); // Restrict to only DAO member
        require(amount > 0, "Invalid amount"); // Invalid entries
        require(address(this).balance >= amount, "Insufficient treasury");

        uint256 id = proposalCount++; // proposal id
        Proposal storage p = proposals[id];
        p.proposer = msg.sender;
        p.recipient = to;
        p.amount = amount;
        p.description = description;
        p.createTime = block.number;

        emit ProposalCreated(id, msg.sender, to, amount, description, block.number);
        return id;
    }

    // Weighted voting
    // Enter Vote like: [proposalId], true/false
    // E.g. 0, true => vote yes for the proposal with id 0
    function vote(uint256 proposalId, bool support) external {
        require(proposalId < proposalCount, "Proposal does not exist");
        Proposal storage p = proposals[proposalId];
        require(p.createTime > 0, "Proposal not found");
        require(votingPower[msg.sender] > 0, "No a Member");
        require(!p.voted[msg.sender], "Already voted"); // Only can vote once only for each member

        p.voted[msg.sender] = true;
        uint256 weight = votingPower[msg.sender];

        if (support) {
            // Track and count yes votes
            p.yesVotes += weight;
        } else {
            p.noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);

        // Auto-execute if YES > 50% of weight
        if (!p.executed && p.yesVotes * 2 > totalVotingPower && address(this).balance >= p.amount) {
            _execute(proposalId);
        }
    }

    // Anyone can execute if passed and not yet executed
    function executeTransfer(uint256 proposalId) external {
        require(proposalCount > 0, "No proposal exists yet!");
        require(proposalId < proposalCount, "Proposal id invalid!");
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");
        require(p.yesVotes * 2 > totalVotingPower, "Not enough yes votes");
        require(address(this).balance >= p.amount, "Insufficient funds");
        _execute(proposalId);
    }

    // Internal: perform transfer
    function _execute(uint256 proposalId) internal {
        Proposal storage p = proposals[proposalId];
        p.executed = true;
        p.executeTime = block.number;
        payable(p.recipient).transfer(p.amount);
        emit TransferExecuted(proposalId, p.recipient, p.amount, block.number);
    }

    // Get proposal summary by proposalId
    function getProposal(
        uint256 proposalId
    )
        external
        view
        returns (
            address proposer,
            address recipient,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed,
            uint256 createTime,
            uint256 executeTime
        )
    {
        Proposal storage p = proposals[proposalId];
        proposer = p.proposer;
        recipient = p.recipient;
        amount = p.amount;
        description = p.description;
        yesVotes = p.yesVotes;
        noVotes = p.noVotes;
        executed = p.executed;
        createTime = p.createTime;
        executeTime = p.executeTime;
    }
}
