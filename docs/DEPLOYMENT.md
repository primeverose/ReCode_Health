# Deployment Guide

## Prerequisites

Before deploying ReCode Health, ensure you have:

1. **Node.js** v18 or higher
2. **MetaMask** wallet installed
3. **Sepolia ETH** for gas fees (get from [Sepolia Faucet](https://sepoliafaucet.com/))
4. **Private Keys** for deployment wallets

## Step 1: Environment Setup

### Contracts Environment

Create `contracts/.env`:

\`\`\`env
SEPOLIA_RPC_URL=https://rpc.sepolia.org
PRIVATE_KEY=your_deployer_private_key_here
ETHERSCAN_API_KEY=your_etherscan_api_key_for_verification
\`\`\`

**Security Note**: Never commit private keys to Git!

### Backend Environment

Create `backend/.env`:

\`\`\`env
PORT=3001
SEPOLIA_RPC_URL=https://rpc.sepolia.org
SEQUENCING_COMPANY_PRIVATE_KEY=your_company_wallet_private_key
WALRUS_PUBLISHER_URL=https://publisher.walrus-testnet.walrus.space
WALRUS_AGGREGATOR_URL=https://aggregator.walrus-testnet.walrus.space
OASIS_ROFL_ENDPOINT=https://rofl-endpoint.oasis.io
\`\`\`

### Frontend Environment

Create `frontend/.env`:

\`\`\`env
VITE_API_URL=http://localhost:3001/api
VITE_CHAIN_ID=11155111
VITE_CHAIN_NAME=Sepolia
\`\`\`

## Step 2: Deploy Smart Contracts

\`\`\`bash
cd contracts

# Install dependencies
npm install

# Compile contracts
npm run compile

# Deploy to Sepolia
npm run deploy:sepolia
\`\`\`

**Expected Output:**
\`\`\`
🚀 Starting ReCode Health deployment to Sepolia...

Deploying contracts with account: 0x...
Account balance: ...

📝 Deploying BioToken...
✅ BioToken deployed to: 0x...

📝 Deploying BioAssetNFT...
✅ BioAssetNFT deployed to: 0x...

📝 Deploying BioDAO...
✅ BioDAO deployed to: 0x...

⚙️  Setting up permissions...
✅ BioAssetNFT added as minter
✅ BioDAO added as minter

💾 Deployment info saved to: deployments/sepolia.json
\`\`\`

**Important**: Save the contract addresses from `deployments/sepolia.json`

## Step 3: Verify Contracts (Optional but Recommended)

\`\`\`bash
# Verify BioToken
npx hardhat verify --network sepolia <BIOTOKEN_ADDRESS>

# Verify BioAssetNFT
npx hardhat verify --network sepolia <BIOASSETNFT_ADDRESS> <BIOTOKEN_ADDRESS>

# Verify BioDAO
npx hardhat verify --network sepolia <BIODAO_ADDRESS> <BIOTOKEN_ADDRESS> <TREASURY_ADDRESS>
\`\`\`

## Step 4: Configure Sequencing Company Authorization

After deployment, authorize your sequencing company wallet:

\`\`\`javascript
// Using ethers.js or Hardhat console
const bioAssetNFT = await ethers.getContractAt("BioAssetNFT", "<BIOASSETNFT_ADDRESS>");
await bioAssetNFT.authorizeCompany("<SEQUENCING_COMPANY_ADDRESS>");
\`\`\`

Or use Etherscan:
1. Go to BioAssetNFT contract on Etherscan
2. Connect wallet (contract owner)
3. Execute `authorizeCompany` with company address

## Step 5: Start Backend Server

\`\`\`bash
cd backend

# Install dependencies
npm install

# Start server
npm start
\`\`\`

**Expected Output:**
\`\`\`
✅ Contracts initialized
🚀 ReCode Health Backend running on port 3001
📍 API endpoint: http://localhost:3001/api
\`\`\`

**Health Check:**
\`\`\`bash
curl http://localhost:3001/api/health
\`\`\`

## Step 6: Start Frontend

\`\`\`bash
cd frontend

# Install dependencies
npm install

# Start development server
npm run dev
\`\`\`

Visit: `http://localhost:3000`

## Step 7: Test the Platform

### Connect Wallet
1. Open `http://localhost:3000`
2. Click "Connect Wallet"
3. Approve MetaMask connection
4. Ensure you're on Sepolia network

### Upload Test Data (as Sequencing Company)

Use the backend API or create a script:

\`\`\`bash
curl -X POST http://localhost:3001/api/genomic-data/upload \\
  -H "Content-Type: application/json" \\
  -d '{
    "userAddress": "0xYourUserAddress",
    "genomicData": {
      "snps": ["rs123456", "rs789012"],
      "genotypes": ["AA", "GG"]
    },
    "selfNullifier": "unique-identifier-123",
    "metadata": {
      "age": "30-40",
      "ethnicity": "East Asian",
      "sex": "Female"
    }
  }'
\`\`\`

### Create Research Proposal

\`\`\`bash
curl -X POST http://localhost:3001/api/proposals/create \\
  -H "Content-Type: application/json" \\
  -d '{
    "description": "Study drug efficacy in East Asian women",
    "criteria": "1000 East Asian women, age 30-40",
    "snpTarget": "rs123456",
    "requiredParticipants": 1000
  }'
\`\`\`

## Production Deployment

### Contracts to Mainnet

1. Update `hardhat.config.js` with mainnet RPC
2. Ensure sufficient ETH for deployment
3. Deploy: `npm run deploy:mainnet`
4. Verify contracts immediately

### Backend to Cloud

**Using Railway/Render/Heroku:**

1. Set environment variables in dashboard
2. Connect GitHub repository
3. Deploy from `backend` directory
4. Update frontend `VITE_API_URL`

**Using Docker:**

\`\`\`dockerfile
# backend/Dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 3001
CMD ["npm", "start"]
\`\`\`

\`\`\`bash
docker build -t recode-health-backend .
docker run -p 3001:3001 --env-file .env recode-health-backend
\`\`\`

### Frontend to Vercel/Netlify

\`\`\`bash
cd frontend

# Build
npm run build

# Deploy to Vercel
vercel deploy

# Or Netlify
netlify deploy --prod
\`\`\`

## Monitoring & Maintenance

### Contract Events
Monitor events using Etherscan or The Graph

### Backend Logs
Use logging service (e.g., Datadog, LogRocket)

### User Analytics
Integrate Mixpanel or Google Analytics

## Troubleshooting

### Contract Deployment Fails
- Check ETH balance
- Verify network connectivity
- Ensure correct RPC URL

### Backend Can't Connect to Contracts
- Verify contract addresses in `deployments/sepolia.json`
- Check RPC URL
- Ensure private key has permissions

### Frontend Can't Connect to Wallet
- Ensure MetaMask installed
- Check network (should be Sepolia)
- Clear browser cache

### Data Upload Fails
- Verify sequencing company is authorized
- Check Walrus connectivity
- Ensure sufficient gas

## Security Checklist

- [ ] Private keys stored securely (env vars, not in code)
- [ ] Contracts verified on Etherscan
- [ ] Rate limiting on API endpoints
- [ ] CORS configured properly
- [ ] Input validation on all endpoints
- [ ] Regular dependency updates
- [ ] Audit smart contracts before mainnet

## Next Steps

1. Set up monitoring and alerting
2. Create admin dashboard
3. Implement comprehensive testing
4. Prepare mainnet deployment checklist
5. Setup CI/CD pipeline

For support, create an issue on GitHub or contact the team.
