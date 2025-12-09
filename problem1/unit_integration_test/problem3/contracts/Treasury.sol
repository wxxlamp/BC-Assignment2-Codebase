// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;
import "./Token.sol";

contract Treasury is Governance_Token{

    event ProposalCreated(uint256 proposalId, address to, uint256 amount, string description);
    event Vote(uint256 proposalId, address voter, bool support, uint256 votingPower);
    event TransferExecuted(uint256 proposalId);
    event DelegatedVote(uint256 proposalId, address indexed delegator, address indexed voter, bool support);
    event OwnerChanged(address indexed previousOwner, address indexed newOwner);
    event FundsDeposited(address indexed from, uint256 amount);
    event ChangeOwner(address indexed owner, address indexed newOwner);

    struct proposal{
        uint256 proposalId;
        address to;
        uint256 amount;
        string description;
        bool done;
    }

    uint256 public constant THRESHOLD = 50;

    uint256 public proposal_count;

    //proposalId -> proposal
    mapping(uint256 => proposal) proposals;

    //if voted  propsalId -> (address -> ifVoted)
    mapping(uint256=>mapping(address => bool)) voted; 

    //vote status for each proposal  proposalId -> token based voted power
    mapping(uint256 => uint256) forvotes;
    mapping(uint256=>uint256) againstvotes;

    //delegate vote to others  delegator -> (propsalId -> voter)
    mapping(address => mapping(uint256 => address)) delegateVote;

    modifier proposalExists(uint256 proposalId) {
        require(proposalId > 0 && proposalId <= proposal_count, "Proposal does not exist");
        _;
    }
    modifier proposalActive(uint256 proposalId) {
        require(!proposals[proposalId].done, "Proposal already executed");
        _;
    }
    constructor(uint256 _initialTokenSupply) 
            Governance_Token(_initialTokenSupply) payable {
        
        owner = msg.sender;
        proposal_count = 0;

        emit FundsDeposited(msg.sender,msg.value);
        
    }    

    function changeOwner(address _newOwner) public onlyOwner{
        require(_newOwner != address(0), "New owner cannot be zero address");
        owner = _newOwner;
        emit ChangeOwner(owner, _newOwner);
    }

    //check shared fund
    function getSharedFund() public view returns(uint256){
        return address(this).balance;
    }
    //add shared fund
    function addSharedFund() public payable onlyOwner{
        emit FundsDeposited(msg.sender,msg.value);
    }

    //delegate others to vote for oneself
    function delegateOthers(uint256 proposalId, address delegatee) public proposalExists(proposalId) proposalActive(proposalId){  
        require(balance[msg.sender] > 0, "don't have token to delegate");
        require(delegateVote[msg.sender][proposalId] == address(0), "already delegated");
        require(delegatee != msg.sender, "can't delegate yourself");
        require(delegatee != address(0), "invalid address");
        require(voted[proposalId][msg.sender] != true, "cannot delegate already voted proposal");
        
        delegateVote[msg.sender][proposalId] = delegatee;
    }
    //vote for others
    function voteForOthers(uint256 _proposalId, address delegator, bool support) public proposalExists(_proposalId) proposalActive(_proposalId){
        require(delegateVote[delegator][_proposalId] == msg.sender, "you don't have permission to vote for others");
        require(balance[delegator] > 0, "the person you vote for doesn't have token to vote");
        require(delegator != msg.sender, "can't vote for yourself in here");
        require(delegator != address(0), "invalid address");
        require(voted[_proposalId][delegator] != true, "the proposal you vote for others is already voted");
        
        uint256 votingPower = balance[delegator];

        voted[_proposalId][delegator] = true;
        
        //add to proposal accumulated power
        if(support){
            forvotes[_proposalId] += votingPower;
        }
        else{
            againstvotes[_proposalId] += votingPower;
        }

        emit DelegatedVote(_proposalId, delegator, msg.sender, support);
        emit Vote(_proposalId,delegator,support,votingPower);

        //check if pass threshold

        uint256 totalvotes =  forvotes[_proposalId] + againstvotes[_proposalId];

        bool reachNum = totalvotes >= (totalSupply * THRESHOLD) / 100;

        bool majority = forvotes[_proposalId] > againstvotes[_proposalId];

        if(reachNum&&majority){
            _executeTransfer(_proposalId);
        }
    }

    //propose a transfer proposal
    function proposeTransfer(address to, uint256 amount, string memory description) public returns(uint256){
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be positive");
        require(amount <= address(this).balance, "Insufficient treasury balance");
        require(bytes(description).length > 0, "Description cannot be empty");

        proposal_count += 1;
        uint256 newProposalId = proposal_count;

        proposals[newProposalId] = proposal(newProposalId, to, amount, description,false);

        emit ProposalCreated(newProposalId, to, amount, description);

        return newProposalId;
    }

    //vote for a proposal
    function vote(uint256 _proposalId, bool support) public proposalExists(_proposalId) proposalActive(_proposalId){

        require(voted[_proposalId][msg.sender] != true, "already voted");
        require(balance[msg.sender] > 0, "No voting power");

        uint256 votingPower = balance[msg.sender];

        voted[_proposalId][msg.sender] = true;
        
        //add to proposal accumulated power
        if(support){
            forvotes[_proposalId] += votingPower;
        }
        else{
            againstvotes[_proposalId] += votingPower;
        }

        emit Vote(_proposalId, msg.sender, support, votingPower);

        //check if pass threshold

        uint256 totalvotes =  forvotes[_proposalId] + againstvotes[_proposalId];

        bool reachNum = totalvotes >= (totalSupply * THRESHOLD) / 100;

        bool majority = forvotes[_proposalId] > againstvotes[_proposalId];

        if(reachNum&&majority){
            _executeTransfer(_proposalId);
        }
    }


    //automatically execute transfer if pass threshold
    function _executeTransfer(uint256 proposalId) internal {
        proposal storage _proposal = proposals[proposalId];
        require(_proposal.amount <= address(this).balance, "Insufficient balance");
        require(!_proposal.done, "Proposal already executed");

        _proposal.done = true;
        emit TransferExecuted(proposalId);
        (bool success, ) = payable(_proposal.to).call{value: _proposal.amount}("");
         require(success, "Transfer failed");

        
        
    }

    //see proposal
    function getProposal(uint256 proposalId) public view proposalExists(proposalId) 
        returns (uint256 _proposalId, 
                address _to, 
                uint256 _amount, 
                string memory _description, 
                bool _done, 
                uint256 _forVotedPower,
                uint256 _againstVotedPower)
            {
        _proposalId = proposals[proposalId].proposalId;
        _to = proposals[proposalId].to;
        _amount = proposals[proposalId].amount;
        _description = proposals[proposalId].description;
        _done = proposals[proposalId].done;
        _forVotedPower = forvotes[proposalId];
        _againstVotedPower = againstvotes[proposalId];

    }
    
    function getTotalTokenNum() public view returns(uint256) {
        return totalSupply;
    }

    function getTokenBalance(address account) public view returns(uint256){
        return balance[account];
    }

    receive() external payable {}
}