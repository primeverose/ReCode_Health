# ReCode Health - Quick Start Guide

## 🚀 Quick Start (5 minutes)

### 1. Installation

```bash
# Clone the repository
git clone https://github.com/your-org/recode-health.git
cd recode-health

# Install dependencies
npm install
```

### 2. Environment Setup

```bash
# Copy environment template
cp .env.example .env

# Edit .env file with your settings
# REQUIRED: Add your private key and RPC URL
nano .env
```

**Minimum Required Settings:**
```env
PRIVATE_KEY=your_sepolia_private_key_here
SEPOLIA_RPC_URL=https://rpc.sepolia.org
```

### 3. Compile Contracts

```bash
npx hardhat compile
```

### 4. Run Tests

```bash
npx hardhat test
```

Expected output:
```
  ReCode Health Platform
    BioToken
      ✓ Should deploy with correct initial supply
      ✓ Should mint with automatic reward distribution
      ✓ Should enable voting after delegation
    BioAssetNFT
      ✓ Should mint NFT with correct metadata
      ✓ Should update and check metadata
      ✓ Should match research criteria correctly
    ...
```

### 5. Deploy to Sepolia Testnet

```bash
# Make sure you have Sepolia ETH in your wallet
# Get free Sepolia ETH from: https://sepoliafaucet.com/

npx hardhat run scripts/deploy.js --network sepolia
```

This will:
- Deploy all smart contracts
- Setup roles and permissions
- Save deployment addresses to `deployments/`
- Print verification commands

### 6. Update Environment

After deployment, update your `.env` file with the contract addresses:

```env
BIO_TOKEN_ADDRESS=0x...
BIO_ASSET_NFT_ADDRESS=0x...
DATA_REGISTRY_ADDRESS=0x...
BIO_DAO_ADDRESS=0x...
RESEARCH_PROPOSAL_MANAGER_ADDRESS=0x...
```

### 7. Start Backend Server

```bash
npm run backend
```

Backend will start on `http://localhost:3000`

### 8. Test the API

```bash
# Health check
curl http://localhost:3000/health

# Get platform stats
curl http://localhost:3000/api/stats
```

## 📋 Complete Workflow Example

### For Sequencing Companies

```bash
# Run the sequencing company example
node examples/sequencing-company-workflow.js
```

This script will:
1. Register genomic data
2. Mint BioAssetNFT
3. Distribute BioToken rewards

### For Research Institutes

```bash
# Run the research institute example
node examples/research-institute-workflow.js
```

This script will:
1. Submit research proposal
2. Wait for DAO approval
3. Collect participant consent
4. Execute ROFL computation
5. Distribute payments

### For Data Providers (Individuals)

```bash
# Run the data provider example
node examples/data-provider-workflow.js
```

This script will:
1. View owned BioAssets
2. Check BioToken balance
3. Browse eligible studies
4. Consent to research
5. Revoke consent

## 🔧 Development Workflow

### Local Development

```bash
# Start local Hardhat node
npx hardhat node

# In another terminal, deploy to local network
npx hardhat run scripts/deploy.js --network localhost

# Run backend against local network
npm run backend
```

### Testing

```bash
# Run all tests
npm test

# Run specific test file
npx hardhat test test/ReCodeHealth.test.js

# Run tests with coverage
npx hardhat coverage

# Run tests with gas reporting
REPORT_GAS=true npx hardhat test
```

### Contract Verification

After deploying to Sepolia, verify your contracts:

```bash
# Get contract addresses from deployment output
npx hardhat verify --network sepolia BIO_TOKEN_ADDRESS "DAO_TREASURY" "PLATFORM_WALLET"
npx hardhat verify --network sepolia BIO_ASSET_NFT_ADDRESS
npx hardhat verify --network sepolia DATA_REGISTRY_ADDRESS
npx hardhat verify --network sepolia BIO_DAO_ADDRESS "BIO_TOKEN_ADDRESS"
npx hardhat verify --network sepolia RESEARCH_PROPOSAL_MANAGER_ADDRESS "BIO_TOKEN_ADDRESS" "BIO_DAO_ADDRESS"
```

## 🧪 Example Use Cases

### 1. Upload Genomic Data

```javascript
const response = await fetch('http://localhost:3000/api/data/upload', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
        dataHash: '0x1234...',
        selfNullifier: '0x5678...',
        dataProvider: '0xabcd...',
        walrusId: 'blob_123',
        metadata: {
            ethnicity: 'East Asian',
            ageGroup: 2,
            sex: 1,
            sequencingType: 'WGS'
        }
    })
});

const result = await response.json();
console.log('NFT minted:', result.data.nftMinted);
console.log('Rewards:', result.data.rewardAmount);
```

### 2. Submit Research Proposal

```javascript
const response = await fetch('http://localhost:3000/api/proposals/submit', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
        title: 'EGFR Variant Study',
        description: 'Study EGFR variants in East Asian women aged 30-40',
        computationDescription: 'Calculate rs11543464 allele frequency',
        criteria: {
            ethnicity: 'East Asian',
            minAge: 2,
            maxAge: 3,
            sex: 1,
            minSamples: 1000,
            sequencingType: 'WGS'
        }
    })
});

const result = await response.json();
console.log('Proposal submitted:', result.success);
```

### 3. Consent to Study

```javascript
const response = await fetch('http://localhost:3000/api/proposals/1/consent', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
        userAddress: '0x...',
        consent: true
    })
});

const result = await response.json();
console.log('Consent recorded:', result.success);
```

## 📱 ImToken Integration

Your BioAssetNFTs are automatically viewable in ImToken wallet:

1. Open ImToken
2. Go to "Collectibles" tab
3. Add Sepolia network if not already added
4. Your BioAssets will appear automatically

Contract addresses for ImToken:
- **BioAssetNFT**: [Your deployed address]
- **Network**: Ethereum Sepolia
- **Token Standard**: ERC-721

## 🔐 Security Checklist

Before going to production:

- [ ] Audit all smart contracts
- [ ] Set up multi-sig for admin operations
- [ ] Implement rate limiting on API
- [ ] Setup monitoring and alerting
- [ ] Configure proper CORS settings
- [ ] Use secure key management (e.g., AWS KMS, HashiCorp Vault)
- [ ] Implement proper error handling
- [ ] Add request authentication
- [ ] Setup SSL/TLS for API
- [ ] Perform penetration testing

## 🐛 Troubleshooting

### Contract Deployment Fails

```bash
# Check your Sepolia ETH balance
npx hardhat run scripts/check-balance.js --network sepolia

# If balance is low, get free Sepolia ETH from faucets:
# - https://sepoliafaucet.com/
# - https://www.infura.io/faucet/sepolia
```

### Backend Won't Start

```bash
# Check if contract addresses are set in .env
cat .env | grep ADDRESS

# If missing, deploy contracts first
npx hardhat run scripts/deploy.js --network sepolia
```

### Tests Failing

```bash
# Clean artifacts and cache
npx hardhat clean

# Reinstall dependencies
rm -rf node_modules package-lock.json
npm install

# Try again
npx hardhat test
```

## 📚 Next Steps

1. **Frontend Development**: Build user interface (React recommended)
2. **Sui Integration**: Deploy Move contracts for Walrus storage
3. **ROFL Integration**: Setup Oasis ROFL for secure computation
4. **Event Indexing**: Implement The Graph or similar for efficient queries
5. **Production Deployment**: Deploy to mainnet with proper security measures

## 💡 Tips

- Use a dedicated wallet for development
- Never commit private keys to git
- Test thoroughly on testnet before mainnet
- Monitor gas prices for optimal deployment
- Join our Discord for support: [link]

## 📞 Support

- **Documentation**: `/docs` folder
- **GitHub Issues**: https://github.com/your-org/recode-health/issues
- **Email**: dev@recodehealth.io
- **Discord**: [Discord invite link]

---

**Happy Building! 🧬**
