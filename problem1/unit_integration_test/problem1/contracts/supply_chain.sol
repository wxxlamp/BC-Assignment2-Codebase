 // SPDX-License-Identifier: MIT
 pragma solidity ^0.8.26;

 contract  SupplyChain {

    event Dispatched(uint256 chainId, address retailerAddr);
    event Delivered(uint256 chainId, address distributorAddr);
    event Approved(uint256 chainId);
    event Packaged(uint256 chainId, address manufacturerAddr);
    event Rewarded(uint256 chainId, address personAddr, uint256 amount);
    event Manufactured(uint256 chainId, address manufacturerAddr);
    event FundRewardPool(address indexed funder, uint256 amount);
    event FundWithdrawn(address indexed owner, uint256 amount);
    event ChangeOwner(address indexed owner, address indexed newOwner);
    event ChangeReward(uint256 new_manufacture_rewards,uint256 new_deliver_rewards, uint256 new_retail_rewards, uint256 newpackage_rewards_);

    address public owner;

    enum productStatus{
        Manufactured,
        Packaged,
        Delivered,
        Retailed
    }
    

    struct chain{
        address payable manufacturerAddr;
        address payable distributorAddr;
        address payable retailerAddr;
        uint256 product_packaged_date; //unix timestamp
        uint256 product_retaileded_date;
        uint256 product_delivered_date;      
        uint256 product_quantity; //product quantity
        string product_name;
        string product_description; //product description
        uint256 product_manufactured_date; //unix timestamp
        uint256 product_price; //product price
    }

    //id incrementing for chains created by manufacturers
    uint256 globalChainId;
    //chainid -> chain info
    mapping(uint256 => chain) public chains; 
    //productId -> productStatus
    mapping(uint256 => productStatus) public productStatuses; 
    //productid -> approved or not
    mapping(uint256 => bool) public approved;  
    //productId -> (personId, rewards)
    mapping(uint256 =>mapping(address => uint256)) public rewards; 

    uint256 public rewardPoolBalance;
    uint256 public manufacture_rewards;
    uint256 public deliver_rewards;
    uint256 public retail_rewards;
    uint256 public package_rewards;
    
    //payable constructor to save some rewards in the contract
    constructor() payable {
        owner = msg.sender;
        globalChainId = 0;

        //set rewards 1 initially
        manufacture_rewards = 1;    
        deliver_rewards = 1;
        retail_rewards = 1;
        package_rewards = 1;

        rewardPoolBalance = msg.value;
    }
    
    function fundRewardPool(uint256 _amount) public payable onlyOwner{
        require(_amount > 0, "Amount must be greater than 0");
        require(msg.value == _amount, "Sent value must match specified amount");
        
        rewardPoolBalance += _amount;
        emit FundRewardPool(msg.sender, _amount);
    }

    function withdrawFromRewardPool(uint256 _amount) public payable onlyOwner{
        require(_amount > 0, "Amount must be greater than 0");
        require(_amount <= rewardPoolBalance, "Insufficient reward pool balance");
        
        rewardPoolBalance -= _amount;
        emit FundWithdrawn(owner, _amount);
        (bool success, ) = payable(msg.sender).call{value: _amount}("");
        require(success, "Withdrawal from reward pool failed");
        
    }

    function changeReward(uint _retail_rewards, uint _manufacture_rewards,uint _deliver_rewards, uint _package_rewards) external onlyOwner{
        manufacture_rewards = _manufacture_rewards;
        deliver_rewards = _deliver_rewards;
        retail_rewards = _retail_rewards;
        package_rewards = _package_rewards;
        emit ChangeReward(_manufacture_rewards, _deliver_rewards, _retail_rewards, _package_rewards);
    }

    function changeOwner(address newOwner) public onlyOwner {
        require(newOwner != address(0), "New owner should not be the zero address");
        owner = newOwner;
        emit ChangeOwner(owner, newOwner);
    }

    modifier onlyManufacturer(uint256 _chainid) {
        require(_chainid > 0 && _chainid <= globalChainId, "Invalid chain ID");
        chain memory _chain = chains[_chainid];
        require(_chain.manufacturerAddr != address(0), "Manufacturer not set");
        require(_chain.manufacturerAddr == address(msg.sender), "the Only manufacturer has the authority or the product is not on chain");
        _;
    }
     modifier onlyDistributor(uint256 _chainid){
        require(_chainid > 0 && _chainid <= globalChainId, "Invalid chain ID");
        chain memory _chain = chains[_chainid];
        require(_chain.manufacturerAddr != address(0), "Manufacturer not set");
        require(_chain.distributorAddr == address(msg.sender), "Only distributor has the authority");
        _;
     }
    modifier onlyRetailer(uint256 _chainid){
        require(_chainid > 0 && _chainid <= globalChainId, "Invalid chain ID");
        chain memory _chain = chains[_chainid];
        require(_chain.manufacturerAddr != address(0), "Manufacturer not set");
        require(_chain.retailerAddr == address(msg.sender),"Only retailer has the authority");
        _;
    }
    modifier onlyOwner(){
        require(msg.sender == owner, "Only owner has the authority");
        _;
    }


    //everyone can register a chain if he/she has manufactured a product
    function registerChain(string memory _productName, string memory _productDescription, 
        uint256 _productQuantity, uint256 _productPrice) external  {

        require(bytes(_productName).length > 0, "Product name cannot be empty");
        require(bytes(_productDescription).length > 0, "Description cannot be empty");
        require(_productQuantity > 0, "Quantity must be greater than 0");
        require(_productPrice > 0, "Price must be greater than 0");

        globalChainId += 1;
        chains[globalChainId] = chain(payable(msg.sender), 
                                      payable(address(0)), 
                                      payable(address(0)), 
                                      0, 
                                      0, 
                                      0, 
                                      _productQuantity, 
                                      _productName, 
                                      _productDescription, 
                                      block.timestamp, 
                                      _productPrice);
        approved[globalChainId] = false;
        productStatuses[globalChainId] = productStatus.Manufactured;
        rewards[globalChainId][msg.sender] = manufacture_rewards;
        emit Manufactured(globalChainId, msg.sender);
    
    }
    //only manufacturer can package a product
    function packageProduct(uint256 _chainId) external  onlyManufacturer(_chainId){
        require(_chainId<=globalChainId, "the chainId must be less than or equal to the globalChainId");
        require(productStatuses[_chainId] == productStatus.Manufactured, "product has already been packaged");
        require(approved[_chainId] == true,"chain has not been approved");
        
        chains[_chainId].product_packaged_date = block.timestamp;
        productStatuses[_chainId] = productStatus.Packaged;
        rewards[_chainId][msg.sender] += package_rewards;
        emit Packaged(_chainId, msg.sender);
    }
    //everyone can check the history of a particular product
    function getHistory(uint256 _chainId) external view returns (address manufacturerAddr,
                                                                address distributorAddr,
                                                                address retailerAddr,
                                                                uint256 product_packaged_date,
                                                                uint256 product_retaileded_date,
                                                                uint256 product_delivered_date,     
                                                                uint256 product_quantity,
                                                                string memory product_name,
                                                                string memory product_description,
                                                                uint256 product_manufactured_date,
                                                                uint256 product_price){
        require(_chainId<=globalChainId, "the chainId must be less than or equal to the globalChainId");                                                                        
        manufacturerAddr = chains[_chainId].manufacturerAddr;
        distributorAddr = chains[_chainId].distributorAddr;
        retailerAddr = chains[_chainId].retailerAddr;
        product_manufactured_date = chains[_chainId].product_manufactured_date;
        product_packaged_date = chains[_chainId].product_packaged_date;
        product_retaileded_date = chains[_chainId].product_retaileded_date;
        product_delivered_date = chains[_chainId].product_delivered_date;
        product_quantity = chains[_chainId].product_quantity;
        product_name = chains[_chainId].product_name;
        product_description = chains[_chainId].product_description;
        product_price = chains[_chainId].product_price;
        
    }

    // to approve the chain in operation, only the owner is authorized
    function approveChain(uint256 _chainId) external  onlyOwner{
        require(_chainId<=globalChainId, "the chainId must be less than or equal to the globalChainId");
        require(approved[_chainId] == false, "chain has already been approved");
        approved[_chainId] = true;

        emit Approved(_chainId);
    }
    
    //everyone can register to be a distributor
    function registerDistributor(uint256 _chainId) external {
       require(approved[_chainId] == true, "chain has not been approved");
       require(productStatuses[_chainId] == productStatus.Packaged, "product has not been packaged");
       require(chains[_chainId].distributorAddr == address(0),"there is already distributor");
       chains[_chainId].distributorAddr = payable(msg.sender);
    }

    //everyone can register to be a retailor
    function registerRetailor( uint256 _chainId) external {
        require(approved[_chainId] == true, "chain has not been approved");
        require(productStatuses[_chainId] == productStatus.Delivered, "product has not been delivered");
        require(chains[_chainId].retailerAddr == address(0),"there is already retailor");
        chains[_chainId].retailerAddr = payable(msg.sender);
    }



    function deliverProduct(uint256 _chainId) external onlyDistributor(_chainId){
        require(productStatuses[_chainId] == productStatus.Packaged, "product has not been packaged");
        chains[_chainId].product_delivered_date = block.timestamp;
        productStatuses[_chainId] = productStatus.Delivered;
        rewards[_chainId][msg.sender] += deliver_rewards; 
        emit Delivered(_chainId, msg.sender);
    }

    function retailProduct(uint256 _chainId) external onlyRetailer(_chainId){
        require(productStatuses[_chainId] == productStatus.Delivered, "product has not been delivered");
        chains[_chainId].product_retaileded_date = block.timestamp;
        productStatuses[_chainId] = productStatus.Retailed;
        rewards[_chainId][msg.sender] += retail_rewards; 
        emit Dispatched(_chainId, msg.sender);

    }

    
    function getReward(uint256 _chainId) payable external{
        
        uint256 rewardAmount = rewards[_chainId][msg.sender];
        require(rewardAmount > 0, "No rewards to claim");
        require(rewardPoolBalance >= rewardAmount, "Insufficient contract balance");

        //set rewards first to prevent reentrancy
        uint256 claimedAmount = rewardAmount;

        rewards[_chainId][msg.sender] = 0;
        rewardPoolBalance -= rewardAmount;
        emit Rewarded(_chainId, msg.sender, claimedAmount);
        (bool success, ) = payable(msg.sender).call{value: rewardAmount}("");
        require(success, "Transfer failed");
        
    }

    function getBalance(address person) public view returns(uint256){
        return payable(person).balance;
    }
 }