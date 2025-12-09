// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import {ERC20} from"contracts/openzeppelin-contracts-5.5.0/contracts/token/ERC20/ERC20.sol";

contract TreasuryMangagement is ERC20("testName","testSymbol"){

    uint public DAOtreasury;
    address immutable public  deployer;
    uint public immutable perTokenPower;
    mapping(address=>uint) public votePower;
    mapping(address=>uint) public holds;
    struct Proposal {
        address from;
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes; // already multiplied by 0.5 logic
        uint256 noVotes;
        bool executed;
        mapping(address => bool) voted;
    }
    Proposal[] private proposals ;
  event ProposalCreated(uint256 id, address proposer, address to, uint256 amount, string description);
    event Voted(uint256 id, address voter, bool support, uint256 weight);
    event Executed(uint256 id, address to, uint256 amount);


    constructor(){
        perTokenPower=2;
        deployer=msg.sender;
        _mint(msg.sender,100);//depolyer coins initialization
        votePower[msg.sender]=perTokenPower*balanceOf(msg.sender);

    }

    function  proposeTransfer  (address to, uint256 amount, string memory description)external{
        
        uint256 id = proposals.length;
        Proposal storage p=proposals.push();
        p.from=msg.sender;
        p.to = to;
        p.amount = amount;
        p.description = description;



        emit ProposalCreated(id, msg.sender, to, amount, description);

    }
    function vote(uint256 proposalId,bool support)external{
        require(proposalId < proposals.length, "Not found");
        Proposal storage p = proposals[proposalId];

        require(!p.executed, "Executed");
        require(!p.voted[msg.sender], "Voted");


        uint256 tokenBalance = balanceOf(msg.sender);

        require(tokenBalance > 0, "No token");

        // vote power = token * 0.5 → multiply token by 1 then divide by 2
        uint256 voteWeight = tokenBalance*perTokenPower;

        p.voted[msg.sender] = true;

        if (support) {
            p.yesVotes += voteWeight;
        } else {
            p.noVotes += voteWeight;
        }
        emit Voted(proposalId, msg.sender, support, voteWeight);

    }

    
function executeTransfer(uint256 proposalId) external {
        require(proposalId < proposals.length, "Not found");
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Executed");

        //>50% yes =>pass
        uint256 totalTokenSupply = totalSupply();
        uint256 majorityThreshold = perTokenPower*totalTokenSupply/2;

        require(p.yesVotes > majorityThreshold, "Not passed");

        require(address(this).balance >= p.amount, "No funds");

        p.executed = true;

        transferFrom(p.from, p.to, p.amount);
        emit Executed(proposalId, p.to, p.amount);
    }

    function getProposal(uint256 proposalId)
        external
        view
        returns (
            address from,
            address to,
            uint256 amount,
            string memory description,
            uint256 yesVotes,
            uint256 noVotes,
            bool executed
        )
    {
        Proposal storage p = proposals[proposalId];
        return (p.from,p.to, p.amount, p.description, p.yesVotes, p.noVotes, p.executed);
    }



}

