# 🧬 ReCode Health

A decentralized platform for secure genomic data sharing and research, built on Ethereum, Sui, and Oasis.

## 🌟 Overview

ReCode Health enables individuals to securely share their genomic data with researchers while maintaining privacy and earning rewards. The platform uses:

- **Ethereum (Sepolia)**: Smart contracts for NFTs, tokens, and DAO governance
- **Sui Walrus**: Encrypted genomic data storage  
- **Oasis ROFL**: Trusted Execution Environment (TEE) for privacy-preserving computation

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────┐
│                  Frontend (React)                    │
│  • Wallet Connection  • Asset Management  • Voting   │
└──────────────────┬──────────────────────────────────┘
                   │
         ┌─────────┴──────────┐
         │                    │
┌────────▼────────┐  ┌────────▼────────┐
│   Ethereum      │  │   Backend API    │
│   (Sepolia)     │  │  • Walrus Client │
│ • BioToken      │  │  • ROFL Service  │
│ • BioAssetNFT   │  └─────────┬────────┘
│ • BioDAO        │             │
└─────────────────┘    ┌────────┴────────┐
                       │                 │
              ┌────────▼──────┐  ┌──────▼───────┐
              │  Sui Walrus   │  │ Oasis ROFL   │
              │   (Storage)   │  │ (TEE Compute)│
              └───────────────┘  └──────────────┘
```

## 📁 Project Structure

```
recode-health/
├── contracts/              # Ethereum smart contracts
│   ├── ethereum/          # Solidity contracts
│   ├── scripts/           # Deployment scripts
│   └── hardhat.config.js
├── backend/               # Node.js backend API
│   ├── server.js
│   ├── walrus-client.js
│   └── oasis-rofl-service.js
├── frontend/              # React frontend
│   └── src/
└── docs/                  # Documentation
```

## 🚀 Quick Start

### Prerequisites

- Node.js v18+
- MetaMask wallet
- Sepolia testnet ETH

### Installation & Setup

\`\`\`bash
# 1. Clone repository
git clone <your-repo-url>
cd recode-health

# 2. Install dependencies
cd contracts && npm install
cd ../backend && npm install  
cd ../frontend && npm install

# 3. Configure environment variables
cd ../contracts && cp .env.example .env
cd ../backend && cp .env.example .env
cd ../frontend && cp .env.example .env
# Edit .env files with your configuration

# 4. Deploy contracts
cd ../contracts
npm run deploy:sepolia

# 5. Start backend (terminal 1)
cd ../backend
npm start

# 6. Start frontend (terminal 2)
cd ../frontend
npm run dev
\`\`\`

Visit `http://localhost:3000`

## 📖 How It Works

### For Data Contributors

1. **Data Upload**: Sequencing company uploads genomic data
   - Encrypted storage on Sui Walrus
   - BioAssetNFT minted to wallet
   - 100 BIO tokens reward

2. **Consent Management**: Control data usage anytime

3. **Research Participation**: Join approved studies
   - Sign informed consent
   - Earn BIO tokens
   - Privacy protected by TEE

4. **DAO Governance**: Vote on proposals (voting power = BIO balance)

### For Researchers

1. Submit research proposal
2. DAO votes on approval (7-day period, 60% threshold)
3. Recruit eligible participants
4. Oasis ROFL processes data in TEE
5. Receive aggregated results only
6. Revenue distributed: 60% participants, 20% companies, 20% DAO

## 🔐 Security & Privacy

- Encrypted storage on Walrus
- TEE computation via Oasis ROFL
- On-chain data hashes only
- User consent control
- Zero-knowledge proofs ready

## 🧪 Testing

\`\`\`bash
# Test contracts
cd contracts && npx hardhat test

# Test backend
cd backend && npm test
\`\`\`

## 📝 Contract Addresses

After deployment, find addresses in `contracts/deployments/sepolia.json`

## 🛠️ API Endpoints

- `GET /api/health`
- `POST /api/genomic-data/upload`
- `GET /api/user/:address/assets`
- `POST /api/proposals/create`
- `GET /api/proposals/:proposalId`
- `POST /api/proposals/:proposalId/compute`

## 🔮 Roadmap

- Real Sui Seal integration
- Production ROFL endpoint
- IPFS metadata
- Mobile app
- NFT staking

## 📄 License

MIT License

---

Built with ❤️ for genomic research
