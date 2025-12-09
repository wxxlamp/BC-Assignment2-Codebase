// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract ECT_Platform{

    event BuyCredits(address indexed from, address indexed buyer, uint256 amount);
    event TransferCredits(address indexed from, address indexed to, uint256 amount);
    event RedeemCredits(address indexed from, uint256 amount);
    event MintCredits(address indexed minter, uint256 amount);
    event AdjustPrice(uint256 oldPrice, uint256 newPrice);
    event OwnerTransfer(address indexed from, address indexed to);
    event ProducerRegister(address indexed producer);
    event Debug(uint256 expected, uint256 actual);

    address public owner;
    uint256 public enery_unit;
    uint256 public credit_price_unit;

    uint256 public totalRedeemed;

    modifier onlyOwner(){
        require(msg.sender == owner, "Only contract owner can call this function");
        _;
    }
    modifier  onlyProducer(){
        require(authorized_companies[msg.sender] == true,"Caller is not an authorized producer");
        _;
    }

    bool private _locked;
    modifier noReentrancy(){
        require(!_locked, "Reentrancy detected");
        _locked = true;
        _;
        _locked = false;
    }

    constructor(){
        owner = msg.sender;
        enery_unit = 1000;
        credit_price_unit = 1000000 wei;
        totalRedeemed = 0;
        totalSupply = 0;

        _locked = false;
    }

    uint256 public  totalSupply;
    //companies true:authorized, false:unauthorized
    mapping(address => bool) public authorized_companies;
    address[] public producers; //list of producer

    //redeemed counter for each company
    mapping(address => uint256) public redeemed_counter;

    //credits issued counter for each company
    mapping(address => uint256) public sold_counter;

    //credits issued counter for authorized companies
    mapping(address => uint256) public issued_counter;

    //address -> credit balance
    mapping(address => uint256) private balance;

    mapping(address => mapping(address => uint256)) allowance;


    function transferOwner(address _newOwner) public  onlyOwner{
        require(_newOwner!=address(0));
        owner = _newOwner;
        emit OwnerTransfer(msg.sender, _newOwner);
    }

    //only admin could register producer company
    function registerProducer(address _company) public  onlyOwner{
        require(authorized_companies[_company] == false,"already registered");
        producers.push(_company);
        authorized_companies[_company] = true;    
        emit ProducerRegister(_company);

    }
    function unregisterProducer(address _company) public onlyOwner{
        require(authorized_companies[_company] == true,"not registered");
        authorized_companies[_company] = false;

        for (uint i = 0; i < producers.length; i++) {
            if (producers[i] == _company) {
                    producers[i] = producers[producers.length - 1];
                    producers.pop();
                    break;
            }
        }
    }
    //The admin could adjust the unit price to reflect demand;
    function adjustPrice(uint256 newPrice) public onlyOwner{
        require(newPrice > 0, "Price must be positive");
        uint256 oldPrice = credit_price_unit;
        credit_price_unit = newPrice;
        emit AdjustPrice(oldPrice, newPrice);
    }


    function _mint(address to, uint256 amount) internal {
        balance[to] += amount;
        totalSupply+=amount;
    }
    function _burn(address from, uint256 amount) internal{
        balance[from] -= amount;
        totalSupply -= amount;
    }

    function _transfer(address from, address recipient, uint256 amount) internal {
        balance[from] -= amount;
        balance[recipient] += amount;
    }



    //only producer can mint credits
    function mintCredits(uint256 amount) public  onlyProducer{
        require(amount > 0, "Amount must be positive");
        //mint credits
        _mint(msg.sender, amount);
        //add to issued counter
        issued_counter[msg.sender] += amount;
        //log
        emit MintCredits(msg.sender, amount);
    }

    //producer approve buyer
    function approveBuyer(address buyer, uint256 amount) public onlyProducer{
        require(balance[msg.sender]>=amount,"Insufficient balance to approve");
        require(buyer != address(0),"Cannot approve zero address");
        allowance[msg.sender][buyer] = amount;
    }


    //buy credits by paying ether
    function buyCredits(uint256 amount, address from)external  payable noReentrancy{
        emit BuyCredits(from, msg.sender, amount);
        require(amount > 0, "Amount must be positive");
        uint256 totalPrice = calculatePrice(amount);

        require(msg.value >= totalPrice,"wrong value");

        require(authorized_companies[from]==true,"not authorized company");
        require(allowance[from][msg.sender]>=amount,"not approved by source company");
        require(balance[from]>=amount,"source company does not have enough credits");
        require(from!=address(0),"invalid source company");

        //prevent reentrancy
        allowance[from][msg.sender] -= amount;
        sold_counter[from] += amount;
        _transfer(from, msg.sender, amount);
       
	emit BuyCredits(from, msg.sender, amount); 
        (bool success, ) = payable(from).call{value: totalPrice}("");
        require(success, "ETH transfer failed");

        

        if (msg.value > totalPrice) {
            uint256 refund = msg.value - totalPrice;
            (bool refundSuccess, ) = payable(msg.sender).call{value: refund}("");
            require(refundSuccess, "Refund failed");
        }

        
    }

    function calculatePrice(uint256 amount) public view returns (uint256) {
        require(amount > 0, "Amount must be positive");
        if (amount > type(uint256).max / credit_price_unit) {
            revert("Price calculation overflow");
        }
        return amount * credit_price_unit;
    }
    //view credits balance 
    function getBalance(address _address) public view returns(uint256){
        return balance[_address];
    }


    //transfer credits
    function transferCredits(address to,uint256 amount) public {
        require(balance[msg.sender]>=amount);
        require(to!=address(0));
        require(to != msg.sender, "Cannot transfer to self");
        require(amount > 0, "Amount must be positive");
        
        _transfer(msg.sender,to,amount);
        emit TransferCredits(msg.sender, to, amount);
    }


    //redeem credits 
    function redeemCredits(uint256 amount) public noReentrancy{
        require(balance[msg.sender]>=amount);
        require(amount>0);
        //prevent reentrancy
        redeemed_counter[msg.sender] += amount;
        totalRedeemed += amount;

        _burn(msg.sender, amount);

        emit RedeemCredits(msg.sender, amount);
    }


    //get market summary
    function getMarketSummary() view public returns(uint256 _price, uint256 _totalSupply, uint256 _totalRedeemed){
        _price = credit_price_unit;
        _totalSupply = totalSupply;
        _totalRedeemed = totalRedeemed;
    }

    //see how much can buy from producer
    function getAllowanceFrom(address producer) view public returns(uint256){
        return allowance[producer][msg.sender];
    }

    function getProducerList() view public returns(address[] memory){
        return producers;
    }

    receive() external payable {}
}
