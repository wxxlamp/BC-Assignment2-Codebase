// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SupplyChain {
    address public owner;
    uint256 public itemCount;
    event TransferItem(uint256 id, address to);
    struct Item {
        uint256 id;
        string name;
        address currentOwner;
    }

    mapping(uint256 => Item) public items;

    constructor() {
        owner = msg.sender;
    }

    function addItem(string memory _name) public {
        itemCount++;
        items[itemCount] = Item(itemCount, _name, msg.sender);
    }

    function transferItem(uint256 _id, address _to) public {
        require(_to != address(0), "Invalid address");
        require(items[_id].currentOwner == msg.sender, "Not owner");
        items[_id].currentOwner = _to;
        emit TransferItem(_id, _to);
    }
}