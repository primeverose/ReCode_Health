import { SuiClient } from '@mysten/sui.js/client';
import { TransactionBlock } from '@mysten/sui.js/transactions';
import { Ed25519Keypair } from '@mysten/sui.js/keypairs/ed25519';
import axios from 'axios';

const SUI_NETWORK = process.env.REACT_APP_SUI_NETWORK || 'testnet';
const WALRUS_API = process.env.REACT_APP_WALRUS_API || 'https://walrus-testnet.mystenlabs.com';

export class SuiWalrusService {
  constructor() {
    this.client = new SuiClient({ url: `https://fullnode.${SUI_NETWORK}.sui.io:443` });
    this.walrusClient = axios.create({
      baseURL: WALRUS_API,
      headers: {
        'Content-Type': 'application/json',
      },
    });
  }

  /**
   * Encrypt data using Sui Seal (placeholder - actual implementation requires Sui Seal SDK)
   * In production, this would use the official Sui Seal encryption library
   */
  async encryptWithSuiSeal(data, publicKey) {
    try {
      // Placeholder for Sui Seal encryption
      // Actual implementation:
      // import { SuiSeal } from '@mysten/sui-seal';
      // const encrypted = await SuiSeal.encrypt(data, publicKey);
      
      console.log('Encrypting data with Sui Seal...');
      
      // For now, return base64 encoded data
      // In production, replace with actual Sui Seal encryption
      const encoder = new TextEncoder();
      const dataArray = encoder.encode(JSON.stringify(data));
      const base64 = btoa(String.fromCharCode(...dataArray));
      
      return {
        encryptedData: base64,
        encryptionMetadata: {
          algorithm: 'sui-seal',
          timestamp: Date.now(),
          publicKey,
        },
      };
    } catch (error) {
      console.error('Error encrypting with Sui Seal:', error);
      throw error;
    }
  }

  /**
   * Upload encrypted data to Walrus storage
   */
  async uploadToWalrus(encryptedData, metadata = {}) {
    try {
      console.log('Uploading to Walrus storage...');
      
      const uploadData = {
        data: encryptedData,
        metadata: {
          ...metadata,
          uploadedAt: Date.now(),
          version: '1.0',
        },
      };

      const response = await this.walrusClient.post('/store', uploadData);
      
      return {
        blobId: response.data.blobId,
        storageId: response.data.storageId,
        url: response.data.url,
        ...response.data,
      };
    } catch (error) {
      console.error('Error uploading to Walrus:', error);
      throw error;
    }
  }

  /**
   * Download data from Walrus storage
   */
  async downloadFromWalrus(storageId) {
    try {
      console.log('Downloading from Walrus storage...');
      
      const response = await this.walrusClient.get(`/retrieve/${storageId}`);
      return response.data;
    } catch (error) {
      console.error('Error downloading from Walrus:', error);
      throw error;
    }
  }

  /**
   * Decrypt data using Sui Seal (placeholder)
   */
  async decryptWithSuiSeal(encryptedData, privateKey) {
    try {
      // Placeholder for Sui Seal decryption
      // Actual implementation:
      // import { SuiSeal } from '@mysten/sui-seal';
      // const decrypted = await SuiSeal.decrypt(encryptedData, privateKey);
      
      console.log('Decrypting data with Sui Seal...');
      
      // For now, decode base64
      // In production, replace with actual Sui Seal decryption
      const binaryString = atob(encryptedData);
      const bytes = new Uint8Array(binaryString.length);
      for (let i = 0; i < binaryString.length; i++) {
        bytes[i] = binaryString.charCodeAt(i);
      }
      const decoder = new TextDecoder();
      const jsonString = decoder.decode(bytes);
      
      return JSON.parse(jsonString);
    } catch (error) {
      console.error('Error decrypting with Sui Seal:', error);
      throw error;
    }
  }

  /**
   * Complete workflow: Encrypt and upload genomic data
   */
  async uploadGenomicData(genomicData, userPublicKey, metadata = {}) {
    try {
      // Step 1: Encrypt data with Sui Seal
      const { encryptedData, encryptionMetadata } = await this.encryptWithSuiSeal(
        genomicData,
        userPublicKey
      );

      // Step 2: Upload to Walrus
      const uploadResult = await this.uploadToWalrus(encryptedData, {
        ...metadata,
        encryption: encryptionMetadata,
        dataType: 'genomic',
      });

      return {
        success: true,
        storageId: uploadResult.storageId,
        blobId: uploadResult.blobId,
        encryptionMetadata,
        ...uploadResult,
      };
    } catch (error) {
      console.error('Error in uploadGenomicData workflow:', error);
      throw error;
    }
  }

  /**
   * Complete workflow: Download and decrypt genomic data
   */
  async downloadGenomicData(storageId, userPrivateKey) {
    try {
      // Step 1: Download from Walrus
      const encryptedData = await this.downloadFromWalrus(storageId);

      // Step 2: Decrypt with Sui Seal
      const decryptedData = await this.decryptWithSuiSeal(
        encryptedData.data,
        userPrivateKey
      );

      return {
        success: true,
        data: decryptedData,
        metadata: encryptedData.metadata,
      };
    } catch (error) {
      console.error('Error in downloadGenomicData workflow:', error);
      throw error;
    }
  }

  /**
   * Generate hash of genomic data
   */
  generateDataHash(data) {
    const dataString = JSON.stringify(data);
    const encoder = new TextEncoder();
    const dataArray = encoder.encode(dataString);
    
    // Create SHA-256 hash
    return crypto.subtle.digest('SHA-256', dataArray).then(hashBuffer => {
      const hashArray = Array.from(new Uint8Array(hashBuffer));
      const hashHex = hashArray.map(b => b.toString(16).padStart(2, '0')).join('');
      return '0x' + hashHex;
    });
  }

  /**
   * Check if data exists in Walrus
   */
  async checkDataExists(storageId) {
    try {
      const response = await this.walrusClient.head(`/retrieve/${storageId}`);
      return response.status === 200;
    } catch (error) {
      return false;
    }
  }

  /**
   * Delete data from Walrus (if supported)
   */
  async deleteFromWalrus(storageId) {
    try {
      console.log('Deleting from Walrus storage...');
      const response = await this.walrusClient.delete(`/delete/${storageId}`);
      return response.data;
    } catch (error) {
      console.error('Error deleting from Walrus:', error);
      throw error;
    }
  }

  /**
   * Get storage statistics
   */
  async getStorageStats(storageId) {
    try {
      const response = await this.walrusClient.get(`/stats/${storageId}`);
      return response.data;
    } catch (error) {
      console.error('Error getting storage stats:', error);
      throw error;
    }
  }
}

export default new SuiWalrusService();
