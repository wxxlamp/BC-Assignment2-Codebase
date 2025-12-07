// SPDX-License-Identifier: MIT
// Question 3: Decentralized Treasury Management
// HUANG Yifei - 21189732
pragma solidity ^0.8.20;

contract treasuryManagement {
    struct Proposal {
        uint256 id; // id start with 0
        address proposer;
        address payable to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    Proposal[] public proposals;
    mapping(address => uint256) public balanceOf;
    uint256 public totalSupply;

    mapping(address => uint256) public funds;
    uint256 public totalFunds;

    event tokenTransferred(
        address indexed from, 
        address indexed to,
        uint256 amount
    );
    event proposalCreated(
        uint256 indexed proposalId, 
        address indexed proposer, 
        address indexed to, 
        uint256 amount
    );
    event proposalExecuted(
        uint256 indexed proposalId, 
        address indexed proposer, 
        address indexed to, 
        uint256 amount
    );
    event receiveFund(address funder, uint256 amount);

    constructor() {
        // this is to initialize tokens
        balanceOf[msg.sender] = 1000000;
        totalSupply = 1000000;
    }

    function proposeTransfer(address payable _to, uint256 _amount, string memory _description) public {
        require(balanceOf[msg.sender] != 0, "Not a token holder");
        require(totalFunds >= _amount, "Insufficient ETH funds");
        uint256 _id = proposals.length;
        proposals.push(
            Proposal({
                id: _id, 
                proposer: msg.sender,
                to: _to, 
                amount: _amount, 
                description: _description,
                yesVotes: 0,
                noVotes: 0,
                executed: false
            })
        );
        emit proposalCreated(
            _id, 
            msg.sender, 
            _to, 
            _amount);
    }

    function vote(uint256 proposalId, bool support) public {
        if(support){
            proposals[proposalId].yesVotes += balanceOf[msg.sender];
        }else{
            proposals[proposalId].noVotes += balanceOf[msg.sender];
        }
        if(proposals[proposalId].yesVotes > totalSupply/2){
            executeTransfer(proposalId);
        }
    }

    function executeTransfer(uint256 proposalId) public payable {
        require(!proposals[proposalId].executed, "Proposal already executed");
        proposals[proposalId].executed = true;
        emit proposalExecuted(
            proposalId, 
            proposals[proposalId].proposer, 
            proposals[proposalId].to, 
            proposals[proposalId].amount);
        payable(proposals[proposalId].to).transfer(proposals[proposalId].amount);
    }

    function getProposal(uint256 proposalId) public view returns (Proposal memory){
        return proposals[proposalId];
    }

    function transferTokens(address _to, uint256 _amount) public {
        require(balanceOf[msg.sender] >= _amount, "Insufficient balance");
        balanceOf[msg.sender] -= _amount;
        balanceOf[_to] += _amount;
        emit tokenTransferred(msg.sender, _to, _amount);
    }

    function fund() public payable {
        require(msg.value > 0, "Invalid funding amount");
        totalFunds += msg.value;
        emit receiveFund(msg.sender, msg.value);
    }

}