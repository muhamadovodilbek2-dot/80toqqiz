import hre from "hardhat";

async function main() {
  const [deployer] = await hre.ethers.getSigners();

  console.log("Deploying contracts with the account:", deployer.address);

  // The address from the user request
  const initialOwner = "0x7b6AAE8F15b2C6b6d4F5b1Aa1970639e37b4Bd8A";

  const RealEstate = await hre.ethers.getContractFactory("RealEstate");
  const realEstate = await RealEstate.deploy(initialOwner);

  await realEstate.waitForDeployment();

  console.log("RealEstate deployed to:", await realEstate.getAddress());
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
