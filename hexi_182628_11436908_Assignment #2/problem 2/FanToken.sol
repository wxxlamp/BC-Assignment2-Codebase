// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract FanToken is ERC20, Ownable {
    mapping(address => bool) public authorizedSpenders;

    event AuthorizedSpenderAdded(address indexed spender);
    event AuthorizedSpenderRemoved(address indexed spender);
    event TokensBurned(address indexed from, uint256 amount);

    constructor() ERC20("FanToken", "FAN") Ownable(msg.sender) {
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    function addAuthorizedSpender(address spender) external onlyOwner {
        require(spender != address(0), "Invalid spender address");
        authorizedSpenders[spender] = true;
        emit AuthorizedSpenderAdded(spender);
    }

    function removeAuthorizedSpender(address spender) external onlyOwner {
        authorizedSpenders[spender] = false;
        emit AuthorizedSpenderRemoved(spender);
    }

    // Burn tokens when fans boost creators (1 token = 1 influence point)
    function burnFrom(address from, uint256 amount) external {
        require(
            authorizedSpenders[msg.sender],
            "Only authorized spenders can burn"
        );
        _burn(from, amount);
        emit TokensBurned(from, amount);
    }

    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
        emit TokensBurned(msg.sender, amount);
    }
}
