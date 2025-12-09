// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";   // 用于日志输出

import { SupplyChainTracking } from "../src/problem1.safe.sol";
import { RenewableEnergyCredits } from "../src/problem2.safe.sol";
import { DecentralizedTreasuryManagement } from "../src/problem3.safe.sol";
import { ThreePartyEscrowSmartContract } from "../src/problem4.safe.sol";

contract DeployAll is Script {
    function run() external {
        vm.startBroadcast();

        // Use My test net address as deployer
        // the private key :85fed528be618e3c6e9690c71c3c92f76d35d43ab11c6762ea2646dd3f842748
        // is offered in the command line when running the script
        // so the deployer address is the corresponding address of the private key
        address deployer = 0x5E7804f0CCDCC235bD5930b0bB801fF003Cf1e93;

        // 部署并打印地址
        address supplyChain = address(new SupplyChainTracking(
            deployer,
            deployer,
            deployer
        ));
        console.log("SupplyChainTracking deployed at:", supplyChain);

        // init per credit price to 1 ether
        uint256 initialPrice = 1;
        address renewable = address(new RenewableEnergyCredits(initialPrice));
        console.log("RenewableEnergyCredits deployed at:", renewable);

        address treasury = address(new DecentralizedTreasuryManagement(
        ));
        console.log("DecentralizedTreasuryManagement deployed at:", treasury);

        address escrow = address(new ThreePartyEscrowSmartContract(
            deployer,
            deployer,
            deployer
        ));
        console.log("ThreePartyEscrowSmartContract deployed at:", escrow);

        vm.stopBroadcast();
    }
}
    
