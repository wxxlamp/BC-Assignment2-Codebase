**THIS CHECKLIST IS NOT COMPLETE**. Use `--show-ignored-findings` to show all the results.
Summary
 - [low-level-calls](#low-level-calls) (2 results) (Informational)
 - [naming-convention](#naming-convention) (8 results) (Informational)
## low-level-calls
Impact: Informational
Confidence: High
 - [ ] ID-0
Low level call in [EnergyCreditTrading.buyCredits(uint256)](src/EnergyCreditTrading/EnergyCreditTrading.sol#L100-L112):
	- [(success,None) = address(msg.sender).call{value: msg.value - totalCost}()](src/EnergyCreditTrading/EnergyCreditTrading.sol#L109)

src/EnergyCreditTrading/EnergyCreditTrading.sol#L100-L112


 - [ ] ID-1
Low level call in [MultiSigEscrow.finalizeRelease()](src/MultiSigEscrow/MultiSigEscrow.sol#L92-L103):
	- [(success,None) = address(SELLER).call{value: depositAmount}()](src/MultiSigEscrow/MultiSigEscrow.sol#L101)

src/MultiSigEscrow/MultiSigEscrow.sol#L92-L103


## naming-convention
Impact: Informational
Confidence: High
 - [ ] ID-2
Variable [MultiSigEscrow.SELLER](src/MultiSigEscrow/MultiSigEscrow.sol#L13) is not in mixedCase

src/MultiSigEscrow/MultiSigEscrow.sol#L13


 - [ ] ID-3
Variable [EnergyCreditTrading.CREDIT_PRICE](src/EnergyCreditTrading/EnergyCreditTrading.sol#L10) is not in mixedCase

src/EnergyCreditTrading/EnergyCreditTrading.sol#L10


 - [ ] ID-4
Variable [SupplyChainTracker.DISTRIBUTOR](src/SupplyChainTracker/SupplyChainTracker.sol#L12) is not in mixedCase

src/SupplyChainTracker/SupplyChainTracker.sol#L12


 - [ ] ID-5
Variable [MultiSigEscrow.BUYER](src/MultiSigEscrow/MultiSigEscrow.sol#L12) is not in mixedCase

src/MultiSigEscrow/MultiSigEscrow.sol#L12


 - [ ] ID-6
Variable [SupplyChainTracker.MANUFACTURER](src/SupplyChainTracker/SupplyChainTracker.sol#L11) is not in mixedCase

src/SupplyChainTracker/SupplyChainTracker.sol#L11


 - [ ] ID-7
Variable [EnergyCreditTrading.OWNER](src/EnergyCreditTrading/EnergyCreditTrading.sol#L7) is not in mixedCase

src/EnergyCreditTrading/EnergyCreditTrading.sol#L7


 - [ ] ID-8
Variable [MultiSigEscrow.MEDIATOR](src/MultiSigEscrow/MultiSigEscrow.sol#L14) is not in mixedCase

src/MultiSigEscrow/MultiSigEscrow.sol#L14


 - [ ] ID-9
Variable [SupplyChainTracker.RETAILER](src/SupplyChainTracker/SupplyChainTracker.sol#L13) is not in mixedCase

src/SupplyChainTracker/SupplyChainTracker.sol#L13


