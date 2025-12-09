// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {FanToken, InfluencerNFT, ReputationManager} from "../src/FanToken.sol";
import {console} from "forge-std/console.sol";

contract FanTokenTest is Test {
    FanToken fanToken;
    InfluencerNFT influencerNft;
    ReputationManager reputationManager;

    address admin = address(0xA01);
    address creator = address(0xB02);
    uint tokenIdCreator = 1;
    address fan = address(0xC03);


            
    string testAvatarMetadata = "ipfs://someFakeHash/avatarMeta.json";

    function setUp() public {
        // set msg.sender as admin
        vm.startPrank(admin);
        influencerNft = new InfluencerNFT(
        );
        reputationManager = new ReputationManager(
            address(influencerNft),
            admin,
            100,
            200,
            300
        );

        // 部署 FanToken
        fanToken = new FanToken(
            address(reputationManager),
            address(influencerNft)
        );
        vm.stopPrank();

        // 注册创作者
        vm.startPrank(creator);
        influencerNft.registerCreator(testAvatarMetadata);
        vm.stopPrank();
    }

    function testMintAndBoost() public {
        // Admin mint FanTokens to fan
        // assertEq(admin == reputationManager.getAdmin(), true);
        vm.startPrank(admin);
        console.log("ADMIN ADDRESS:", admin);
        // console.log("ADMIN ADDRESS:", reputationManager.ADMIN_ADDRESS());
        fanToken.mint(fan, 100);
        vm.stopPrank();

        // Expected event: Boosted
        vm.startPrank(fan);
        emit FanToken.Boosted(fan, creator, 10);

        fanToken.boost(creator, 10);
        vm.stopPrank();

        // Check balance changes
        assertEq(fanToken.balanceOf(fan), 90);
    }

    function testClaimAirdrop() public {
        // Expected event: AirdropClaimed
        vm.startPrank(creator);

        fanToken.airdropFromCreator(tokenIdCreator, 50); // tokenId=1
        emit FanToken.AirdropReleased(creator, tokenIdCreator, 50);
        vm.stopPrank();

        assertEq(fanToken.getAirdropAmount(creator), 50);
    }
}
