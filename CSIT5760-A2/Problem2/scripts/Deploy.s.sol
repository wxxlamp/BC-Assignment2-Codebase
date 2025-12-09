// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";

import "../src/InfluencerNFT.sol";
import "../src/ReputationManager.sol";
import {FanToken} from "../src/FanToken.sol";

contract Deploy is Script {
    function run() external {
        // broadcasts transactions using the private key in env: FORGE_PRIVATE_KEY
        vm.startBroadcast();

        InfluencerNFT nft = new InfluencerNFT();
        FanToken fanToken = new FanToken(1000000 * 10 ** 18);

        ReputationManager rm = new ReputationManager(address(nft), address(fanToken));

        // Give the ReputationManager the MINTER_ROLE so it can mint NFTs via registerCreator
        nft.grantRole(nft.MINTER_ROLE(), address(rm));

        vm.stopBroadcast();

        console.log("InfluencerNFT deployed to:", address(nft));
        console.log("ReputationManager deployed to:", address(rm));
    }
}
