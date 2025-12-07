NFT-Based Influencer Reputation Platform

Brief Description
    In a creator economy, measuring and rewarding digital influence can be achieved with NFTs. This is a decentralized platform where creators
    mint unique NFTs representing their brand identity, and their “influence score” changes dynamically (likes, shares, donations, sales).
    Support actions that boost visibility, gamify engagement, and preserve reputation on-chain.

project structure
    This platform consists 3 main contracts:
        InfluencerNFT: for Influencers to mint NFT profiles and update.
        FanToken: for fans to donate to influencers.
        ReputationManager: central system to record and manage the scores and badges of influencers.
    
Main Features
    InfluencerNFT:
        1. creator can create NFT based profile using mintProfile.
        2. profile record the basic info of influencers, e.g., name, category.
        3. record and manage basic profile information of influencers.
        4. creators can call func to broadcast his info.
        5. inherit ERC721URIStorage to store NFT based profile and URIs
        6. inherit AccessControl to manage authorizations, only admin can grant minter roles, only minter can mint a profile to be a creator
        7. mint and notifiy events are issued
    
    FanToken:
        1. fanTokens is used for boost influence of influencers.
        2. only admin can mint tokens and fans can buy tokens from admin.
        3. fans with tokens can burn tokens to donate influencers they like, 
        4. inherit AccessControl and only DEFAULT_ADMIN_ROLE can grant roles.
        5. inherit ERC20Burnable for users transfer, burn tokens.
        6. event BoostSpent set to record burns

    ReputationManager:
        1. used to manage scores and tiers of influencers
        2. provide interfaces for FanToken to boost influence and InfluencerNFT to get/notify info.
        3. scores can only be updated by updater like fantoken.sol. or other authorized systems
        4. inherit AccessControl to manager updator role and admin role
        5. tiers are returned if someone request and the return is based on the score threshold.
        6. events emitted when updates happen

Functions:
    InfluencerNFT:
        authorization management:
            1. grantRole: allows DEFAULT_ADMIN_ROLE to assign a specific role to an account.
            2. renounceRole:allows an account to voluntarily give up a role it currently holds.
            3. revokeRole:allows an admin account to remove a role from another account
            4. hasRole: check if one has a role

        profile management:
            1. mintProfile: for creators to mint a profile
            2. updateAvatarURI: for creators to update a avatar URI
            3. syncTier: syncronize and notify fans one's tiers and scores from ReputationManager through interfaces

        Token management:
            1. balanceOf: the number of tokens one has
            2. all transfer of profiles are not allowed 

        public views:
            1. name: NFT profile token name
            2. symbol: NFT profile token symbol
            
    ReputationManager:
        authorization management:
            1. grantRole: allows DEFAULT_ADMIN_ROLE to assign a specific role to an account.
            2. renounceRole:allows an account to voluntarily give up a role it currently holds.
            3. revokeRole:allows an admin account to remove a role from another account
        
        reputation management:
            1. updateScore: allows a update role to add scores, e.g., a platform that uses FanToken to boost influence.
            2. decreaseScore: allows a update role to decrease scores, e.g., a platform that uses FanToken to boost influence.
            3. getScore: allows anyone to get scores of influencer.
            4. getTier: allows anyone to get tier of influencer.
            5. setThresholds: allows a admin to update thresshold of tiers

        public views:
            1. bronzeThrehold: Threshold to get a bronze
            2. silverThreshold: Threshold to get a silver
            3. goldThreshold: Threshold to get a gold
    
    FanToken:
        authorization management:
            1. grantRole: allows DEFAULT_ADMIN_ROLE to assign a specific role to an account.
            2. renounceRole:allows an account to voluntarily give up a role it currently holds.
            3. revokeRole:allows an admin account to remove a role from another account

        Token management:
            1. balanceOf: the number of tokens one has
            2. burnFrom: burn on behalf of others, need allowance
            3. transfer: transfer tokens to others
            4. approve: approve others to transferFrom and burnFrom
            5. transferFrom: allows to transfer tokens on behalf of others
            6. mint: allows admin to mint tokens
            7. burn: allows someone to burn tokens
        
        public views:
            1. allowance
            2. balanceOf
            3. decimals
            4. name
            5. symbol
            6. totalSupply

how to start
    1. deploy ReputationManager with admin address
    2. deploy InfluencerNFT with admin address and ReputationManager address
    3. deploy FanToken with admin address and ReputationManager address
    4. set FanToken updater role in ReputationManager

The already deployed contract address in Etherscan:
    ReputationManager: 0xEF0aECb96d3ebb81C98ff568ade619D8c4131401
    InfluencerNFT: 0x7Acb7a2E18244bB8A00dDfE9687Db0DCdf3AE002
    FanToken: 0x5bBD3720d5375D4C6BaedF338b72D60EE3FEA8E6

The test example:
    mint profile with a minter role:
        creator: 0xFfE0C006C1A33ae23d64a527dDCe94497c23D955
        name: Mark
        category: Art 
        avatarURI: ipfs://QmatSdmBKSbvDBMr5Up2eARidqpLCf78Dw9v3Ffu5BpRWz/firework.jpg
        tokenURI: ipfs://QmPN52ydS5qqE18kz3oygc9Faq8QKhJFhrsvkF8QiCAaae/metadata.json
    
    My tokenURI which I put on filebase can be accessed by typing in the browser
        https://gateway.pinata.cloud/ipfs/QmPN52ydS5qqE18kz3oygc9Faq8QKhJFhrsvkF8QiCAaae
        https://maximum-amber-krill.myfilebase.com/ipfs/QmPN52ydS5qqE18kz3oygc9Faq8QKhJFhrsvkF8QiCAaae

    My avatarURI which I put on filebase can be accessed by typing in the browser
        https://gateway.pinata.cloud/ipfs/QmatSdmBKSbvDBMr5Up2eARidqpLCf78Dw9v3Ffu5BpRWz
        https://maximum-amber-krill.myfilebase.com/ipfs/QmatSdmBKSbvDBMr5Up2eARidqpLCf78Dw9v3Ffu5BpRWz


    {
    "name": "Mark Influencer Profile",
    "description": "Mark is a digital artist and influencer known for his creative NFT collections.",
    "image": "ipfs://QmatSdmBKSbvDBMr5Up2eARidqpLCf78Dw9v3Ffu5BpRWz/firework.jpg",
    "attributes": [
        {
        "trait_type": "Category",
        "value": "Art"
        },
        {
        "trait_type": "Followers",
        "value": 1200
        },
        {
        "trait_type": "Engagement",
        "value": "High"
        }
    ]
    }