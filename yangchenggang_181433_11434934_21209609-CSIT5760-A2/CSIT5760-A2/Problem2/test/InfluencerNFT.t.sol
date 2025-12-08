// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {InfluencerNFT} from "../src/InfluencerNFT.sol";
import {ReputationManager} from "../src/ReputationManager.sol";
import {FanToken} from "../src/FanToken.sol";

contract InfluencerNFTTest is Test {
    InfluencerNFT public nft;
    address public owner = address(0xA);

    function setUp() public {
        nft = new InfluencerNFT();
    }
}

contract InfluencerRegistrationTests is Test {
    InfluencerNFT public nft;
    ReputationManager public reputationManager;
    FanToken public fanToken;
    address public owner = address(0xA);

    function setUp() public {
        // deploy both contracts as owner
        vm.startPrank(owner);

        // Deploy FanToken first
        fanToken = new FanToken(1000000 * 10 ** 18);

        nft = new InfluencerNFT();
        reputationManager = new ReputationManager(address(nft), address(fanToken));

        // Grant ReputationManager minter role for creator registration
        nft.grantRole(nft.MINTER_ROLE(), address(reputationManager));

        vm.stopPrank();
    }

    function test_registerCreator_success() public {
        string memory name = "Alice";
        string memory category = "Beauty";
        string memory avatarURI = "ipfs://alice";

        // Alice should register through ReputationManager now
        address alice = address(0x1);
        vm.prank(alice);
        reputationManager.registerCreator(alice, name, category, avatarURI);

        // tokenId 1 should have been minted to alice
        assertEq(nft.ownerOf(1), alice);

        uint256 tokenId = nft.addressToTokenId(alice);
        assertEq(tokenId, 1);

        (string memory rname, string memory rcategory, string memory ravatar) = nft.tokenIdToProfile(tokenId);
        assertEq(rname, name);
        assertEq(rcategory, category);
        assertEq(ravatar, avatarURI);

        // Verify reputation is tracked
        assertEq(reputationManager.tokenIdToCreator(tokenId), alice);
    }

    function test_registerCreator_duplicate_reverts() public {
        string memory name = "Alice";
        string memory category = "Beauty";
        string memory avatarURI = "ipfs://alice";

        // first registration by alice through ReputationManager
        address alice = address(0x1);
        vm.prank(alice);
        reputationManager.registerCreator(alice, name, category, avatarURI);

        // second registration should revert with our require message when alice calls again
        vm.prank(alice);
        vm.expectRevert(bytes("Creator already registered"));
        reputationManager.registerCreator(alice, name, category, avatarURI);
    }
}
