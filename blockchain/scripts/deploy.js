import hre from "hardhat";

async function main() {
  const [deployer] = await hre.ethers.getSigners();

  console.log("Deploying contracts with the account:", deployer.address);

  // The address from the user request
  const initialOwner = "0xA89c45b89b0558e866c5B983E27a61Df6b0FA968";

  const RealEstate = await hre.ethers.getContractFactory("RealEstate");
  const realEstate = await RealEstate.deploy(initialOwner);

  await realEstate.waitForDeployment();

  console.log("RealEstate deployed to:", await realEstate.getAddress());
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
