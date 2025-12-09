// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {ReputationManager} from "../src/ReputationManager.sol";
import {InfluencerNFT} from "../src/InfluencerNFT.sol";
import {FanToken} from "../src/FanToken.sol";

/**
 * @title Deploy
 * @notice Deployment script for the Influencer Reputation Platform
 * @dev Deploys contracts in the correct order: ReputationManager -> InfluencerNFT -> FanToken
 * 
 * Usage:
 * - Local deployment: forge script script/Deploy.s.sol --rpc-url <RPC_URL> --broadcast
 * - Testnet deployment: forge script script/Deploy.s.sol --rpc-url <RPC_URL> --broadcast --verify
 */
contract Deploy is Script {
    // Deployment configuration
    string constant FAN_TOKEN_NAME = "FanToken";
    string constant FAN_TOKEN_SYMBOL = "FAN";
    uint256 constant INITIAL_SUPPLY = 1_000_000 * 10**18; // 1 million tokens with 18 decimals

    function run() external {
        // Get deployer private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("==============================================");
        console.log("Deploying Influencer Reputation Platform");
        console.log("==============================================");
        console.log("Deployer address:", deployer);
        console.log("");

        vm.startBroadcast(deployerPrivateKey);

        // Step 1: Deploy ReputationManager
        console.log("Step 1: Deploying ReputationManager...");
        ReputationManager reputationManager = new ReputationManager();
        console.log("ReputationManager deployed at:", address(reputationManager));
        console.log("  - Bronze threshold:", reputationManager.bronzeThreshold());
        console.log("  - Silver threshold:", reputationManager.silverThreshold());
        console.log("  - Gold threshold:", reputationManager.goldThreshold());
        console.log("");

        // Step 2: Deploy InfluencerNFT
        console.log("Step 2: Deploying InfluencerNFT...");
        InfluencerNFT influencerNFT = new InfluencerNFT(address(reputationManager));
        console.log("InfluencerNFT deployed at:", address(influencerNFT));
        console.log("  - Name:", influencerNFT.name());
        console.log("  - Symbol:", influencerNFT.symbol());
        console.log("  - ReputationManager:", address(influencerNFT.reputationManager()));
        console.log("");

        // Step 3: Deploy FanToken
        console.log("Step 3: Deploying FanToken...");
        FanToken fanToken = new FanToken(FAN_TOKEN_NAME, FAN_TOKEN_SYMBOL, INITIAL_SUPPLY);
        console.log("FanToken deployed at:", address(fanToken));
        console.log("  - Name:", fanToken.name());
        console.log("  - Symbol:", fanToken.symbol());
        console.log("  - Total supply:", fanToken.totalSupply());
        console.log("  - Deployer balance:", fanToken.balanceOf(deployer));
        console.log("");

        // Step 4: Verify roles and permissions
        console.log("Step 4: Verifying roles and permissions...");
        bytes32 adminRole = reputationManager.DEFAULT_ADMIN_ROLE();
        bytes32 operatorRole = reputationManager.OPERATOR_ROLE();
        
        bool hasAdminRole = reputationManager.hasRole(adminRole, deployer);
        bool hasOperatorRole = reputationManager.hasRole(operatorRole, deployer);
        
        console.log("  - Deployer has DEFAULT_ADMIN_ROLE:", hasAdminRole);
        console.log("  - Deployer has OPERATOR_ROLE:", hasOperatorRole);
        console.log("  - FanToken owner:", fanToken.owner());
        console.log("");

        vm.stopBroadcast();

        // Summary
        console.log("==============================================");
        console.log("Deployment Summary");
        console.log("==============================================");
        console.log("ReputationManager:", address(reputationManager));
        console.log("InfluencerNFT:", address(influencerNFT));
        console.log("FanToken:", address(fanToken));
        console.log("==============================================");
        console.log("Deployment completed successfully!");
        console.log("==============================================");
    }
}
