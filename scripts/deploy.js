const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("Starting Election contract deployment...");

  // Get the contract factory
  const Election = await hre.ethers.getContractFactory("Election");
  
  // Deploy the contract
  const election = await Election.deploy();
  await election.deployed();

  console.log(`✅ Election contract deployed to: ${election.address}`);

  // Get the deployer (admin) address
  const [deployer] = await hre.ethers.getSigners();
  console.log(`📝 Admin address: ${deployer.address}`);

  // Prepare contract data for frontend
  const contractData = {
    address: election.address,
    network: hre.network.name,
    chainId: hre.network.config.chainId,
    admin: deployer.address,
    deployedAt: new Date().toISOString(),
  };

  // Get the contract ABI
  const artifactPath = path.join(
    __dirname,
    "../artifacts/contracts/Election.sol/Election.json"
  );
  const artifact = JSON.parse(fs.readFileSync(artifactPath, "utf8"));
  const abi = artifact.abi;

  // Create frontend config directory if it doesn't exist
  const frontendConfigDir = path.join(__dirname, "../frontend/src/contracts");
  if (!fs.existsSync(frontendConfigDir)) {
    fs.mkdirSync(frontendConfigDir, { recursive: true });
  }

  // Save contract address and network info
  const contractInfoPath = path.join(frontendConfigDir, "contract-info.json");
  fs.writeFileSync(contractInfoPath, JSON.stringify(contractData, null, 2));
  console.log(`✅ Contract info saved to: ${contractInfoPath}`);

  // Save contract ABI
  const abiPath = path.join(frontendConfigDir, "Election.json");
  fs.writeFileSync(abiPath, JSON.stringify({ abi }, null, 2));
  console.log(`✅ Contract ABI saved to: ${abiPath}`);

  console.log("\n🎉 Deployment completed successfully!");
  console.log("\n📋 Summary:");
  console.log(`   Contract Address: ${election.address}`);
  console.log(`   Network: ${hre.network.name}`);
  console.log(`   Admin: ${deployer.address}`);
  console.log("\n💡 Next steps:");
  console.log("   1. Import test accounts to MetaMask");
  console.log("   2. Start the frontend: cd frontend && npm start");
  console.log("   3. Connect MetaMask to localhost:8545");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Deployment failed:", error);
    process.exitCode = 1;
  });
