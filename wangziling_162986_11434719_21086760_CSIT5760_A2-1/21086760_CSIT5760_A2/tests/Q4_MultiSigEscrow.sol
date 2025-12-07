// SPDX-License-Identifier: MIT
pragma solidity 0.8.22;

/// @title Multi-Signature Escrow System
/// @notice Three-party escrow: buyer deposits Ether; seller receives funds after
///         any two parties (buyer, seller, mediator) approve release.
contract MultiSigEscrow {
    address public buyer;
    address public seller;
    address public mediator;

    uint8 public approvals;
    bool public fundsReleased;
    mapping(address => bool) public hasApproved;

    event Deposited(address indexed from, uint256 amount);
    event Approved(address indexed by);
    event Released(address indexed to, uint256 amount);

    constructor(address _buyer, address _seller, address _mediator) {
        require(_buyer != address(0) && _seller != address(0) && _mediator != address(0), "zero addr");
        buyer = _buyer;
        seller = _seller;
        mediator = _mediator;
    }

    /// @notice Buyer deposits Ether into escrow
    function deposit() external payable {
        require(msg.sender == buyer, "only buyer");
        require(msg.value > 0, "zero deposit");
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Approve release (each of buyer/seller/mediator can call once)
    function approveRelease() external {
        require(msg.sender == buyer || msg.sender == seller || msg.sender == mediator, "unauthorized");
        require(!hasApproved[msg.sender], "already approved");
        require(!fundsReleased, "already released");

        hasApproved[msg.sender] = true;
        approvals += 1;
        emit Approved(msg.sender);
    }

    /// @notice If >= 2 approvals, funds released to seller
    function finalizeRelease() external {
        require(!fundsReleased, "already released");
        require(approvals >= 2, "not enough approvals");

        fundsReleased = true;
        uint256 amount = address(this).balance;
        (bool sent, ) = payable(seller).call{value: amount}("");
        require(sent, "transfer failed");

        emit Released(seller, amount);
    }

    /// @notice Returns the current status text
    function getEscrowStatus() external view returns (string memory) {
        if (fundsReleased) return "Funds Released";
        if (approvals >= 2) return "Approved";
        return "Pending";
    }

    receive() external payable {}
}
