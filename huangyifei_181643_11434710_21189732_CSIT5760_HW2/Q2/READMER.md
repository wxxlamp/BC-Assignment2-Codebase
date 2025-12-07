# Contract Address
**InfluencerNFT**：https://sepolia.etherscan.io/address/0x6af377c899bc9c3a47f889ec60673263d049a525  
**ReputationManager**：https://sepolia.etherscan.io/address/0x021644cf29a4264e8015680750011fa476f06e8a  
**FanToken**：https://sepolia.etherscan.io/address/0x9fc5c6b2e066bf94f1d2e5f51862dc9a58056c74  

# Business Logic
**1. Content creators mint NFT as their own identifiers in InfluencerNFT.** 
- metadata template:
```
{
  "name": "HUANG Yifei",
  "description": "A noob smart contract engineer.",
  "icon": "ipfs://bafkreigmajp7cpgxgbz44mrrnxpelckt3scg6o3ljqq67x5mwom5uguqiq",
  "category": "Technology",
  "links": ["https://github.com/TigerDAHE"],
}
```

**2. Content creators register in ReputationManager**

**3. Creators making more content and interact with fans.**  

**4. FanToken is an ERC20 token, fans can buy and use them to boost their favorite creators:**   
- 100 FanTokens = 1 influence score.
- 0~99 influence scores = Bronze
- 100~499 influence scores = Silver
- over 500 influence scores = Gold  

**5. Creators receive FanTokens from fans as reward.**   