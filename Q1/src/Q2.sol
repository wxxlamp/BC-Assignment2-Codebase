// SPDX-License-Identifier: MIT
// Question 2: Decentralized Energy Credit Trading Platform
// HUANG Yifei - 21189732
pragma solidity ^0.8.20;

// import "./IERC20.sol";

contract RECPlatform {
    address public admin;
    uint256 public price; // in wei per credit
    uint256 public totalSupply;
    uint256 public totalMinted;
    uint256 public totalRedeemed;
    uint256 public totalSold;
    // uint256 public totalSold; 

    // storing every producer
    mapping(address => bool) public whitelistedProducers;
    address[] producersList;

    // storing every user's balance
    mapping(address => uint256) public credits;

    //events
    event creditMinted(address mintor, uint256 amount);
    event creditRedeemed(address rededeemer, uint256 amount);
    event creditSold(address seller, address buyer, uint256 amount);
    event priceChanged(uint256 newPrice, uint256 oldPrice);


    constructor(uint256 initialPrice) {
        // the creator of the block is the admin
        admin = msg.sender;
        price = initialPrice;
    }

    function registerProducer(address _producer) public {
        require(msg.sender == admin, "Only admin can add producers.");
        require(!whitelistedProducers[_producer], "Producer already exists");
        producersList.push(_producer);
        whitelistedProducers[_producer] = true;
    }

    function mintCredits(uint256 amount) public {
        require(whitelistedProducers[msg.sender], "Not on whitelist of producers");
        credits[msg.sender] += amount;
        totalSupply += amount;
        totalMinted += amount;
        emit creditMinted(msg.sender, amount);
    }

    function buyCredits(uint256 amount) public payable {
        require(msg.value >= amount * price, "Insufficent ETH");  
        require(amount <= totalSupply, "Insufficent credits supply");
        uint256 needBuyingAmount = amount;
        // sell credits by the order of prosucersList, until needBuyingAmount is 0
        // for saftety concern, deduce the credit balance before transfer
        for(uint256 i = 0; i < producersList.length; i++){
            if (credits[producersList[i]] >= needBuyingAmount) {
                credits[producersList[i]] -= needBuyingAmount;
                credits[msg.sender] += needBuyingAmount;
                needBuyingAmount = 0;
                emit creditSold(producersList[i], msg.sender, needBuyingAmount);
                payable(producersList[i]).transfer(needBuyingAmount * price);
                break;
            } else {
                needBuyingAmount -= credits[producersList[i]];
                credits[msg.sender] += credits[producersList[i]];
                credits[producersList[i]] = 0;
                emit creditSold(producersList[i], msg.sender, credits[producersList[i]]);
                payable(producersList[i]).transfer(credits[producersList[i]] * price);
            }
        }
        totalSold += amount;
        if(whitelistedProducers[msg.sender] == false){
            totalSupply -= amount; 
            // Bacause only producers can sell credits,
            // if buyer is not a producer, his credits will not be as supply.
        }
        // give back the unspent ETH to buyer
        payable(msg.sender).transfer(msg.value - amount * price);
    }

    function transferCredits(address to, uint256 amount) public {
        require(credits[msg.sender] >= amount, "Insufficient balance");
        credits[msg.sender] -= amount;
        credits[to] += amount;
    }

    function redeemCredits(uint256 amount) public {
        require(credits[msg.sender] >= amount, "Insufficient balance");
        credits[msg.sender] -= amount;
        totalRedeemed += amount;
        totalSupply -= amount;
        emit creditRedeemed(msg.sender, amount);
    }

    function changePrice(uint256 newPrice) public {
        require(msg.sender == admin, "Only admin can change the price");
        uint256 temp = price;
        price = newPrice;
        emit priceChanged(newPrice, temp);
    }

    function getMarketSummary() 
        public 
        view 
        returns (uint256 _price, uint256 _totalSupply, uint256 _totalRedeemed) 
    {
        _price = price;
        _totalSupply = totalSupply;
        _totalRedeemed = totalRedeemed;
        return (_price, _totalSupply, _totalRedeemed);
    }

    function getMyCreditBalance() view public returns (uint256 creditBalence) {
        return credits[msg.sender];
    }

}