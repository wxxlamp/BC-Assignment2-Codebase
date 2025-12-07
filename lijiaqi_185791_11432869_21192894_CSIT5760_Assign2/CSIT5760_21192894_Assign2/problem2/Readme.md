## System Architecture  
### 1. Core Contracts  
1.1 **FanToken (ERC-20)** Fan Token 

https://sepolia.etherscan.io/address/0x02814Cc2e651598b18c931986D057277dE80f973#code
   
   - FanToken is an ERC-20-compliant fan token system.  
   - The contract initially mints 100 tokens to the deployer and enforces a maximum supply cap of 100,000,00 tokens. 
   - Each user can claim 10 FAN tokens for free via an airdrop, limited to one claim per address.  


1.2 **InfluencerNFT (ERC-721)** Creator Identity NFT and Status Storage 

https://sepolia.etherscan.io/address/0xc1217d62c565BA136848E73e621Ee59010266E40#code  
   
   - Content creators can register to receive a unique NFT representing their identity, starting at the Bronze tier.  
   - Creators can launch multiple NFT airdrop campaigns targeting fans, configurable as either free or requiring payment in FanToken.  
   - Fans can spend tokens to claim these airdrops and receive new NFTs with exclusive metadata upon success.  
   - The system supports dynamic creator tier updates, triggered by the ReputationManager.  

1.3 **ReputationManager** Influence Score and Tier Calculation 

https://sepolia.etherscan.io/address/0x95244A070d5fB8B5a194D647876277E53176398e#code
   
   - This contract quantifies and manages creator influence by recording user interactions (e.g., likes, shares, comments, purchases), fan donations, and FanToken spending—each action carrying a predefined weight. The system automatically calculates and accumulates influence scores based on configurable weights.  
   - As scores change, the system maps them to corresponding tiers using preset thresholds and updates the creator’s NFT tier in real time via integration with the InfluencerNFT contract.  
   - All token-based incentives are paid by fans and locked within the contract—not transferred directly to creators—to ensure a fair and controllable scoring mechanism.  
   - The contract allows the Owner to dynamically adjust interaction weights and manage Oracle permissions, enabling a flexible and auditable reputation governance system.  

**Creators**
 - **Registration** → Mint identity NFT  
 - **Influence Growth** → Social interactions and fan support recorded via Oracles  
 - **Tier Upgrade** → Automatic level-up based on influence score changes  
 - **Create Airdrop** → Launch NFT airdrop campaigns  
 - **Monetization** → Earn FAN tokens through paid airdrops  

**Fans**
 - **Claim Airdrop** → Receive 100 FAN as initial funds for free  
 - **Support Creators** → Spend FAN tokens to boost creator influence  
 - **Claim NFTs** → Pay FAN to receive creator airdrops  

### 2. Tier Design  

| Tier      | Score Threshold |
|-----------|-----------------|
| Bronze    | 0–99            |
| Silver    | 100–499         |
| Gold      | 500–1,999       |
| Platinum  | 2,000–9,999     |
| Diamond   | 10,000+         |


### 3. Influence Calculation  

#### 1. Social Interactions  
InteractionWeights {  
    like: 1,      // +1 point per like  
    share: 3,     // +3 points per share  
    comment: 2,   // +2 points per comment  
    purchase: 2,  // +2 points per purchase  
    donation: 5   // +5 points per 0.001 ETH donated  
}  

#### 2. Fan Tokens  
Fans can spend tokens to boost a creator’s influence. Influence points = (tokenAmount × tokenBoost weight) / 1 ether  
 - Default setting: 1 FAN = 10 points