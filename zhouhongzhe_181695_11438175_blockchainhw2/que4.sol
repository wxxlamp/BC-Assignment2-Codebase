pragma solidity ^0.8.20;
import {ERC20} from"contracts/openzeppelin-contracts-5.5.0/contracts/token/ERC20/ERC20.sol";
contract EscrowThreeParty is ERC20("que4name","que4symbol"){
    // Participants
    address public immutable buyer;
    address public immutable seller;
    address public immutable mediator;

    // Escrow accounting & approvals
    uint256 public escrowBalance;
    mapping(address => bool) public approved;
    uint8 public approvalsCount;
    bool public fundsReleased;

    // Reentrancy guard
    bool private locked;

    // Events for auditing
    event DepositMade(address indexed from, uint256 amount);
    event ApprovalLogged(address indexed approver, string role );
    event FundsReleased(address indexed to, uint256 amount);


    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "Zero address");
        require(_buyer != _seller && _buyer != _mediator && _seller != _mediator, "Participants must be distinct");

        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    ///  Buyer sends Ether to the contract; value stored as escrow deposit.
    function deposit() external payable {
        require(msg.sender == buyer, "Only buyer can deposit");
        require(msg.value > 0, "Must send funds");
        require(!fundsReleased, "Funds already released");

        escrowBalance += msg.value;//stored in contract
        emit DepositMade(msg.sender, msg.value);
    }

    ///  Logs approval from one of the three permitted parties and increments total approvals.
    function approveRelease() external {
        require(!fundsReleased, "Already released");
        require(isParticipant(msg.sender), "Not authorized");
        require(escrowBalance > 0, "No funds to approve");
        require(!approved[msg.sender], "Already approved");

        approved[msg.sender] = true;
        approvalsCount += 1;
        string memory role;
        if(msg.sender==buyer){
            role="buyer";
        }else if(msg.sender==mediator){
            role="mediator";
        }else{
            role="seller";
        }
        emit ApprovalLogged(msg.sender, role);
    }

    ///  Transfers locked funds to seller once at least two unique approvals exist.
    function finalizeRelease() external {
        require(!fundsReleased, "Already released");
        require(approvalsCount >= 2, "Not enough approvals");
        require(escrowBalance > 0, "No funds");

        require(!locked, "Reentrant");
        locked = true;
        fundsReleased = true;

        uint256 amount = escrowBalance;
        escrowBalance = 0;
        transfer(seller, amount);

        emit FundsReleased(seller, amount);
        locked = false;
    }

    ///  Returns current escrow state: "Pending", "Approved", or "Funds Released"
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) {
            return "Funds Released";
        } else if (approvalsCount >= 2) {
            return "Approved";
        } else {
            return "Pending";
        }
    }

    // check participant membership.
    function isParticipant(address addr) internal view returns (bool) {
        return (addr == buyer || addr == seller || addr == mediator);
    }

    //Ether receive
    receive() external payable {
        revert("Use deposit()");
    }

    fallback() external payable {
        revert("Unsupported");
    }
}