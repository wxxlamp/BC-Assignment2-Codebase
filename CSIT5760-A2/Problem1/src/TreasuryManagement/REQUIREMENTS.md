# Decentralized Treasury Management

## Problem Statement
A decentralized organization requires a transparent mechanism to manage shared funds. Develop a treasury contract allowing members to propose fund transfers, vote using token-weighted voting power, and automatically execute transfers upon majority approval. This ensures decentralized governance, auditability, and reduced risk of unilateral spending.

## System Features
- **Proposal Creation**: Any member can propose a payment or funding allocation
- **Voting Process**: Members vote with power proportional to their token holdings
- **Execution Rules**: Transfers are auto-executed once affirmative votes exceed 50% of total voting power
- **Proposal Lifecycle Logging**: Key actions emit events for external indexing
- **Treasury Funding**: Contract can receive Ether from DAO contributions and execute payouts

## Contract Interface

### Constructor
`constructor()` - Initializes the DAO treasury and assigns initial voting power to the deployer or token holders.

### Core Functions
- **`proposeTransfer(address to, uint256 amount, string memory description)`** - Creates a proposal specifying the recipient, amount, and purpose
- **`vote(uint256 proposalId, bool support)`** - Records a vote; adds to yesVotes if support = true, else noVotes
- **`executeTransfer(uint256 proposalId)`** - Transfers requested funds to the proposal's to address if it passes thresholds
- **`getProposal(uint256 proposalId)`** - Returns stored proposal details for display and monitoring
