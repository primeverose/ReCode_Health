const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("Starting ReCode Health deployment to Sepolia...\n");

  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", (await deployer.provider.getBalance(deployer.address)).toString(), "\n");

  // Deploy BioToken
  console.log("1. Deploying BioToken...");
  const daoTreasuryTemp = deployer.address; // Temporary, will update after DAO deployment
  const platformWallet = deployer.address;
  
  const BioToken = await hre.ethers.getContractFactory("BioToken");
  const bioToken = await BioToken.deploy(daoTreasuryTemp, platformWallet);
  await bioToken.waitForDeployment();
  const bioTokenAddress = await bioToken.getAddress();
  console.log("   BioToken deployed to:", bioTokenAddress);
  console.log("   Initial supply:", await bioToken.totalSupply(), "\n");

  // Deploy BioAssetNFT
  console.log("2. Deploying BioAssetNFT...");
  const BioAssetNFT = await hre.ethers.getContractFactory("BioAssetNFT");
  const bioAssetNFT = await BioAssetNFT.deploy();
  await bioAssetNFT.waitForDeployment();
  const bioAssetNFTAddress = await bioAssetNFT.getAddress();
  console.log("   BioAssetNFT deployed to:", bioAssetNFTAddress, "\n");

  // Deploy DataRegistry
  console.log("3. Deploying DataRegistry...");
  const DataRegistry = await hre.ethers.getContractFactory("DataRegistry");
  const dataRegistry = await DataRegistry.deploy();
  await dataRegistry.waitForDeployment();
  const dataRegistryAddress = await dataRegistry.getAddress();
  console.log("   DataRegistry deployed to:", dataRegistryAddress, "\n");

  // Deploy BioDAO
  console.log("4. Deploying BioDAO...");
  const BioDAO = await hre.ethers.getContractFactory("BioDAO");
  const bioDAO = await BioDAO.deploy(bioTokenAddress);
  await bioDAO.waitForDeployment();
  const bioDAOAddress = await bioDAO.getAddress();
  console.log("   BioDAO deployed to:", bioDAOAddress, "\n");

  // Update BioToken DAO treasury
  console.log("5. Updating BioToken DAO treasury...");
  const updateTx = await bioToken.updateDaoTreasury(bioDAOAddress);
  await updateTx.wait();
  console.log("   DAO treasury updated to:", bioDAOAddress, "\n");

  // Deploy ResearchProposalManager
  console.log("6. Deploying ResearchProposalManager...");
  const ResearchProposalManager = await hre.ethers.getContractFactory("ResearchProposalManager");
  const researchProposalManager = await ResearchProposalManager.deploy(
    bioTokenAddress,
    bioDAOAddress
  );
  await researchProposalManager.waitForDeployment();
  const researchProposalManagerAddress = await researchProposalManager.getAddress();
  console.log("   ResearchProposalManager deployed to:", researchProposalManagerAddress, "\n");

  // Setup roles and permissions
  console.log("7. Setting up roles and permissions...");
  
  // Grant MINTER_ROLE to deployer for BioToken
  const MINTER_ROLE = await bioToken.MINTER_ROLE();
  console.log("   Granting MINTER_ROLE to deployer...");
  
  // Grant MINTER_ROLE to ResearchProposalManager for BioAssetNFT
  const NFT_MINTER_ROLE = await bioAssetNFT.MINTER_ROLE();
  console.log("   Granting MINTER_ROLE to ResearchProposalManager for NFT...");
  const grantNFTMinterTx = await bioAssetNFT.grantRole(NFT_MINTER_ROLE, deployer.address);
  await grantNFTMinterTx.wait();
  
  // Grant DAO_ROLE to BioDAO in ResearchProposalManager
  const DAO_ROLE = await researchProposalManager.DAO_ROLE();
  console.log("   Granting DAO_ROLE to BioDAO...");
  const grantDAORoleTx = await researchProposalManager.grantRole(DAO_ROLE, bioDAOAddress);
  await grantDAORoleTx.wait();
  
  // Grant ROFL_OPERATOR_ROLE to deployer (temporary, should be ROFL service address)
  const ROFL_OPERATOR_ROLE = await researchProposalManager.ROFL_OPERATOR_ROLE();
  console.log("   Granting ROFL_OPERATOR_ROLE to deployer (temporary)...");
  const grantROFLRoleTx = await researchProposalManager.grantRole(ROFL_OPERATOR_ROLE, deployer.address);
  await grantROFLRoleTx.wait();
  
  // Grant SEQUENCING_COMPANY_ROLE to deployer (for testing)
  const SEQUENCING_COMPANY_ROLE = await dataRegistry.SEQUENCING_COMPANY_ROLE();
  console.log("   Granting SEQUENCING_COMPANY_ROLE to deployer (for testing)...");
  const grantSeqCompanyTx = await dataRegistry.grantRole(SEQUENCING_COMPANY_ROLE, deployer.address);
  await grantSeqCompanyTx.wait();
  
  console.log("   All roles granted successfully!\n");

  // Delegate voting power to self
  console.log("8. Delegating voting power...");
  const delegateTx = await bioToken.delegate(deployer.address);
  await delegateTx.wait();
  console.log("   Voting power delegated\n");

  // Save deployment addresses
  const deploymentInfo = {
    network: hre.network.name,
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: {
      BioToken: bioTokenAddress,
      BioAssetNFT: bioAssetNFTAddress,
      DataRegistry: dataRegistryAddress,
      BioDAO: bioDAOAddress,
      ResearchProposalManager: researchProposalManagerAddress
    },
    configuration: {
      daoTreasury: bioDAOAddress,
      platformWallet: platformWallet,
      votingDelay: "1 day",
      votingPeriod: "1 week",
      proposalThreshold: "100 BIO",
      quorumPercentage: "4%"
    }
  };

  const deploymentsDir = path.join(__dirname, "../deployments");
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir);
  }

  const filename = `deployment-${hre.network.name}-${Date.now()}.json`;
  fs.writeFileSync(
    path.join(deploymentsDir, filename),
    JSON.stringify(deploymentInfo, null, 2)
  );

  console.log("=".repeat(60));
  console.log("DEPLOYMENT SUMMARY");
  console.log("=".repeat(60));
  console.log("Network:", hre.network.name);
  console.log("Deployer:", deployer.address);
  console.log("\nContract Addresses:");
  console.log("BioToken:                ", bioTokenAddress);
  console.log("BioAssetNFT:             ", bioAssetNFTAddress);
  console.log("DataRegistry:            ", dataRegistryAddress);
  console.log("BioDAO:                  ", bioDAOAddress);
  console.log("ResearchProposalManager: ", researchProposalManagerAddress);
  console.log("\nDeployment info saved to:", filename);
  console.log("=".repeat(60));

  // Verification instructions
  console.log("\n📝 To verify contracts on Etherscan, run:");
  console.log(`npx hardhat verify --network ${hre.network.name} ${bioTokenAddress} "${bioDAOAddress}" "${platformWallet}"`);
  console.log(`npx hardhat verify --network ${hre.network.name} ${bioAssetNFTAddress}`);
  console.log(`npx hardhat verify --network ${hre.network.name} ${dataRegistryAddress}`);
  console.log(`npx hardhat verify --network ${hre.network.name} ${bioDAOAddress} "${bioTokenAddress}"`);
  console.log(`npx hardhat verify --network ${hre.network.name} ${researchProposalManagerAddress} "${bioTokenAddress}" "${bioDAOAddress}"`);

  console.log("\n✅ Deployment completed successfully!");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
