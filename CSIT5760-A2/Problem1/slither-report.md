**THIS CHECKLIST IS NOT COMPLETE**. Use `--show-ignored-findings` to show all the results.
Summary
 - [events-maths](#events-maths) (1 results) (Low)
 - [reentrancy-events](#reentrancy-events) (2 results) (Low)
 - [low-level-calls](#low-level-calls) (2 results) (Informational)
 - [cache-array-length](#cache-array-length) (1 results) (Optimization)
 - [immutable-states](#immutable-states) (8 results) (Optimization)
## events-maths
Impact: Low
Confidence: Medium
 - [ ] ID-0
[EnergyCreditTrading.mintCredits(uint256)](src/EnergyCreditTrading/EnergyCreditTrading.sol#L83-L86) should emit an event for: 
	- [totalSupply += amount](src/EnergyCreditTrading/EnergyCreditTrading.sol#L85) 

src/EnergyCreditTrading/EnergyCreditTrading.sol#L83-L86


## reentrancy-events
Impact: Low
Confidence: Medium
 - [ ] ID-1
Reentrancy in [MultiSigEscrow.finalizeRelease()](src/MultiSigEscrow/MultiSigEscrow.sol#L79-L90):
	External calls:
	- [(success,None) = address(seller).call{value: depositAmount}()](src/MultiSigEscrow/MultiSigEscrow.sol#L86)
	Event emitted after the call(s):
	- [FundsReleased(seller,depositAmount,block.timestamp)](src/MultiSigEscrow/MultiSigEscrow.sol#L89)

src/MultiSigEscrow/MultiSigEscrow.sol#L79-L90


 - [ ] ID-2
Reentrancy in [TreasuryManagement.executeTransfer(uint256)](src/TreasuryManagement/TreasuryManagement.sol#L122-L144):
	External calls:
	- [(success,None) = proposal.to.call{value: proposal.amount}()](src/TreasuryManagement/TreasuryManagement.sol#L140)
	Event emitted after the call(s):
	- [ProposalExecuted(proposalId,proposal.to,proposal.amount)](src/TreasuryManagement/TreasuryManagement.sol#L143)

src/TreasuryManagement/TreasuryManagement.sol#L122-L144


## low-level-calls
Impact: Informational
Confidence: High
 - [ ] ID-3
Low level call in [TreasuryManagement.executeTransfer(uint256)](src/TreasuryManagement/TreasuryManagement.sol#L122-L144):
	- [(success,None) = proposal.to.call{value: proposal.amount}()](src/TreasuryManagement/TreasuryManagement.sol#L140)

src/TreasuryManagement/TreasuryManagement.sol#L122-L144


 - [ ] ID-4
Low level call in [MultiSigEscrow.finalizeRelease()](src/MultiSigEscrow/MultiSigEscrow.sol#L79-L90):
	- [(success,None) = address(seller).call{value: depositAmount}()](src/MultiSigEscrow/MultiSigEscrow.sol#L86)

src/MultiSigEscrow/MultiSigEscrow.sol#L79-L90


## cache-array-length
Impact: Optimization
Confidence: High
 - [ ] ID-5
Loop condition [i < whitelistedProducers.length](src/EnergyCreditTrading/EnergyCreditTrading.sol#L61) should use cached array length instead of referencing `length` member of the storage array.
 
src/EnergyCreditTrading/EnergyCreditTrading.sol#L61


## immutable-states
Impact: Optimization
Confidence: High
 - [ ] ID-6
[EnergyCreditTrading.creditPrice](src/EnergyCreditTrading/EnergyCreditTrading.sol#L9) should be immutable 

src/EnergyCreditTrading/EnergyCreditTrading.sol#L9


 - [ ] ID-7
[SupplyChainTracker.manufacturer](src/SupplyChainTracker/SupplyChainTracker.sol#L11) should be immutable 

src/SupplyChainTracker/SupplyChainTracker.sol#L11


 - [ ] ID-8
[SupplyChainTracker.distributor](src/SupplyChainTracker/SupplyChainTracker.sol#L12) should be immutable 

src/SupplyChainTracker/SupplyChainTracker.sol#L12


 - [ ] ID-9
[EnergyCreditTrading.owner](src/EnergyCreditTrading/EnergyCreditTrading.sol#L6) should be immutable 

src/EnergyCreditTrading/EnergyCreditTrading.sol#L6


 - [ ] ID-10
[MultiSigEscrow.mediator](src/MultiSigEscrow/MultiSigEscrow.sol#L13) should be immutable 

src/MultiSigEscrow/MultiSigEscrow.sol#L13


 - [ ] ID-11
[MultiSigEscrow.seller](src/MultiSigEscrow/MultiSigEscrow.sol#L12) should be immutable 

src/MultiSigEscrow/MultiSigEscrow.sol#L12


 - [ ] ID-12
[MultiSigEscrow.buyer](src/MultiSigEscrow/MultiSigEscrow.sol#L11) should be immutable 

src/MultiSigEscrow/MultiSigEscrow.sol#L11


 - [ ] ID-13
[SupplyChainTracker.retailer](src/SupplyChainTracker/SupplyChainTracker.sol#L13) should be immutable 

src/SupplyChainTracker/SupplyChainTracker.sol#L13


