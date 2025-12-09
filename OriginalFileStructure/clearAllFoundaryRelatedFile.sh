#!/bin/bash
function clear_all_foundry_and_its_lib(){
    forge remove -f OpenZeppelin/openzeppelin-contracts
    rm -rf .git
    rm -rf .github
    rm -r node_modules
    rm -r out
    rm -r lib
    rm foundry.toml
    rm foundry.lock
    rm .gitignore
    rm gitmodules
    rm package.json
    rm package-lock.json
    rm src/Counter.sol
    rm test/Counter.t.sol
    rm README.md
}

cd ./question1
clear_all_foundry_and_its_lib


cd ../question2
clear_all_foundry_and_its_lib