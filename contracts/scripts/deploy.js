const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("🚀 Starting ReCode Health deployment to Sepolia...\n");

  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", (await hre.ethers.provider.getBalance(deployer.address)).toString(), "\n");

  // Deploy BioToken
  console.log("📝 Deploying BioToken...");
  const BioToken = await hre.ethers.getContractFactory("BioToken");
  const bioToken = await BioToken.deploy();
  await bioToken.waitForDeployment();
  const bioTokenAddress = await bioToken.getAddress();
  console.log("✅ BioToken deployed to:", bioTokenAddress, "\n");

  // Deploy BioAssetNFT
  console.log("📝 Deploying BioAssetNFT...");
  const BioAssetNFT = await hre.ethers.getContractFactory("BioAssetNFT");
  const bioAssetNFT = await BioAssetNFT.deploy(bioTokenAddress);
  await bioAssetNFT.waitForDeployment();
  const bioAssetNFTAddress = await bioAssetNFT.getAddress();
  console.log("✅ BioAssetNFT deployed to:", bioAssetNFTAddress, "\n");

  // Deploy BioDAO with treasury as deployer for MVP
  console.log("📝 Deploying BioDAO...");
  const BioDAO = await hre.ethers.getContractFactory("BioDAO");
  const bioDAO = await BioDAO.deploy(bioTokenAddress, deployer.address);
  await bioDAO.waitForDeployment();
  const bioDAOAddress = await bioDAO.getAddress();
  console.log("✅ BioDAO deployed to:", bioDAOAddress, "\n");

  // Setup: Add BioAssetNFT and BioDAO as minters
  console.log("⚙️  Setting up permissions...");
  
  console.log("Adding BioAssetNFT as BioToken minter...");
  let tx = await bioToken.addMinter(bioAssetNFTAddress);
  await tx.wait();
  console.log("✅ BioAssetNFT added as minter");

  console.log("Adding BioDAO as BioToken minter...");
  tx = await bioToken.addMinter(bioDAOAddress);
  await tx.wait();
  console.log("✅ BioDAO added as minter\n");

  // Save deployment addresses
  const deploymentInfo = {
    network: "sepolia",
    chainId: 11155111,
    deployedAt: new Date().toISOString(),
    deployer: deployer.address,
    contracts: {
      BioToken: {
        address: bioTokenAddress,
        name: "BioToken",
        symbol: "BIO"
      },
      BioAssetNFT: {
        address: bioAssetNFTAddress,
        name: "BioAsset",
        symbol: "BIOASSET"
      },
      BioDAO: {
        address: bioDAOAddress,
        treasury: deployer.address
      }
    }
  };

  const deploymentsDir = path.join(__dirname, "..", "deployments");
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir, { recursive: true });
  }

  const deploymentPath = path.join(deploymentsDir, "sepolia.json");
  fs.writeFileSync(deploymentPath, JSON.stringify(deploymentInfo, null, 2));
  console.log("💾 Deployment info saved to:", deploymentPath, "\n");

  // Also save to frontend src
  const frontendDir = path.join(__dirname, "..", "..", "frontend", "src", "contracts");
  if (!fs.existsSync(frontendDir)) {
    fs.mkdirSync(frontendDir, { recursive: true });
  }
  
  const frontendDeploymentPath = path.join(frontendDir, "deployments.json");
  fs.writeFileSync(frontendDeploymentPath, JSON.stringify(deploymentInfo, null, 2));
  console.log("💾 Deployment info copied to frontend:", frontendDeploymentPath, "\n");

  console.log("✨ Deployment Summary:");
  console.log("═══════════════════════════════════════════════════");
  console.log("BioToken:     ", bioTokenAddress);
  console.log("BioAssetNFT:  ", bioAssetNFTAddress);
  console.log("BioDAO:       ", bioDAOAddress);
  console.log("═══════════════════════════════════════════════════");
  console.log("\n📋 Next steps:");
  console.log("1. Verify contracts on Etherscan:");
  console.log(`   npx hardhat verify --network sepolia ${bioTokenAddress}`);
  console.log(`   npx hardhat verify --network sepolia ${bioAssetNFTAddress} ${bioTokenAddress}`);
  console.log(`   npx hardhat verify --network sepolia ${bioDAOAddress} ${bioTokenAddress} ${deployer.address}`);
  console.log("\n2. Update frontend with contract addresses");
  console.log("3. Add sequencing companies using BioAssetNFT.authorizeCompany()");
  console.log("4. Fund contracts with test ETH for gas\n");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
