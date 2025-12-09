pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Address.sol";

contract DAOTreasury is Ownable {
    using Address for address;
    struct Proposal {
        address to;
        uint256 amount;
        string description;
        uint256 yesVotes;
        uint256 noVotes;
        bool executed;
    }

    // Changed to immutable since it's only set in constructor
    IERC20 public immutable governanceToken;
    // number of proposals
    uint256 public proposalCount;
    // Array of proposals
    mapping(uint256 => Proposal) public proposals;
    // Array of proposal vote records, each value belongs to an address (For example mapping[0x20][3] = True, means the 0x20 address has voted yes for proposal number 3)
    mapping(address => mapping(uint256 => bool)) public hasVoted;

    event ProposalCreated(uint256 proposalId, address to, uint256 amount, string description);
    event VoteCast(address indexed voter, uint256 proposalId, bool support);
    event TransferExecuted(uint256 proposalId, address to, uint256 amount);


    constructor(address _governanceToken) Ownable(msg.sender) {
        governanceToken = IERC20(_governanceToken);
    }

    function proposeTransfer(
        address to,
        uint256 amount,
        string memory description
    ) external returns (uint256) {
        require(to != address(0), "Invalid recipient");
        require(amount > 0, "Amount must be positive");

        // Creates new proposal and stores details
        proposalCount++;
        Proposal storage newProposal = proposals[proposalCount];
        newProposal.to = to;
        newProposal.amount = amount;
        newProposal.description = description;

        emit ProposalCreated(proposalCount, to, amount, description);
        return proposalCount;
    }

    function vote(uint256 proposalId, bool support) external {
        require(proposalId > 0 && proposalId <= proposalCount, "Invalid proposal ID");
        require(!hasVoted[msg.sender][proposalId], "Already voted");

        // Gets the voting power
        uint256 voterBalance = governanceToken.balanceOf(msg.sender);
        require(voterBalance > 0, "No voting power");

        Proposal storage proposal = proposals[proposalId];
        // Adds the voting power to the results
        if (support) {
            proposal.yesVotes += voterBalance;
        } else {
            proposal.noVotes += voterBalance;
        }

        hasVoted[msg.sender][proposalId] = true;
        emit VoteCast(msg.sender, proposalId, support);
    }

    function executeTransfer(uint256 proposalId) external {
        require(proposalId > 0 && proposalId <= proposalCount, "Invalid proposal ID");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");

        uint256 totalSupply = governanceToken.totalSupply();
        require(totalSupply > 0, "No voting power in system");

        uint256 quorum = totalSupply / 2;
        require(proposal.yesVotes > quorum, "Insufficient votes");

        require(address(this).balance >= proposal.amount, "Insufficient ETH");

        // MARK AS EXECUTED BEFORE EXTERNAL CALL (fixes reentrancy)
        proposal.executed = true;

        // USE SAFER METHOD FOR SENDING ETH (fixes low-level call warning)
        address payable recipient = payable(proposal.to);
        recipient.transfer(proposal.amount);

        emit TransferExecuted(proposalId, proposal.to, proposal.amount);
    }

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
        require(proposalId > 0 && proposalId <= proposalCount, "Invalid proposal ID");
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.to,
            proposal.amount,
            proposal.description,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.executed
        );
    }

    receive() external payable {}
}
