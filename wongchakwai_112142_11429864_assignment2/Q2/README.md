# Problem 2 — NFT-Based Influencer Reputation

- **Contracts**: `InfluencerNFT.sol`, `ReputationManager.sol`, `FanToken.sol`
- **Quick summary**: Creators mint a profile ERC-721 (`InfluencerNFT`) which stores off-chain metadata (IPFS URI). Influence scores are tracked in `ReputationManager` and tiers (Bronze/Silver/Gold) are computed from score thresholds. Fans may boost creators by spending `FanToken` which calls `ReputationManager.boostWithToken`.

## Deployed contracts transaction

- [ReputationManager](https://sepolia.etherscan.io/tx/0x4dc113a5c76a9b580283babc384cc482f46e98ef8c1398cf47fdc2372fcbfef4)
- [InfluencerNFT](https://sepolia.etherscan.io/tx/0xe593d741c03605cab01d38a88b9229b8f4ddd74f72d36c6c58fc34042c11cf31)
- [FanToken](https://sepolia.etherscan.io/tx/0x7a4e8f8e620a92bd9d3786893d8c452c4238e800f1d7445a99bf928ed3c21e81)

## Metadata sample

- [creator1](./metadata-samples/creator1.json)
- [creator2](./metadata-samples/creator2.json)

## Tier thresholds (configurable in contract source)

- Bronze: 0 .. 499
- Silver: 500 .. 999
- Gold: 1000+

## Influence points examples (off-chain or via oracles)

- Like: +1 point
- Share: +2 points
- Donation (via `FanToken`): 1 token -> 10 points (contract uses token amount to compute points)

## Events

- `InfluenceUpdated(address creator, uint256 newScore, Tier tier, string tierName)` — emitted whenever a creator's score increases.

## Development notes

- Sample metadata files are included under `metadata-samples/` for deploying NFTs with tokenURI pointing to those JSONs (or an IPFS CID).

## Security & token flow notes

- Only an owner-approved `FanToken` contract may be used to boost creators via `ReputationManager.boostWithToken`. Set it after deployment using `setApprovedFanToken(address token)`. The contract will revert if the provided token doesn't match the approved address.
- `boostWithToken` now uses `SafeERC20.safeTransferFrom(...)` and is protected by `nonReentrant` (`ReentrancyGuard`) to mitigate reentrancy risks when interacting with token contracts.
- The contract converts token amounts (assumes 18 decimals) into influence points using the rule: 1 token => 10 points. Small token amounts (<1 token) are credited at least 1 point. Document this conversion when minting `FanToken` or integrating off-chain systems.
- Tokens collected by `ReputationManager` are held in the contract. The owner can withdraw accumulated tokens using `withdrawTokens(address token, address to, uint256 amount)`; this action emits a `TokensWithdrawn` event and is protected by `onlyOwner` + `nonReentrant`.
- Events emitted for off-chain analytics:
  - `InfluenceUpdated(address creator, uint256 newScore, Tier tier, string tierName)` — when a score changes.
  - `Boosted(address fan, address creator, uint256 tokenAmount, uint256 points)` — when a fan boosts a creator using `FanToken`.
  - `TokensWithdrawn(address token, address to, uint256 amount)` — when owner withdraws accumulated tokens.

## Operational checklist

- Deploy `ReputationManager` and note its address.
- Deploy `InfluencerNFT` with the reputation manager address.
- Deploy `FanToken`, mint tokens to fan accounts, then call `setApprovedFanToken(fanTokenAddress)` on `ReputationManager`.
  - Owner of `ReputationManager` must approve the `ReputationManager` to spend `FanToken` (Using `setApprovedFanToken`) before calling `boostWithToken`.
  - Fans must `approve` the `ReputationManager` to spend their `FanToken` before calling `boostWithToken`.

## Additional files

- `metadata-samples/creator1.json`, `creator2.json` — example NFT metadata.
- `influence_logs.csv` — example CSV with timestamped score updates for plotting.
- `plot_influence.ipynb` — small Matplotlib script to visualize influence growth per creator (requires `pandas` and `matplotlib`).
