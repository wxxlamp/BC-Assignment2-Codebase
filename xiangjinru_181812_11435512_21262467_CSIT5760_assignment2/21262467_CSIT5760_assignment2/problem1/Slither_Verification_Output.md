**Slither Output Before Fix**

'solc --version' running

'solc contracts\\DAOTreasury.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\EnergyCreditTrader.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\MultiSigEscrow.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\SupplyChainTracker.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

INFO:Detectors:

Reentrancy in DAOTreasury.executeTransfer(uint256) (contracts/DAOTreasury.sol#107-118):

        External calls:

        - address(proposal.to).transfer(proposal.amount) (contracts/DAOTreasury.sol#115)

        Event emitted after the call(s):

        - TransferExecuted(proposalId,proposal.to,proposal.amount) (contracts/DAOTreasury.sol#117)

Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4

INFO:Detectors:

Reentrancy in EnergyCreditTrader.buyCredits(uint256) (contracts/EnergyCreditTrader.sol#73-85):

        External calls:

        - address(msg.sender).transfer(msg.value - totalCost) (contracts/EnergyCreditTrader.sol#80)

        State variables written after the call(s):

        - creditBalance\[msg.sender] += amount (contracts/EnergyCreditTrader.sol#83)

        Event emitted after the call(s):

        - CreditsBought(msg.sender,amount,totalCost) (contracts/EnergyCreditTrader.sol#84)

Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4

INFO:Detectors:

Reentrancy in MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#85-94):

        External calls:

        - address(seller).transfer(amount) (contracts/MultiSigEscrow.sol#91)

        Event emitted after the call(s):

        - FundsReleased(seller,amount) (contracts/MultiSigEscrow.sol#93)

Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4

INFO:Slither:contracts/ analyzed (4 contracts with 100 detectors), 3 result(s) found



'solc --version' running

'solc contracts\\DAOTreasury.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\EnergyCreditTrader.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\MultiSigEscrow.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\SupplyChainTracker.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

INFO:Detectors:

Reentrancy in DAOTreasury.executeTransfer(uint256) (contracts/DAOTreasury.sol#107-118):

&nbsp;       External calls:

&nbsp;       - address(proposal.to).transfer(proposal.amount) (contracts/DAOTreasury.sol#115)

&nbsp;       Event emitted after the call(s):

&nbsp;       - TransferExecuted(proposalId,proposal.to,proposal.amount) (contracts/DAOTreasury.sol#117)

Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4

INFO:Detectors:

Reentrancy in EnergyCreditTrader.buyCredits(uint256) (contracts/EnergyCreditTrader.sol#73-85):

&nbsp;       External calls:

&nbsp;       - address(msg.sender).transfer(msg.value - totalCost) (contracts/EnergyCreditTrader.sol#80)

&nbsp;       State variables written after the call(s):

&nbsp;       - creditBalance\[msg.sender] += amount (contracts/EnergyCreditTrader.sol#83)

&nbsp;       Event emitted after the call(s):

&nbsp;       - CreditsBought(msg.sender,amount,totalCost) (contracts/EnergyCreditTrader.sol#84)

Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4

INFO:Detectors:

Reentrancy in MultiSigEscrow.finalizeRelease() (contracts/MultiSigEscrow.sol#85-94):

&nbsp;       External calls:

&nbsp;       - address(seller).transfer(amount) (contracts/MultiSigEscrow.sol#91)

&nbsp;       Event emitted after the call(s):

&nbsp;       - FundsReleased(seller,amount) (contracts/MultiSigEscrow.sol#93)

Reference: https://github.com/crytic/slither/wiki/Detector-Documentation#reentrancy-vulnerabilities-4

INFO:Slither:contracts/ analyzed (4 contracts with 100 detectors), 3 result(s) found



**Slither Output After Fix**

'solc --version' running

'solc contracts\\DAOTreasury.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\EnergyCreditTrader.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\MultiSigEscrow.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

'solc --version' running

'solc contracts\\SupplyChainTracker.sol --combined-json abi,ast,bin,bin-runtime,srcmap,srcmap-runtime,userdoc,devdoc,hashes --allow-paths .,C:\\Users\\xiangjinru\\Desktop\\CSIT5760\_assignment2\\contracts' running

INFO:Slither:contracts/ analyzed (4 contracts with 100 detectors), 0 result(s) found

