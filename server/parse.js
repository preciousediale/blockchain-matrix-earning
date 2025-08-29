const { ethers } = require("hardhat");

async function main() {
    console.log('ethers:', ethers);
    const amount = ethers.utils.parseUnits("4", 18);
    console.log('Parsed Amount:', amount.toString());
}

main();
