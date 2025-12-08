# Testing

## Prerequisites

Tests are done with foundry toolchain. To run the tests, make sure you have foundry installed. You can install it by following the instructions at [foundry's official documentation](https://book.getfoundry.sh/getting-started/installation).

## Tests structure

All the tests are end with `.t.sol` and are located in each project directory,

```text
└── src
    ├── EnergyCreditTrading
    │   ├── EnergyCreditTrading.t.sol
    ├── MultiSigEscrow
    │   ├── MultiSigEscrow.t.sol
    ├── SupplyChainTracker
    │   └── SupplyChainTracker.t.sol
    └── TreasuryManagement
        └── TreasuryManagement.t.sol
```

## Running tests

To run the tests, navigate to the root directory of the project in your terminal and execute the following command:

```bash
forge test
```

the coverage rate of the tests is shown below:

```text
╭-------------------------------------------------+------------------+------------------+-----------------+-----------------╮
| File                                            | % Lines          | % Statements     | % Branches      | % Funcs         |
+===========================================================================================================================+
| src/EnergyCreditTrading/EnergyCreditTrading.sol | 100.00% (42/42)  | 100.00% (33/33)  | 100.00% (14/14) | 100.00% (12/12) |
|-------------------------------------------------+------------------+------------------+-----------------+-----------------|
| src/MultiSigEscrow/MultiSigEscrow.sol           | 97.96% (48/49)   | 97.37% (37/38)   | 87.88% (29/33)  | 100.00% (11/11) |
|-------------------------------------------------+------------------+------------------+-----------------+-----------------|
| src/SupplyChainTracker/SupplyChainTracker.sol   | 100.00% (26/26)  | 100.00% (27/27)  | 100.00% (8/8)   | 100.00% (8/8)   |
|-------------------------------------------------+------------------+------------------+-----------------+-----------------|
| src/TreasuryManagement/TreasuryManagement.sol   | 100.00% (53/53)  | 100.00% (45/45)  | 100.00% (31/31) | 100.00% (8/8)   |
|-------------------------------------------------+------------------+------------------+-----------------+-----------------|
| Total                                           | 99.41% (169/170) | 99.30% (142/143) | 95.35% (82/86)  | 100.00% (39/39) |
╰-------------------------------------------------+------------------+------------------+-----------------+-----------------╯
```

and can be verified by running:

```bash
forge coverage
```

# Static Analysis, Vulnerabilities and Formal Verification

We use `slither` for static analysis and vulnerability detection.
To run slither, navigate to the root directory of the project in your terminal and execute the following command:

```bash
slither .
```

The generated report is placed [here](./slither-report.md). As shown in the report,
the most vulnerable issue is the possible reentrancy attack in `MultiSigEscrow.finalizeRelease()`.
This issue has been fixed by inheriting OpenZeppelin's `ReentrancyGuard` contract and adding the `nonReentrant` modifier to the `finalizeRelease` function.
We ignore the low level call issue since after the Istanbul hard fork, using low level call with empty data is the recommended way to send Ether.
As shown in the [generated report](./slither-report-fixed.md). Only informational issues regarding naming conventions remain.

# Deployment

We use `forge` to deploy the smart contracts to the Ethereum testnet.

## Setup

1. Set environment variables in your terminal or `.env` file:

```bash
export RPC_URL=https://eth-sepolia.g.alchemy.com/v2/demo
export PRIVATE_KEY=<your testnet private key>
export ETHERSCAN_API_KEY=<your etherscan api key>
```

2. Ensure your account has sufficient testnet ETH for deployment. Get testnet ETH from faucets like [Sepolia Faucet](https://sepoliafaucet.com/).

## Deployment

Run the deployment script:

```bash
forge script ./scripts/Deploy.s.sol \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  --broadcast --verify
```

- `--broadcast`: Sends transactions to the network.
- `--verify`: Automatically verifies the contract on Etherscan (requires ETHERSCAN_API_KEY).

## Deployed Address

- EnergyCreditTrading:

  - Address: `0x1aB69dBA2F12AEce1e5D42Df5adE7394bf18a2F6`
  - Etherscan Verification: [Link](https://sepolia.etherscan.io/address/0x1aB69dBA2F12AEce1e5D42Df5adE7394bf18a2F6#code)

- MultiSigEscrow:

  - Address: `0x99d59d558c9B3045223c74BE0b38274780Ac4eb0`
  - Etherscan Verification: [Link](https://sepolia.etherscan.io/address/0x99d59d558c9B3045223c74BE0b38274780Ac4eb0#code)

- SupplyChainTracker:

  - Address: `0xaB1DC20c4C3756348681E0d21572e7bdfD3037AF`
  - Etherscan Verification: [Link](https://sepolia.etherscan.io/address/0xaB1DC20c4C3756348681E0d21572e7bdfD3037AF#code)

- TreasuryManagement:

  - Address: `0xCfb4D394E28228b3999481AF808e307eF718bEa2`
  - Etherscan Verification: [Link](https://sepolia.etherscan.io/address/0xCfb4D394E28228b3999481AF808e307eF718bEa2#code)
