const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("Starting Election contract deployment...");

  // Get the contract factory
  const Election = await hre.ethers.getContractFactory("Election");
  
  // Deploy the contract
  console.log("Deploying Election contract...");
  const election = await Election.deploy();

  await election.deployed();

  console.log(`✅ Election contract deployed to: ${election.address}`);
  console.log(`📍 Network: ${hre.network.name}`);
  console.log(`⛽ Deployer: ${(await hre.ethers.getSigners())[0].address}`);

  // Get the contract artifact for ABI
  const artifact = await hre.artifacts.readArtifact("Election");

  // Prepare contract data
  const contractData = {
    address: election.address,
    abi: artifact.abi,
    network: hre.network.name,
    chainId: hre.network.config.chainId,
    deployedAt: new Date().toISOString(),
  };

  // Create frontend directory if it doesn't exist
  const frontendDir = path.join(__dirname, "..", "frontend-next", "src", "contracts");
  if (!fs.existsSync(frontendDir)) {
    fs.mkdirSync(frontendDir, { recursive: true });
  }

  // Write contract data to frontend
  const contractPath = path.join(frontendDir, "Election.json");
  fs.writeFileSync(contractPath, JSON.stringify(contractData, null, 2));

  console.log(`📄 Contract ABI and address saved to: ${contractPath}`);
  console.log("\n🎉 Deployment completed successfully!");
  console.log("\n📋 Next steps:");
  console.log("1. Start the frontend: cd frontend-next && npm run dev");
  console.log("2. Connect MetaMask to localhost:8545");
  console.log("3. Import test accounts from Hardhat node");
  console.log(`4. Admin address: ${(await hre.ethers.getSigners())[0].address}`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Deployment failed:");
    console.error(error);
    process.exitCode = 1;
  });
