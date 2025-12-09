// SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;


//ERC721 standard for Non-Fungible Tokens (NFTs)


// # Use OpenZeppelin contracts for security & standardization
import {ERC721URIStorage, ERC721} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";


contract InfluencerNFT is ERC721URIStorage {

    //  Each creatorsets up a profile NFT storing metadata
    //  (creator name, category, URI toavatar metadata).
    // Creator ID counter
    // 0 for unregistered creators
    uint private creatorIdCounter = 1;
ReputationManager
    // Maintain mapping(address => uint) for creator scores.
    // Mapping to store influencer details
    mapping(address => uint) private tokenIdOfCreator;

    // Constructor to initialize the ERC721 token
    constructor() ERC721("InfluencerNFT", "INFT") {
    }

    // # a)  Solidity contracts with clear comments and events.    
    event registerCreatorEvent(
        address indexed creatorAddress,
        string avatarMetadataURI
    );

    /**
     * @notice Wrap the onlyUnregisteredCreator modifier
     */
    function onlyUnregisteredCreatorFunction(address sender) 
    public view
    {
        require(
            tokenIdOfCreator[sender] == 0,
            "Creator already registered"
        );
    }
    

    /**
     * @notice Require not registered creator
     */
    modifier onlyUnregisteredCreator() {
        onlyUnregisteredCreatorFunction(msg.sender);
        _;
    }

    /**


    // --------------- Privillage
        @notice Register a new creator and mint an NFT representing their profile
        @param avatarMetadataURI Profile metadata (IPFS link)
    */
    // # Creator Registration and NFT Minting (ERC-721)
    // # Each creator sets up a profile NFT storing metadata
    // # (creator name, category, URI to avatar metadata).
    // 
    // # Consider gas costs and minimize on-chain state;
    // # store large data off-chain via IPFS URIs.
    // Only URI is stored on-chain to save gas;
    // other details are stored off-chain via IPFS.
    function registerCreator(
        string memory avatarMetadataURI
    ) 
    external 
    // ------------------ Validations ------------------
    onlyUnregisteredCreator {


        // ------------------ State Updates ------------------
        // register the tokenId to the creator address
        tokenIdOfCreator[msg.sender] = creatorIdCounter;

        // Consider gas costs and minimize on-chain state;
        // store large data off-chain via IPFS URIs.
        // Note: same creatorIdCounter will REVERT
        _safeMint(msg.sender, creatorIdCounter);
        // Set the token URI to point to the off-chain metadata
        // Push the URI to the NFT chain
        _setTokenURI(
            creatorIdCounter,
            avatarMetadataURI
        );
        // -------------------- Finalize --------------------
        // For next creator
        creatorIdCounter = ++creatorIdCounter;

        // ------------------- Event Emission ------------------
        emit registerCreatorEvent(
            msg.sender,
            avatarMetadataURI
        );
    }

    /**
     * @notice Get the token ID of a creator
     */
    function getTokenIdOfCreator(address creator)
     external view returns (uint) {
        return tokenIdOfCreator[creator];
    }

    /**
     * @notice Get the current number of registered creators
     */
    function getCurrentCreatorCount()
     external view returns (uint) {
        // Since creatorIdCounter starts from 1,
        // the current count is creatorIdCounter - 1
        return creatorIdCounter - 1;
     }

}