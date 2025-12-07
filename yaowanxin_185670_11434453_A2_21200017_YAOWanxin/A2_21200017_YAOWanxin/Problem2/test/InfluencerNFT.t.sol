// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {InfluencerNFT} from "../src/InfluencerNFT.sol";
import {ReputationManager} from "../src/ReputationManager.sol";

/**
 * @title InfluencerNFTTest
 * @notice Test suite for InfluencerNFT contract
 */
contract InfluencerNFTTest is Test {
    InfluencerNFT public nft;
    ReputationManager public reputationManager;
    
    address public deployer;
    address public creator1;
    address public creator2;
    
    string constant TEST_URI = "ipfs://QmTest123";
    string constant TEST_URI_2 = "ipfs://QmTest456";
    
    event CreatorRegistered(address indexed creator, uint256 indexed tokenId, string uri);
    event TierAnnounced(address indexed creator, string tier);
    event MetadataUpdated(uint256 indexed tokenId, string newUri);
    
    function setUp() public {
        deployer = address(this);
        creator1 = makeAddr("creator1");
        creator2 = makeAddr("creator2");
        
        // Deploy ReputationManager first
        reputationManager = new ReputationManager();
        
        // Deploy InfluencerNFT with ReputationManager address
        nft = new InfluencerNFT(address(reputationManager));
    }
    
    // Basic functionality tests
    
    function test_Constructor() public view {
        assertEq(address(nft.reputationManager()), address(reputationManager));
        assertEq(nft.name(), "InfluencerNFT");
        assertEq(nft.symbol(), "INFT");
    }
    
    function test_RegisterCreator() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        assertTrue(nft.hasNft(creator1));
        assertEq(nft.creatorToTokenId(creator1), 1);
        assertEq(nft.ownerOf(1), creator1);
        assertEq(nft.tokenURI(1), TEST_URI);
    }
    
    function test_RegisterCreatorEmitsEvents() public {
        vm.expectEmit(true, true, false, true);
        emit CreatorRegistered(creator1, 1, TEST_URI);
        
        vm.expectEmit(true, false, false, true);
        emit TierAnnounced(creator1, "Newbie");
        
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
    }
    
    function test_RegisterCreatorRevertsIfAlreadyRegistered() public {
        vm.startPrank(creator1);
        nft.registerCreator(TEST_URI);
        
        vm.expectRevert("Already registered");
        nft.registerCreator(TEST_URI_2);
        vm.stopPrank();
    }
    
    function test_RegisterCreatorRevertsEmptyURI() public {
        vm.prank(creator1);
        vm.expectRevert("URI cannot be empty");
        nft.registerCreator("");
    }
    
    function test_UpdateMetadata() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        vm.prank(creator1);
        nft.updateMetadata(1, TEST_URI_2);
        
        assertEq(nft.tokenURI(1), TEST_URI_2);
    }
    
    function test_UpdateMetadataEmitsEvent() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        vm.expectEmit(true, false, false, true);
        emit MetadataUpdated(1, TEST_URI_2);
        
        vm.prank(creator1);
        nft.updateMetadata(1, TEST_URI_2);
    }
    
    function test_UpdateMetadataRevertsNonOwner() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        vm.prank(creator2);
        vm.expectRevert("Not token owner");
        nft.updateMetadata(1, TEST_URI_2);
    }
    
    function test_UpdateMetadataRevertsEmptyURI() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        vm.prank(creator1);
        vm.expectRevert("URI cannot be empty");
        nft.updateMetadata(1, "");
    }
    
    function test_GetCreatorTokenId() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        assertEq(nft.getCreatorTokenId(creator1), 1);
        assertEq(nft.getCreatorTokenId(creator2), 0);
    }
    
    function test_MultipleCreatorsRegister() public {
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
        
        vm.prank(creator2);
        nft.registerCreator(TEST_URI_2);
        
        assertTrue(nft.hasNft(creator1));
        assertTrue(nft.hasNft(creator2));
        assertEq(nft.creatorToTokenId(creator1), 1);
        assertEq(nft.creatorToTokenId(creator2), 2);
        assertEq(nft.ownerOf(1), creator1);
        assertEq(nft.ownerOf(2), creator2);
    }
    
    function test_TierAnnouncementWithScore() public {
        // Give creator1 a score that puts them in Bronze tier
        reputationManager.updateScore(creator1, 150);
        
        vm.expectEmit(true, false, false, true);
        emit TierAnnounced(creator1, "Bronze");
        
        vm.prank(creator1);
        nft.registerCreator(TEST_URI);
    }
    
    // Property-Based Tests
    
    /**
     * @notice Test NFT uniqueness and minting
     * @dev Validates that registerCreator mints unique NFTs correctly
     */
    function testFuzz_Property1_NFTUniquenessAndSuccessfulMinting(
        address creator,
        string memory uri
    ) public {
        // Constrain input domain: exclude zero address and empty URI
        vm.assume(creator != address(0));
        vm.assume(bytes(uri).length > 0);
        vm.assume(bytes(uri).length < 1000); // Reasonable URI length limit
        
        // Ensure creator hasn't registered yet (fresh state for each test)
        vm.assume(!nft.hasNft(creator));
        
        // Exclude addresses with code (contracts) to avoid ERC721Receiver issues
        // _safeMint requires contracts to implement IERC721Receiver
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(creator)
        }
        vm.assume(codeSize == 0);
        
        // Register the creator
        vm.prank(creator);
        nft.registerCreator(uri);
        
        // Verify NFT was minted successfully
        assertTrue(nft.hasNft(creator), "Creator should have NFT");
        
        // Verify token ID mapping
        uint256 actualTokenId = nft.creatorToTokenId(creator);
        assertGt(actualTokenId, 0, "Token ID should be greater than 0");
        
        // Verify ownership
        assertEq(nft.ownerOf(actualTokenId), creator, "Creator should own the NFT");
        
        // Verify URI storage
        assertEq(nft.tokenURI(actualTokenId), uri, "URI should be stored correctly");
        
        // Verify uniqueness: attempting to register again should fail
        vm.prank(creator);
        vm.expectRevert("Already registered");
        nft.registerCreator("ipfs://different");
    }
    
    /**
     * @notice Test duplicate registration protection
     * @dev Validates that creators cannot register twice
     */
    function testFuzz_Property2_DuplicateRegistrationProtection(
        address creator,
        string memory uri1,
        string memory uri2
    ) public {
        // Constrain input domain: exclude zero address and empty URIs
        vm.assume(creator != address(0));
        vm.assume(bytes(uri1).length > 0);
        vm.assume(bytes(uri1).length < 1000);
        vm.assume(bytes(uri2).length > 0);
        vm.assume(bytes(uri2).length < 1000);
        
        // Ensure creator hasn't registered yet (fresh state)
        vm.assume(!nft.hasNft(creator));
        
        // Exclude addresses with code (contracts) to avoid ERC721Receiver issues
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(creator)
        }
        vm.assume(codeSize == 0);
        
        // First registration - should succeed
        vm.prank(creator);
        nft.registerCreator(uri1);
        
        // Capture state after first registration
        uint256 originalTokenId = nft.creatorToTokenId(creator);
        string memory originalUri = nft.tokenURI(originalTokenId);
        address originalOwner = nft.ownerOf(originalTokenId);
        bool originalHasNft = nft.hasNft(creator);
        
        // Attempt second registration - should fail
        vm.prank(creator);
        vm.expectRevert("Already registered");
        nft.registerCreator(uri2);
        
        // Verify state remains unchanged after failed registration attempt
        assertEq(nft.hasNft(creator), originalHasNft, "hasNft flag should remain unchanged");
        assertEq(nft.creatorToTokenId(creator), originalTokenId, "Token ID mapping should remain unchanged");
        assertEq(nft.ownerOf(originalTokenId), originalOwner, "Token ownership should remain unchanged");
        assertEq(nft.tokenURI(originalTokenId), originalUri, "Token URI should remain unchanged");
        
        // Verify no new token was minted (token counter should not have advanced)
        // We can verify this by checking that the next token ID would be originalTokenId + 1
        // by attempting to register a different creator
        address differentCreator;
        if (uint160(creator) < type(uint160).max) {
            differentCreator = address(uint160(creator) + 1);
        } else {
            differentCreator = address(uint160(creator) - 1);
        }
        vm.assume(differentCreator != address(0));
        vm.assume(!nft.hasNft(differentCreator));
        
        // Ensure differentCreator is also an EOA
        uint256 differentCodeSize;
        assembly {
            differentCodeSize := extcodesize(differentCreator)
        }
        vm.assume(differentCodeSize == 0);
        
        vm.prank(differentCreator);
        nft.registerCreator("ipfs://newcreator");
        
        uint256 nextTokenId = nft.creatorToTokenId(differentCreator);
        assertEq(nextTokenId, originalTokenId + 1, "Token counter should only advance by 1");
    }
    
    /**
     * @notice Test metadata update permissions
     * @dev Validates that only NFT owner can update metadata
     */
    function testFuzz_Property3_MetadataUpdatePermissionsAndCorrectness(
        address owner,
        address nonOwner,
        string memory initialUri,
        string memory newUri
    ) public {
        // Constrain input domain: exclude zero addresses and empty URIs
        vm.assume(owner != address(0));
        vm.assume(nonOwner != address(0));
        vm.assume(owner != nonOwner); // Ensure owner and non-owner are different
        vm.assume(bytes(initialUri).length > 0);
        vm.assume(bytes(initialUri).length < 1000);
        vm.assume(bytes(newUri).length > 0);
        vm.assume(bytes(newUri).length < 1000);
        
        // Ensure neither has registered yet (fresh state)
        vm.assume(!nft.hasNft(owner));
        vm.assume(!nft.hasNft(nonOwner));
        
        // Register the owner and mint NFT
        vm.prank(owner);
        nft.registerCreator(initialUri);
        
        uint256 tokenId = nft.creatorToTokenId(owner);
        
        // Verify initial state
        assertEq(nft.tokenURI(tokenId), initialUri, "Initial URI should be set correctly");
        assertEq(nft.ownerOf(tokenId), owner, "Owner should own the token");
        
        // Test 1: Non-owner should NOT be able to update metadata (Requirement 2.2)
        vm.prank(nonOwner);
        vm.expectRevert("Not token owner");
        nft.updateMetadata(tokenId, newUri);
        
        // Verify URI remains unchanged after failed update attempt
        assertEq(nft.tokenURI(tokenId), initialUri, "URI should remain unchanged after non-owner attempt");
        
        // Test 2: Owner SHOULD be able to update metadata (Requirement 2.1)
        // Expect MetadataUpdated event (Requirement 2.3)
        vm.expectEmit(true, false, false, true);
        emit MetadataUpdated(tokenId, newUri);
        
        vm.prank(owner);
        nft.updateMetadata(tokenId, newUri);
        
        // Verify URI was updated correctly
        assertEq(nft.tokenURI(tokenId), newUri, "URI should be updated to new value");
        
        // Verify ownership hasn't changed
        assertEq(nft.ownerOf(tokenId), owner, "Ownership should remain unchanged");
        
        // Test 3: Owner should be able to update metadata multiple times
        string memory anotherUri = "ipfs://QmAnotherUpdate";
        
        vm.expectEmit(true, false, false, true);
        emit MetadataUpdated(tokenId, anotherUri);
        
        vm.prank(owner);
        nft.updateMetadata(tokenId, anotherUri);
        
        assertEq(nft.tokenURI(tokenId), anotherUri, "URI should be updated to another new value");
        
        // Test 4: Empty URI should be rejected
        vm.prank(owner);
        vm.expectRevert("URI cannot be empty");
        nft.updateMetadata(tokenId, "");
        
        // Verify URI remains unchanged after empty URI attempt
        assertEq(nft.tokenURI(tokenId), anotherUri, "URI should remain unchanged after empty URI attempt");
    }
}
