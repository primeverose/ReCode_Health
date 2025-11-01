const express = require('express');
const router = express.Router();
const { ethers } = require('ethers');
const crypto = require('crypto');
const axios = require('axios');

// Contract ABIs and addresses (load from environment or config)
const GENOMIC_DATA_REGISTRY = process.env.GENOMIC_DATA_REGISTRY_ADDRESS;
const BIO_ASSET_NFT = process.env.BIO_ASSET_NFT_ADDRESS;
const BIO_TOKEN = process.env.BIO_TOKEN_ADDRESS;

const provider = new ethers.JsonRpcProvider(process.env.SEPOLIA_RPC_URL);
const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);

/**
 * POST /api/genomic-data/upload
 * Upload genomic data (called by sequencing company)
 */
router.post('/upload', async (req, res) => {
  try {
    const { genomicData, userAddress, selfNullifier, metadata } = req.body;

    // Validate input
    if (!genomicData || !userAddress || !selfNullifier) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    // Step 1: Generate hash of genomic data
    const dataHash = ethers.keccak256(ethers.toUtf8Bytes(JSON.stringify(genomicData)));

    // Step 2: Encrypt data with Sui Seal (placeholder call to Sui service)
    const encryptedData = await encryptWithSuiSeal(genomicData);

    // Step 3: Upload to Walrus storage
    const walrusResult = await uploadToWalrus(encryptedData, metadata);
    const walrusStorageId = walrusResult.storageId;

    // Step 4: Register on blockchain
    const genomicDataRegistry = new ethers.Contract(
      GENOMIC_DATA_REGISTRY,
      require('../contracts/GenomicDataRegistry.json'),
      wallet
    );

    const tx = await genomicDataRegistry.registerGenomicData(
      dataHash,
      selfNullifier,
      userAddress,
      walrusStorageId
    );

    const receipt = await tx.wait();

    // Step 5: Mint BioAsset NFT
    const bioAssetNFT = new ethers.Contract(
      BIO_ASSET_NFT,
      require('../contracts/BioAssetNFT.json'),
      wallet
    );

    const tokenURI = `https://api.recodehealth.io/metadata/${dataHash}`;
    const nftTx = await bioAssetNFT.mintBioAsset(
      userAddress,
      dataHash,
      selfNullifier,
      tokenURI
    );

    const nftReceipt = await nftTx.wait();

    // Step 6: Distribute BioToken rewards
    const bioToken = new ethers.Contract(
      BIO_TOKEN,
      require('../contracts/BioToken.json'),
      wallet
    );

    const rewardAmount = ethers.parseEther('100'); // 100 BIO tokens
    const distributeTx = await bioToken.distributeDataRewards(
      userAddress, // data provider
      wallet.address, // sequencing company
      process.env.DAO_TREASURY_ADDRESS, // DAO treasury
      rewardAmount
    );

    await distributeTx.wait();

    res.json({
      success: true,
      dataHash,
      walrusStorageId,
      transactionHash: receipt.hash,
      nftTransactionHash: nftReceipt.hash,
      message: 'Genomic data uploaded successfully',
    });
  } catch (error) {
    console.error('Upload error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * GET /api/genomic-data/:dataHash
 * Get genomic data information
 */
router.get('/:dataHash', async (req, res) => {
  try {
    const { dataHash } = req.params;

    const genomicDataRegistry = new ethers.Contract(
      GENOMIC_DATA_REGISTRY,
      require('../contracts/GenomicDataRegistry.json'),
      provider
    );

    const record = await genomicDataRegistry.getGenomicData(dataHash);

    res.json({
      success: true,
      record: {
        dataHash: record.dataHash,
        selfNullifier: record.selfNullifier,
        sequencingCompany: record.sequencingCompany,
        walrusStorageId: record.walrusStorageId,
        timestamp: record.timestamp.toString(),
        isActive: record.isActive,
        owner: record.owner,
      },
    });
  } catch (error) {
    console.error('Get data error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * GET /api/genomic-data/user/:address
 * Get all genomic data for a user
 */
router.get('/user/:address', async (req, res) => {
  try {
    const { address } = req.params;

    const genomicDataRegistry = new ethers.Contract(
      GENOMIC_DATA_REGISTRY,
      require('../contracts/GenomicDataRegistry.json'),
      provider
    );

    // Get self-nullifier for user
    const selfNullifier = await genomicDataRegistry.ownerToNullifier(address);

    // Get all data hashes
    const dataHashes = await genomicDataRegistry.getUserDataHashes(selfNullifier);

    // Get details for each data hash
    const records = [];
    for (const hash of dataHashes) {
      const record = await genomicDataRegistry.getGenomicData(hash);
      records.push({
        dataHash: record.dataHash,
        selfNullifier: record.selfNullifier,
        sequencingCompany: record.sequencingCompany,
        walrusStorageId: record.walrusStorageId,
        timestamp: record.timestamp.toString(),
        isActive: record.isActive,
        owner: record.owner,
      });
    }

    res.json({
      success: true,
      records,
    });
  } catch (error) {
    console.error('Get user data error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /api/genomic-data/deactivate
 * Deactivate genomic data (withdraw consent)
 */
router.post('/deactivate', async (req, res) => {
  try {
    const { dataHash, userAddress } = req.body;

    // Verify ownership
    const genomicDataRegistry = new ethers.Contract(
      GENOMIC_DATA_REGISTRY,
      require('../contracts/GenomicDataRegistry.json'),
      provider
    );

    const record = await genomicDataRegistry.getGenomicData(dataHash);
    if (record.owner.toLowerCase() !== userAddress.toLowerCase()) {
      return res.status(403).json({ error: 'Not authorized' });
    }

    // Create user signer (in production, user should sign themselves)
    const userWallet = wallet; // Placeholder

    const registryWithSigner = genomicDataRegistry.connect(userWallet);
    const tx = await registryWithSigner.deactivateGenomicData(dataHash);
    const receipt = await tx.wait();

    res.json({
      success: true,
      transactionHash: receipt.hash,
      message: 'Genomic data deactivated successfully',
    });
  } catch (error) {
    console.error('Deactivate error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Helper: Encrypt data with Sui Seal
 */
async function encryptWithSuiSeal(data) {
  // Placeholder - in production, call Sui Seal service
  const encrypted = Buffer.from(JSON.stringify(data)).toString('base64');
  return encrypted;
}

/**
 * Helper: Upload to Walrus storage
 */
async function uploadToWalrus(encryptedData, metadata) {
  try {
    const walrusAPI = process.env.WALRUS_API_ENDPOINT;
    const response = await axios.post(`${walrusAPI}/store`, {
      data: encryptedData,
      metadata,
    });
    return response.data;
  } catch (error) {
    console.error('Walrus upload error:', error);
    throw error;
  }
}

module.exports = router;
