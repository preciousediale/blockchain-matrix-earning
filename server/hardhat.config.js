require("@nomicfoundation/hardhat-ethers");
require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

const { PRIVATE_KEY, BSCSCAN_API_KEY } = process.env;

if (!PRIVATE_KEY) {
  throw new Error("❌ PRIVATE_KEY not set in .env");
}
if (!BSCSCAN_API_KEY) {
  console.warn("⚠️ BSCSCAN_API_KEY not set (you won't be able to verify contracts)");
}

module.exports = {
  solidity: {
    version: "0.8.28",
    settings: {
      optimizer: {
        enabled: false, // Make sure this matches what was used during deployment
      },
    },
  },
  networks: {
    bscMain: {
      url: "https://bsc-dataseed4.defibit.io",
      accounts: [PRIVATE_KEY],
      chainId: 56,
    },
    polyTest: {
      url: "https://rpc-amoy.polygon.technology/",
      accounts: [PRIVATE_KEY],
      chainId: 80002,
    },
  },
  etherscan: {
    apiKey: {
      bsc: BSCSCAN_API_KEY,
    },
    customChains: [
      {
        network: "bsc",
        chainId: 56,
        urls: {
          apiURL: "https://api.bscscan.com/api",
          browserURL: "https://bscscan.com",
        },
      },
    ],
  },
};
