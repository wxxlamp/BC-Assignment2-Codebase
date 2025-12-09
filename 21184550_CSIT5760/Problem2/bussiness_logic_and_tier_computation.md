### Business Logic Overview

platform consists of three main contracts:

- `CreatorNft`: ERC-721 profile NFTs for creators.
- `RepBoard`: reputation and influence score manager.
- `FanTokenSimple`: ERC-20 token used by fans to boost creator scores (optional bonus).



#### Creator Registration and Profile Metadata

- Each wallet can register exactly once by calling `CreatorNft.registerCreator(creatorName, categoryTag, avatarLink, metadataUri)`.
- On success, the contract:
  - Mints a new ERC-721 token to the caller.
  - Stores a minimal on-chain profile:
    - `creatorName`: display name of the creator.
    - `categoryTag`: category label such as `"music"`, `"game"`, `"tech"`.
    - `avatarLink`: URI to the avatar image (IPFS or HTTPS).
  - Saves `metadataUri` as the token URI, pointing to off-chain JSON metadata (e.g. IPFS).
  - Records the mapping `profileIdByUser[address] = tokenId` so one address can only own one profile NFT.
- Larger or more dynamic metadata is kept off-chain to reduce gas usage. The contract also exposes a flexible key–value store `extra` (via `setExtraField` / `getExtraField`) for optional fields like social links or biography.

#### Influence Score Tracking

- The `RepBoard` contract maintains an influence score per creator:
  - `mapping(address => uint256) public scoreByUser;`
- Scores can only be updated by trusted actors:
  - `updateScore(address creator, uint256 points)` is restricted by the `onlyOracleOrOwner` modifier.
  - This models “verified social interactions” coming from an off-chain system (e.g. likes, shares, or sales), where an oracle aggregates them and submits batched score updates.
- Safety checks:
  - `points` must be strictly greater than zero.
  - The `creator` must already have a profile NFT (`profileIdByUser(creator) != 0`), so reputation only applies to registered creators.
- Every time the score changes, the contract emits:
  - `InfluenceChanged(address creator, uint256 newScore, string newTier)`,
  which serves as an immutable log for off-chain analytics or dashboards.

#### Tier Computation (Bronze / Silver / Gold)

- The system uses three influence tiers:
  - `"Bronze"` – default for low scores.
  - `"Silver"` – mid-tier creators.
  - `"Gold"` – top creators.
- The thresholds are stored as configurable state variables:
  - `silverBorder` – minimum score for Silver.
  - `goldBorder` – minimum score for Gold.
- The internal helper function `_calcTier(uint256 score)` computes the tier:
  - If `score < silverBorder` → `"Bronze"`.
  - Else if `score < goldBorder` → `"Silver"`.
  - Else → `"Gold"`.
- The public view function `getTier(address creator)` returns the current tier for any creator based on `scoreByUser[creator]`.
- The contract owner can adjust `silverBorder` and `goldBorder` at runtime using `setTierBorders`, allowing the platform to tune the reputation system without redeploying contracts.

#### Fan Token and Donation-Based Boosts

- `FanTokenSimple` is a standard ERC-20 token used as a “Fan Token”.
- The `RepBoard` contract links to this token via:
  - `IERC20 public fanToken;`
  - `uint256 public scorePerToken;` (how many score points each token contributes).
- Fans can spend tokens to boost their own favorite creator’s score:
  - `useFanTokenToBoost(address creator, uint256 amount)`:
    - Requires `fanToken` to be set and `amount > 0`.
    - Transfers `amount` tokens from the caller to the `RepBoard` contract using `transferFrom`.
    - Converts tokens into influence points: `points = amount * scorePerToken`.
    - Calls the same internal `_innerAddScore` logic to update scores and emit `InfluenceChanged`.
- This models fan donations or paid promotions: influence increases as fans commit more Fan Tokens to a creator.

#### Design Choices and Gas Considerations

- Only small, essential profile data is stored on-chain:
  - `creatorName`, `categoryTag`, `avatarLink`, and the numeric score.
- Larger metadata (full JSON, images, long descriptions) is referenced via URIs (typically IPFS) through:
  - ERC-721 `tokenURI` for each profile NFT.
- Tier is not stored as state; it is recomputed from the numeric score when needed using `_calcTier`, which saves storage and simplifies updates when thresholds change.
