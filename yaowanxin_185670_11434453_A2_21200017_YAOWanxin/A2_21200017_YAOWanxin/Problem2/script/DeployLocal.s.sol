// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {ReputationManager} from "../src/ReputationManager.sol";
import {InfluencerNFT} from "../src/InfluencerNFT.sol";
import {FanToken} from "../src/FanToken.sol";

/**
 * @title DeployLocal
 * @notice Local deployment script for testing without requiring environment variables
 * @dev Uses Foundry's default test account for deployment
 * 
 * Usage:
 * - forge script script/DeployLocal.s.sol --fork-url http://localhost:8545 --broadcast
 * - forge script script/DeployLocal.s.sol --rpc-url http://localhost:8545 --broadcast
 */
contract DeployLocal is Script {
    // Deployment configuration
    string constant FAN_TOKEN_NAME = "FanToken";
    string constant FAN_TOKEN_SYMBOL = "FAN";
    uint256 constant INITIAL_SUPPLY = 1_000_000 * 10**18; // 1 million tokens

    function run() external {
        // Use default Foundry test account
        vm.startBroadcast();

        address deployer = msg.sender;

        console.log("==============================================");
        console.log("Local Deployment - Influencer Reputation Platform");
        console.log("==============================================");
        console.log("Deployer:", deployer);
        console.log("");

        // Deploy ReputationManager
        console.log("Deploying ReputationManager...");
        ReputationManager reputationManager = new ReputationManager();
        console.log("  Address:", address(reputationManager));
        console.log("");

        // Deploy InfluencerNFT
        console.log("Deploying InfluencerNFT...");
        InfluencerNFT influencerNFT = new InfluencerNFT(address(reputationManager));
        console.log("  Address:", address(influencerNFT));
        console.log("");

        // Deploy FanToken
        console.log("Deploying FanToken...");
        FanToken fanToken = new FanToken(FAN_TOKEN_NAME, FAN_TOKEN_SYMBOL, INITIAL_SUPPLY);
        console.log("  Address:", address(fanToken));
        console.log("");

        vm.stopBroadcast();

        console.log("==============================================");
        console.log("Deployment Complete!");
        console.log("==============================================");
        console.log("ReputationManager:", address(reputationManager));
        console.log("InfluencerNFT:", address(influencerNFT));
        console.log("FanToken:", address(fanToken));
        console.log("==============================================");
    }
}
