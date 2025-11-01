/**
 * ReCode Health Backend API Server
 * Coordinates blockchain, Walrus storage, and ROFL computation
 */

const express = require('express');
const cors = require('cors');
const { ethers } = require('ethers');
require('dotenv').config();

const WalrusClient = require('./walrus-client');
const OasisROFLService = require('./oasis-rofl-service');

const app = express();
const PORT = process.env.PORT || 3001;

// Middleware
app.use(cors());
app.use(express.json());

// Initialize services
const walrusClient = new WalrusClient();
const roflService = new OasisROFLService();

// Ethereum provider and contracts
let provider, bioTokenContract, bioAssetNFTContract, bioDAOContract;

// Contract ABIs (simplified for MVP)
const BioTokenABI = require('../contracts/artifacts/ethereum/BioToken.sol/BioToken.json').abi;
const BioAssetNFTABI = require('../contracts/artifacts/ethereum/BioAssetNFT.sol/BioAssetNFT.json').abi;
const BioDAOABI = require('../contracts/artifacts/ethereum/BioDAO.sol/BioDAO.json').abi;

// Load contract addresses
let contractAddresses;
try {
  contractAddresses = require('../contracts/deployments/sepolia.json');
} catch (error) {
  console.log('⚠️  Contract addresses not found. Please deploy contracts first.');
}

// Initialize blockchain connection
function initializeContracts() {
  if (!contractAddresses) return;

  provider = new ethers.JsonRpcProvider(process.env.SEPOLIA_RPC_URL);
  
  const signer = new ethers.Wallet(process.env.SEQUENCING_COMPANY_PRIVATE_KEY, provider);

  bioTokenContract = new ethers.Contract(
    contractAddresses.contracts.BioToken.address,
    BioTokenABI,
    signer
  );

  bioAssetNFTContract = new ethers.Contract(
    contractAddresses.contracts.BioAssetNFT.address,
    BioAssetNFTABI,
    signer
  );

  bioDAOContract = new ethers.Contract(
    contractAddresses.contracts.BioDAO.address,
    BioDAOABI,
    signer
  );

  console.log('✅ Contracts initialized');
}

// Routes

/**
 * Health check
 */
app.get('/api/health', (req, res) => {
  res.json({ 
    status: 'healthy',
    services: {
      blockchain: !!provider,
      walrus: true,
      rofl: true
    }
  });
});

/**
 * Upload genomic data (called by sequencing company)
 */
app.post('/api/genomic-data/upload', async (req, res) => {
  try {
    const { userAddress, genomicData, selfNullifier, metadata } = req.body;

    if (!userAddress || !genomicData || !selfNullifier) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    console.log('📤 Uploading genomic data for user:', userAddress);

    const encryptionKey = WalrusClient.generateEncryptionKey();
    const walrusStorage = await walrusClient.storeGenomicData(genomicData, encryptionKey);

    console.log('✅ Data stored on Walrus:', walrusStorage.blobId);

    const dataHash = '0x' + WalrusClient.hashData(genomicData);
    const selfNullifierHash = '0x' + WalrusClient.hashData(selfNullifier);
    const tokenURI = `ipfs://metadata/${walrusStorage.blobId}`;

    const tx = await bioAssetNFTContract.uploadGenomicData(
      userAddress, dataHash, selfNullifierHash,
      walrusStorage.blobId, JSON.stringify(metadata), tokenURI
    );

    const receipt = await tx.wait();
    const event = receipt.logs.find(log => {
      try {
        return bioAssetNFTContract.interface.parseLog(log).name === 'DataUploaded';
      } catch (e) { return false; }
    });

    const tokenId = event ? bioAssetNFTContract.interface.parseLog(event).args.tokenId : null;

    console.log('✅ BioAssetNFT minted, tokenId:', tokenId.toString());

    res.json({
      success: true,
      tokenId: tokenId.toString(),
      walrusBlobId: walrusStorage.blobId,
      transactionHash: receipt.hash,
      encryptionKey
    });

  } catch (error) {
    console.error('Error uploading genomic data:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Get user's genomic assets
 */
app.get('/api/user/:address/assets', async (req, res) => {
  try {
    const { address } = req.params;
    const tokenIds = await bioAssetNFTContract.getUserTokens(address);
    
    const assets = await Promise.all(
      tokenIds.map(async (tokenId) => {
        const data = await bioAssetNFTContract.getGenomicData(tokenId);
        return {
          tokenId: tokenId.toString(),
          dataHash: data.dataHash,
          walrusStorageId: data.walrusStorageId,
          uploadTimestamp: data.uploadTimestamp.toString(),
          consentActive: data.consentActive,
          metadata: JSON.parse(data.metadata)
        };
      })
    );

    res.json({ assets });
  } catch (error) {
    console.error('Error fetching user assets:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Create research proposal
 */
app.post('/api/proposals/create', async (req, res) => {
  try {
    const { description, criteria, snpTarget, requiredParticipants } = req.body;

    const tx = await bioDAOContract.createProposal(
      description, criteria, snpTarget, requiredParticipants
    );

    const receipt = await tx.wait();
    const event = receipt.logs.find(log => {
      try {
        return bioDAOContract.interface.parseLog(log).name === 'ProposalCreated';
      } catch (e) { return false; }
    });

    const proposalId = event ? bioDAOContract.interface.parseLog(event).args.proposalId : null;

    res.json({
      success: true,
      proposalId: proposalId.toString(),
      transactionHash: receipt.hash
    });
  } catch (error) {
    console.error('Error creating proposal:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Get proposal details
 */
app.get('/api/proposals/:proposalId', async (req, res) => {
  try {
    const { proposalId } = req.params;
    const proposal = await bioDAOContract.proposals(proposalId);

    res.json({
      proposalId: proposal.proposalId.toString(),
      researcher: proposal.researcher,
      description: proposal.description,
      criteria: proposal.criteria,
      snpTarget: proposal.snpTarget,
      priceInBioToken: proposal.priceInBioToken.toString(),
      status: proposal.status,
      votesFor: proposal.votesFor.toString(),
      votesAgainst: proposal.votesAgainst.toString(),
      participantCount: proposal.participantCount.toString(),
      requiredParticipants: proposal.requiredParticipants.toString()
    });
  } catch (error) {
    console.error('Error fetching proposal:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Execute ROFL computation
 */
app.post('/api/proposals/:proposalId/compute', async (req, res) => {
  try {
    const { proposalId } = req.params;

    console.log('🔬 Starting computation for proposal:', proposalId);

    const proposal = await bioDAOContract.proposals(proposalId);
    
    if (proposal.status !== 2) {
      return res.status(400).json({ error: 'Proposal not approved' });
    }

    const participantTokenIds = await bioDAOContract.getProposalParticipants(proposalId);

    if (participantTokenIds.length === 0) {
      return res.status(400).json({ error: 'No participants' });
    }

    const participantData = {};
    for (const tokenId of participantTokenIds) {
      const data = await bioAssetNFTContract.getGenomicData(tokenId);
      participantData[tokenId.toString()] = {
        walrusBlobId: data.walrusStorageId,
        metadata: JSON.parse(data.metadata),
        encryptionMetadata: {}
      };
    }

    const proposalData = { participants: participantData };
    const result = await roflService.executeSecureComputation(
      proposalData,
      participantTokenIds.map(id => id.toString()),
      proposal.snpTarget
    );

    console.log('✅ Computation completed');

    res.json({
      success: true,
      results: result.results,
      attestation: result.attestation,
      timestamp: result.timestamp
    });
  } catch (error) {
    console.error('Error executing computation:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Distribute revenue
 */
app.post('/api/proposals/:proposalId/distribute', async (req, res) => {
  try {
    const { proposalId } = req.params;
    const { participantAddresses, companyAddresses } = req.body;

    const tx = await bioDAOContract.distributeRevenue(
      proposalId, participantAddresses, companyAddresses
    );

    const receipt = await tx.wait();

    res.json({ success: true, transactionHash: receipt.hash });
  } catch (error) {
    console.error('Error distributing revenue:', error);
    res.status(500).json({ error: error.message });
  }
});

// Initialize and start server
if (process.env.SEPOLIA_RPC_URL && process.env.SEQUENCING_COMPANY_PRIVATE_KEY) {
  initializeContracts();
}

app.listen(PORT, () => {
  console.log(`🚀 ReCode Health Backend running on port ${PORT}`);
  console.log(`📍 API endpoint: http://localhost:${PORT}/api`);
});

module.exports = app;
