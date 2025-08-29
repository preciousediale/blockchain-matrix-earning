

async function main() {
  // Get the ContractFactory and Signers
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);

  // Contract Factory - Replace 'Registration' with your contract name
  const Registration = await ethers.getContractFactory("Markman");

  // Deploy the contract - this returns a contract instance
  const registration = await Registration.deploy();
  console.log("Contract deployed to:", registration.address);

  // Wait for the contract to be deployed
  await registration.waitForDeployment();

  console.log("Contract successfully deployed and deployed at:", await registration.getAddress());
}

// Run the deployment
main()
  .then(() => process.exit(0))
  .catch((error) => {
      console.error(error);
      process.exit(1);
  });
