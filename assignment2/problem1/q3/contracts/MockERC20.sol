// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockERC20 is ERC20 {
    constructor() ERC20("VoteToken", "VOTE") {
        _mint(msg.sender, 10000 * 10**18); // deployer with 10000 coins
    }
}
