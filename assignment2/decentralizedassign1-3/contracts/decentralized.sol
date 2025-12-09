// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract DecentralizedTreasury {
    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    ERC20 public votingToken;
    uint256 public totalVotingPower;
    mapping(uint256 => Proposal) public proposals;
    uint256 public proposalCount;

    event ProposalCreated(uint256 id, address to, uint256 amount, string description);
    event Voted(uint256 id, address voter, bool support, uint256 weight);
    event TransferExecuted(uint256 id, address to, uint256 amount);

    constructor(address _votingToken) {
        votingToken = ERC20(_votingToken);
        totalVotingPower = votingToken.totalSupply();
    }

    function proposeTransfer(address to, uint256 amount, string memory description) external {
        proposalCount++;
        proposals[proposalCount] = Proposal({
            to: to,
            amount: amount,
            description: description,
            yesVotes: 0,
            noVotes: 0,
            executed: false
        });
        emit ProposalCreated(proposalCount, to, amount, description);
    }

    function vote(uint256 proposalId, bool support) external {
        require(!proposals[proposalId].executed, "Proposal already executed");
        uint256 weight = votingToken.balanceOf(msg.sender);
        require(weight > 0, "No voting power");

        if (support) {
            proposals[proposalId].yesVotes += weight;
        } else {
            proposals[proposalId].noVotes += weight;
        }
        emit Voted(proposalId, msg.sender, support, weight);
    }

    function executeTransfer(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Already executed");
        require(totalVotingPower > 0, "Total voting power is zero");
        require(proposal.yesVotes > totalVotingPower / 2, "Insufficient votes");

        proposal.executed = true;
        payable(proposal.to).transfer(proposal.amount);
        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
    }
    // 仅用于测试，允许模拟其他地址投票
function voteAs(address voter, uint256 proposalId, bool support) external {
    require(msg.sender == address(this), "Only TreasuryTest can call this");
    uint256 weight = votingToken.balanceOf(voter);
    require(weight > 0, "No voting power");

    if (support) {
        proposals[proposalId].yesVotes += weight;
    } else {
        proposals[proposalId].noVotes += weight;
    }
    emit Voted(proposalId, voter, support, weight);
}

    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        return proposals[proposalId];
    }

    receive() external payable {}
}