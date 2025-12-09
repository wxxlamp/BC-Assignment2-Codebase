// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


contract CreditEnergy {
    // --- State ---
    //uint EthToWei=1e18;
    uint pricePerCredit;
    address public admin;
    uint256 public totalSupply;
    uint256 public totalRedeemed;
    mapping (address=>uint256) public balances;
    mapping(address=>bool)isProducer; 
    constructor (uint256 initialPrice){
        pricePerCredit=initialPrice;//per credit price 
        admin=msg.sender;
    }

    function registerProducer(address producer) external {
        require(msg.sender == admin, "Only admin can register producers");
        isProducer[producer] = true;
    }

    function mintCredits(uint256 amount) external {
        require(isProducer[msg.sender], "Not a registered producer");
        balances[msg.sender] += amount;
        totalSupply += amount;
    }

    function buyCredits(uint256 amount) external payable {
        uint256 cost = amount * pricePerCredit;
        require(msg.value >= cost, "Insufficient payment");
        balances[msg.sender] += amount;
        totalSupply += amount;
    }


    function transferCredits(address to, uint256 amount) external {
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        balances[to] += amount;
    }


    function redeemCredits(uint256 amount) external {
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        totalRedeemed += amount;
        totalSupply -= amount;
    }

  
    function getMarketSummary() external view returns (
        uint256 price,
        uint256 supply,
        uint256 redeemed
    ) {
        return (pricePerCredit, totalSupply, totalRedeemed);
    }
}

