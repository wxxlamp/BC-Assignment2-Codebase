// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/EnergyCreditTrading/EnergyCreditTrading.sol";
import "../src/MultiSigEscrow/MultiSigEscrow.sol";
import "../src/SupplyChainTracker/SupplyChainTracker.sol";
import "../src/TreasuryManagement/TreasuryManagement.sol";

contract Deploy is Script {
    function run() external {
        // Start broadcast. The private key can be provided via CLI
        // (e.g. `--private-key`) when running `forge script`.
        vm.startBroadcast();

        // Deploy EnergyCreditTrading with an example initial price (in wei)
        // Keep this very small to conserve testnet ETH
        uint256 initialPrice = 1; // 1 wei per credit
        EnergyCreditTrading ect = new EnergyCreditTrading(initialPrice);

        // Generate pseudo-random private keys for buyer/seller/mediator.
        // These are only for example/testing and are not secure randomness.
        bytes32 seed = keccak256(abi.encodePacked(block.timestamp, block.number));

        uint256 alice = uint256(seed) ^ 0x1;
        uint256 bob = uint256(seed) ^ 0x2;
        uint256 charlie = uint256(seed) ^ 0x3;

        address buyer = vm.addr(alice);
        address seller = vm.addr(bob);
        address mediator = vm.addr(charlie);

        // Deploy MultiSigEscrow with derived participants
        MultiSigEscrow mse = new MultiSigEscrow(buyer, seller, mediator);

        // Derive supply chain participant addresses
        address manufacturer = vm.addr(alice);
        address distributor = vm.addr(bob);
        address retailer = vm.addr(charlie);

        // Deploy SupplyChainTracker
        SupplyChainTracker sct = new SupplyChainTracker(manufacturer, distributor, retailer);

        // Deploy TreasuryManagement and fund it with a small wei amount
        uint256 treasurySeedFunding = 1000; // 1,000 wei
        TreasuryManagement tm = (new TreasuryManagement){value: treasurySeedFunding}();

        vm.stopBroadcast();
    }
}
