// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title InfluencerNFT
 * @dev ERC721 NFT representing creator's brand identity
 * Each creator mints a unique NFT with metadata and dynamic tier system
 * Standalone version without OpenZeppelin dependencies
 */
contract InfluencerNFT {
    string public name;
    string public symbol;
    
    uint256 private _tokenIdCounter;
    address public owner;
    address public reputationManager;
    
    // Token data storage
    mapping(uint256 => address) public tokenToCreator;
    mapping(address => uint256) public creatorToToken;
    mapping(uint256 => string) private _tokenURIs;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    
    // Events
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string name, string category);
    
    /**
     * @dev Modifier to restrict function access to owner only
     */
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    /**
     * @dev Constructor
     * @param name_ Name of the NFT collection
     * @param symbol_ Symbol of the NFT collection
     */
    constructor(string memory name_, string memory symbol_) {
        name = name_;
        symbol = symbol_;
        owner = msg.sender;
    }
    
    /**
     * @dev Set ReputationManager contract address
     * @param _reputationManager Address of ReputationManager
     */
    function setReputationManager(address _reputationManager) external onlyOwner {
        require(_reputationManager != address(0), "Invalid reputation manager address");
        reputationManager = _reputationManager;
    }
    
    /**
     * @dev Register creator and mint NFT
     * @param creatorName Name of the creator
     * @param category Content category (e.g., "Music", "Art", "Gaming")
     * @param tokenURI URI pointing to NFT metadata
     */
    function registerCreator(
        string memory creatorName,
        string memory category,
        string memory tokenURI
    ) external returns (uint256) {
        require(creatorToToken[msg.sender] == 0, "Creator already registered");
        require(bytes(tokenURI).length > 0, "Token URI cannot be empty");
        
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        
        _mint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);
        
        tokenToCreator[tokenId] = msg.sender;
        creatorToToken[msg.sender] = tokenId;
        
        emit CreatorRegistered(msg.sender, tokenId, creatorName, category);
        
        return tokenId;
    }
    
    /**
     * @dev Mint a new token
     * @param to The address that will own the minted token
     * @param tokenId The token ID to mint
     */
    function _mint(address to, uint256 tokenId) internal {
        require(to != address(0), "Mint to zero address");
        require(!_exists(tokenId), "Token already minted");
        
        _balances[to] += 1;
        _owners[tokenId] = to;
        
        emit Transfer(address(0), to, tokenId);
    }
    
    /**
     * @dev Set token URI
     * @param tokenId The token ID
     * @param tokenURI The URI for the token metadata
     */
    function _setTokenURI(uint256 tokenId, string memory tokenURI) internal {
        require(_exists(tokenId), "Token does not exist");
        _tokenURIs[tokenId] = tokenURI;
    }
    
    /**
     * @dev Get token URI
     * @param tokenId The token ID
     * @return tokenURI string
     */
    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(_exists(tokenId), "Token does not exist");
        return _tokenURIs[tokenId];
    }
    
    /**
     * @dev Get owner of token
     * @param tokenId The token ID
     * @return owner address
     */
    function ownerOf(uint256 tokenId) public view returns (address) {
        require(_exists(tokenId), "Token does not exist");
        return _owners[tokenId];
    }
    
    /**
     * @dev Get balance of address
     * @param owner_ The address to query
     * @return balance number of tokens owned
     */
    function balanceOf(address owner_) public view returns (uint256) {
        require(owner_ != address(0), "Balance query for zero address");
        return _balances[owner_];
    }
    
    /**
     * @dev Check if token exists
     * @param tokenId The token ID
     * @return exists boolean
     */
    function _exists(uint256 tokenId) internal view returns (bool) {
        return _owners[tokenId] != address(0);
    }
    
    /**
     * @dev Approve another address to transfer token
     * @param to The address to approve
     * @param tokenId The token ID
     */
    function approve(address to, uint256 tokenId) public {
        address owner_ = ownerOf(tokenId);
        require(to != owner_, "Approval to current owner");
        require(msg.sender == owner_ || isApprovedForAll(owner_, msg.sender), "Not owner nor approved for all");
        
        _tokenApprovals[tokenId] = to;
        emit Approval(owner_, to, tokenId);
    }
    
    /**
     * @dev Get approved address for token
     * @param tokenId The token ID
     * @return approved address
     */
    function getApproved(uint256 tokenId) public view returns (address) {
        require(_exists(tokenId), "Token does not exist");
        return _tokenApprovals[tokenId];
    }
    
    /**
     * @dev Set approval for all tokens
     * @param operator The operator address
     * @param approved Approval status
     */
    function setApprovalForAll(address operator, bool approved) public {
        require(operator != msg.sender, "Approve to caller");
        
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }
    
    /**
     * @dev Check if operator is approved for all tokens of owner
     * @param owner_ The owner address
     * @param operator The operator address
     * @return isApproved boolean
     */
    function isApprovedForAll(address owner_, address operator) public view returns (bool) {
        return _operatorApprovals[owner_][operator];
    }
    
    /**
     * @dev Transfer token from one address to another
     * @param from The source address
     * @param to The target address
     * @param tokenId The token ID
     */
    function transferFrom(address from, address to, uint256 tokenId) public {
        require(_isApprovedOrOwner(msg.sender, tokenId), "Not owner nor approved");
        require(to != address(0), "Transfer to zero address");
        
        _transfer(from, to, tokenId);
    }
    
    /**
     * @dev Internal transfer function
     * @param from The source address
     * @param to The target address
     * @param tokenId The token ID
     */
    function _transfer(address from, address to, uint256 tokenId) internal {
        require(ownerOf(tokenId) == from, "Transfer from incorrect owner");
        
        // Clear approvals from the previous owner
        approve(address(0), tokenId);
        
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        
        emit Transfer(from, to, tokenId);
    }
    
    /**
     * @dev Check if address is approved or owner of token
     * @param spender The address to check
     * @param tokenId The token ID
     * @return isApprovedOrOwner boolean
     */
    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        require(_exists(tokenId), "Token does not exist");
        address owner_ = ownerOf(tokenId);
        return (spender == owner_ || getApproved(tokenId) == spender || isApprovedForAll(owner_, spender));
    }
    
    /**
     * @dev Get creator's current tier by token ID
     * @param tokenId NFT token ID
     * @return tier string
     */
    function getCreatorTier(uint256 tokenId) external view returns (string memory) {
        require(_exists(tokenId), "Token does not exist");
        address creator = tokenToCreator[tokenId];
        
        if (reputationManager == address(0)) {
            return "Unknown";
        }
        
        (bool success, bytes memory data) = reputationManager.staticcall(
            abi.encodeWithSignature("getCreatorTier(address)", creator)
        );
        
        if (success) {
            return abi.decode(data, (string));
        } else {
            return "Unknown";
        }
    }
    
    /**
     * @dev Get creator's current score by token ID
     * @param tokenId NFT token ID
     * @return score
     */
    function getCreatorScore(uint256 tokenId) external view returns (uint256) {
        require(_exists(tokenId), "Token does not exist");
        address creator = tokenToCreator[tokenId];
        
        if (reputationManager == address(0)) {
            return 0;
        }
        
        (bool success, bytes memory data) = reputationManager.staticcall(
            abi.encodeWithSignature("getCreatorScore(address)", creator)
        );
        
        if (success) {
            return abi.decode(data, (uint256));
        } else {
            return 0;
        }
    }
    
    /**
     * @dev Transfer ownership to new address
     * @param newOwner Address of the new owner
     */
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid new owner address");
        owner = newOwner;
    }
}