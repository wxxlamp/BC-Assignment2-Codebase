require("@nomicfoundation/hardhat-toolbox");

module.exports = {
  solidity: {
    compilers: [
      { version: "0.8.28" }, // Add this line
      { version: "0.8.20" }, // Keep existing if needed
    ],
  },
};