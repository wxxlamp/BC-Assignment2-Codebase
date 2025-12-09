// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


contract DecentralizedSupplyChainTracker {
   
    address public rewardToken;
    
    address public manufacturer;
    address public distributor;
    address public retailer;
    address public admin;
    
   
    struct StatusUpdate {
        string status;
        address updatedBy;
        uint256 timestamp;
        uint256 rewardAmount;
    }
    
    
    StatusUpdate[] public statusHistory;
    
    mapping(address => uint256) public rewardBalances;
    
    uint256 public constant REWARD_AMOUNT = 10 * 10**18;
    
   
    event StatusUpdated(string newStatus, address updatedBy, uint256 timestamp, uint256 rewardAmount);
    event RewardDistributed(address participant, uint256 amount, uint256 timestamp);
    event RewardClaimed(address participant, uint256 amount);
    
   
    constructor(address _manufacturer, address _distributor, address _retailer, address _tokenAddress) {
        manufacturer = _manufacturer;
        distributor = _distributor;
        retailer = _retailer;
        admin = msg.sender;
        rewardToken = _tokenAddress;
        
        statusHistory.push(StatusUpdate({
            status: "Contract Deployed",
            updatedBy: msg.sender,
            timestamp: block.timestamp,
            rewardAmount: 0
        }));
    }
    
   
    modifier onlyAuthorized() {
        require(
            msg.sender == manufacturer || 
            msg.sender == distributor || 
            msg.sender == retailer,
            "Caller is not authorized"
        );
        _;
    }
    
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can call this");
        _;
    }
    
    
    function _tokenBalanceOf(address account) private view returns (uint256) {
       
        (bool success, bytes memory data) = rewardToken.staticcall(
            abi.encodeWithSignature("balanceOf(address)", account)
        );
        require(success, "Token balance check failed");
        return abi.decode(data, (uint256));
    }
    
    function _tokenTransfer(address to, uint256 amount) private returns (bool) {
       
        (bool success, bytes memory data) = rewardToken.call(
            abi.encodeWithSignature("transfer(address,uint256)", to, amount)
        );
        return success && (data.length == 0 || abi.decode(data, (bool)));
    }
    
    function _tokenTransferFrom(address from, address to, uint256 amount) private returns (bool) {
      
        (bool success, bytes memory data) = rewardToken.call(
            abi.encodeWithSignature("transferFrom(address,address,uint256)", from, to, amount)
        );
        return success && (data.length == 0 || abi.decode(data, (bool)));
    }
    
    
    function updateStatus(string memory newStatus) external onlyAuthorized {
        
        uint256 contractBalance = _tokenBalanceOf(address(this));
        require(contractBalance >= REWARD_AMOUNT, "Insufficient reward tokens");
        
      
        rewardBalances[msg.sender] += REWARD_AMOUNT;
        
      
        statusHistory.push(StatusUpdate({
            status: newStatus,
            updatedBy: msg.sender,
            timestamp: block.timestamp,
            rewardAmount: REWARD_AMOUNT
        }));
        
       
        emit StatusUpdated(newStatus, msg.sender, block.timestamp, REWARD_AMOUNT);
        emit RewardDistributed(msg.sender, REWARD_AMOUNT, block.timestamp);
    }
    
    
    function getHistory() external view returns (StatusUpdate[] memory) {
        return statusHistory;
    }
    
   
    function getRewardBalance(address participant) external view returns (uint256) {
        return rewardBalances[participant];
    }
    
 
    function claimRewards() external {
        uint256 balance = rewardBalances[msg.sender];
        require(balance > 0, "No rewards to claim");
        
        rewardBalances[msg.sender] = 0;
        require(_tokenTransfer(msg.sender, balance), "Token transfer failed");
        
        emit RewardClaimed(msg.sender, balance);
    }
    
    
    function getHistoryLength() external view returns (uint256) {
        return statusHistory.length;
    }
    
   
    function getStatusUpdate(uint256 index) external view returns (StatusUpdate memory) {
        require(index < statusHistory.length, "Index out of bounds");
        return statusHistory[index];
    }
    
   
    function fundContract(uint256 amount) external {
        require(_tokenTransferFrom(msg.sender, address(this), amount), "Token transfer failed");
    }
    
  
    function withdrawExcessTokens(uint256 amount) external onlyAdmin {
        require(_tokenTransfer(msg.sender, amount), "Token transfer failed");
    }
    
  
    function getContractTokenBalance() external view returns (uint256) {
        return _tokenBalanceOf(address(this));
    }
    
   
    function updateManufacturer(address newManufacturer) external onlyAdmin {
        manufacturer = newManufacturer;
    }
    
    function updateDistributor(address newDistributor) external onlyAdmin {
        distributor = newDistributor;
    }
    
    function updateRetailer(address newRetailer) external onlyAdmin {
        retailer = newRetailer;
    }
}

contract SupplyChainRewardToken {
    string public name;
    string public symbol;
    uint8 public decimals;
    uint256 public totalSupply;
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    
    constructor() {
        name = "SupplyChainReward";
        symbol = "SCR";
        decimals = 18;
        
       
        totalSupply = 1000000 * 10**uint256(decimals);
        balanceOf[msg.sender] = totalSupply;
        emit Transfer(address(0), msg.sender, totalSupply);
    }
    
    function transfer(address to, uint256 value) public returns (bool) {
        require(balanceOf[msg.sender] >= value, "Insufficient balance");
        
        balanceOf[msg.sender] -= value;
        balanceOf[to] += value;
        
        emit Transfer(msg.sender, to, value);
        return true;
    }
    
    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        require(balanceOf[from] >= value, "Insufficient balance");
        require(allowance[from][msg.sender] >= value, "Allowance exceeded");
        
        balanceOf[from] -= value;
        balanceOf[to] += value;
        allowance[from][msg.sender] -= value;
        
        emit Transfer(from, to, value);
        return true;
    }
    
   
    function mint(address to, uint256 value) public {
        
        require(msg.sender == address(this) || _isDeployer(), "Not authorized");
        
        totalSupply += value;
        balanceOf[to] += value;
        emit Transfer(address(0), to, value);
    }
    
    
    function _isDeployer() private view returns (bool) {
        
        return balanceOf[msg.sender] == totalSupply || msg.sender == address(this);
    }
}