// SPDX-License-Identifier: MIT
pragma solidity 0.8.21; //fix:change ^ to exact version

contract EnergyCreditTradingPlatform{
    uint256 private  price;
    address private  admin;// fix: immutable update
    address[] private producersList;
    
    uint256 private totalCredits;
    uint256 private totalRedeemCredits;
    mapping(address=>bool)producers;
    mapping(address=>uint256)private creditsBalance;
    mapping(address => uint256) public pendingWithdrawals;//fix:use withdrawal pattern

    event RegisterProducer(address producer);
    event MintCredits(address producer,uint256 amount);
    event BuyCredits(address buyer,uint256 amount,uint256 price);
    event TransferCredits(address from,address to,uint256 amount);
    event RedeemCredits(address redeemer,uint256 amount);
    event Prices(uint256 price);
    constructor(uint256 initialPrice){
        admin = msg.sender;
        price = initialPrice;
    }




    function registerProducer(address producer)public{
        require(
            msg.sender == admin,
            "Only Admin can register producer."
        );
        producersList.push(producer);
        producers[producer]=true;
        creditsBalance[msg.sender] = 0;//fix
        emit RegisterProducer(producer);
    }
    function mintCredits(uint256 amount) public{
        require(
            producers[msg.sender]=true,
            "Only producer can mint credits."
        );
        totalCredits += amount;
        creditsBalance[msg.sender] += amount;
       
        emit MintCredits(msg.sender,amount);
    }
    function buyCredits(uint256 amount)payable public{
        require(price * amount <= msg.value, "Insufficient payment");
        uint256 availableCredits = 0;
        for (uint256 i = 0; i < producersList.length; i++) {
            availableCredits += creditsBalance[producersList[i]];
        }
        require(amount <= availableCredits, "Not enough credits available");
        uint len = producersList.length;//fix:cache len to save gas
        uint256 remaining = amount;
        for (uint256 i = 0; i < len; i++) {
            address producer = producersList[i];
            if (remaining == 0) break;
            uint256 sellerBalance = creditsBalance[producer];
            uint256 creditsToSell = sellerBalance >= remaining ? remaining : sellerBalance;
            if (creditsToSell > 0) {
                creditsBalance[producer] -= creditsToSell;
                creditsBalance[msg.sender] += creditsToSell;
                // payable(producer).transfer(price * creditsToSell);
                pendingWithdrawals[producer] += price * creditsToSell;//fix:use withdrawal pattern
                remaining -= creditsToSell;
            }
        }
        //return value 
        uint256 actualCost = price * amount;
        if (msg.value > actualCost) {
            payable(msg.sender).transfer(msg.value - actualCost);
        }

        emit BuyCredits(msg.sender, amount, price);
    }
   
    function transferCredits(address to,uint256 amount) public {
        require(creditsBalance[msg.sender] >= amount
            , "Insufficient credits balance");
        creditsBalance[msg.sender] -= amount;
        creditsBalance[to] += amount;

       
        emit TransferCredits(msg.sender, to, amount);
    }
    function redeemCredits(uint256 amount)public {
        require(creditsBalance[msg.sender] >= amount, 
            "Insufficient credits balance");
        creditsBalance[msg.sender] -= amount;
        totalRedeemCredits += amount;
        totalCredits-=amount;
        
        emit RedeemCredits(msg.sender, amount);
    }
    function getMarketSummary() public view returns (uint256,uint256,uint256){
        return (price,totalCredits,totalRedeemCredits);
    }
    function setPrice(uint256 newPrice)public {
        require(
            msg.sender == admin,
            "Only Admin can set Price."
        );
        // producers.push(producer);
        price= newPrice;
        emit Prices( newPrice);
    }
    function getPrice() public view returns (uint256) {
        return price;
    }

    function getAdmin() public view returns (address) {
        return admin;
    }

    function getProducersList() public view returns (address[] memory) {
        return producersList;
    }

    function getTotalCredits() public view returns (uint256) {
        return totalCredits;
    }

    function getTotalRedeemCredits() public view returns (uint256) {
        return totalRedeemCredits;
    }

    //fix:_addr -> addr
    function isProducer(address addr ) public view returns (bool) {
        return producers[addr ];
    }
    //fix:_addr -> addr
    function getCreditsBalance(address addr) public view returns (uint256) {
        return creditsBalance[addr];
    }
    function withdraw() public {//fix:use withdraw pattern to avoid re-entrancy
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0, "No funds to withdraw");
        pendingWithdrawals[msg.sender] = 0;
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Withdraw failed");
}
}