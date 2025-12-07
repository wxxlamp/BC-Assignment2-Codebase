// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";   // 用于日志输出

import { InfluencerNFT } from "../src/InfluencerNFT.sol";
import { ReputationManager } from "../src/ReputationManager.sol";
import { FanToken } from "../src/FanToken.sol";

contract DeployAll is Script {
    function run() external {
        // Funtion: Deploy three contracts: InfluencerNTF, ReputationManagement, FanToken
        // and log their deployed addresses
        
        vm.startBroadcast();

        // Use My test net address as deployer
        // the private key :85fed528be618e3c6e9690c71c3c92f76d35d43ab11c6762ea2646dd3f842748
        // is offered in the command line when running the script
        // so the deployer address is the corresponding address of the private key
        address deployer = 0x5E7804f0CCDCC235bD5930b0bB801fF003Cf1e93;

        InfluencerNFT influencerNftContract = new InfluencerNFT(
        );

        // 部署并打印地址
        address influencerNftAddress = address(influencerNftContract);
        console.log("InfluencerNFT deployed at:", influencerNftAddress);
        
        address adminAddressInput = deployer;
        uint bronzeThresholdInitInput = 100;
        uint silverThresholdInitInput = 200;
        uint goldThresholdInitInput = 300;

        ReputationManager reputationManagerContract = new ReputationManager(
            influencerNftAddress,
            adminAddressInput,
            bronzeThresholdInitInput,
            silverThresholdInitInput,
            goldThresholdInitInput
        );

        address reputationManagerAddress = address(reputationManagerContract);
        console.log("ReputationManager deployed at:", reputationManagerAddress);

        FanToken fanToken = new FanToken(
            influencerNftAddress,
            reputationManagerAddress
        );

         address fanTokenAddress = address(fanToken);

        console.log("FanToken deployed at:", fanTokenAddress);

        vm.stopBroadcast();
    }
}
    
