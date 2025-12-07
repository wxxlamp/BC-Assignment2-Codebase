// SPDX-License-Identifier: MIT
pragma solidity 0.8.21; //fix:change ^ to exact version

// interface IERC20 {
//     function balanceOf(address account) external view returns (uint256);
// }

contract Treasury {
    // uint256 public proposalCount;//bug
    // uint256 public totalDonations;//bug
    uint256 private proposalCount;//fix
    uint256 private totalDonations;//fix
    mapping(address => uint256) private donorAmounts;//fix:public->private
    struct Proposal {
        address proposer;
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
        mapping(address => bool) voted;
    }

    mapping(uint256 => Proposal) private proposals;//fix:public->private

    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, address to, uint256 amount, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool support, uint256 weight);
    event TransferExecuted(uint256 indexed proposalId, address indexed to, uint256 amount);
    event Donation(address donor, uint256 amount);
    constructor() {
        proposalCount = 0;
        totalDonations = 0;
    }

    function proposeTransfer(address to, uint256 amount, string memory description) public  {//fix:external->public
        proposalCount++;
        Proposal storage p = proposals[proposalCount];
        p.proposer = msg.sender;
        p.to = to;
        p.amount = amount;
        p.description = description;
        p.yesVotes = 0;
        p.noVotes = 0;
        p.executed = false;
        // p.voted=mapping(address => bool)(); 
        emit ProposalCreated(proposalCount, msg.sender, to, amount, description);
    }
    
    function vote(uint256 proposalId, bool support) public {//fix:external->public
        require(donorAmounts[msg.sender]>0,"cant vote");
        // Proposal storage p = proposals[proposalId];
        require(!proposals[proposalId].voted[msg.sender], "Already voted");
        require(!proposals[proposalId].executed, "Proposal already executed");

        uint256 weight = donorAmounts[msg.sender];
       

        proposals[proposalId].voted[msg.sender] = true;
        if (support) {
            proposals[proposalId].yesVotes += weight;
        } else {
            proposals[proposalId].noVotes += weight;
        }

        emit Voted(proposalId, msg.sender, support, weight);
    }

    function executeTransfer(uint256 proposalId) public {//fix:external->public
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");

        uint totalVote= p.yesVotes+p.noVotes;
        require(p.yesVotes > totalVote / 2, "Not enough support");

        p.executed = true;
        // payable(p.to).transfer(p.amount);//

        emit TransferExecuted(proposalId, p.to, p.amount);
        // fix:transfer -> call{value:...}
        (bool success, ) = payable(p.to).call{value: p.amount}("");
        require(success, "Transfer failed");
    }

    function getProposal(uint256 proposalId) public view returns (//fix:external->public
        address proposer,
        address to,
        uint256 amount,
        string memory description,
        uint256 yesVotes,
        uint256 noVotes,
        bool executed
    ) {
        Proposal storage p = proposals[proposalId];
        return (p.proposer, p.to, p.amount, p.description, p.yesVotes, p.noVotes, p.executed);
    }

    function donate() public payable {
        donorAmounts[msg.sender] += msg.value;
        totalDonations += msg.value;
        emit Donation(msg.sender, msg.value);
    }
    function getProposalCount() public view returns (uint256){
        return proposalCount;
    }
    function getTotalDonations() public view returns (uint256){
        return totalDonations;
    }
    function getDonorAmounts(address addr ) public view returns(uint256){
        return donorAmounts[addr ];
    }
    function getB() public view returns(uint256){
        return address(this).balance;
    }
}
