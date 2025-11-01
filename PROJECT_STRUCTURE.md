# ReCode Health - Complete Project Structure

## 📁 Project Organization

```
recode-health/
├── README.md                           # Main project overview
├── QUICKSTART.md                       # Quick start guide
├── LICENSE                             # MIT License
├── .gitignore                          # Git ignore rules
│
├── contracts/                          # Smart Contracts
│   └── ethereum/
│       ├── contracts/                  # Solidity contracts
│       │   ├── GenomicDataRegistry.sol # Data registration
│       │   ├── BioAssetNFT.sol        # NFT ownership proof
│       │   ├── BioToken.sol           # Governance token
│       │   ├── BioDAO.sol             # DAO governance
│       │   └── ResearchProposal.sol   # Proposal management
│       ├── scripts/
│       │   ├── deploy.js              # Deployment script
│       │   └── verify.js              # Verification script
│       ├── test/                       # Contract tests
│       ├── hardhat.config.js          # Hardhat configuration
│       ├── package.json               # NPM dependencies
│       └── .env.example               # Environment template
│
├── frontend/                           # React Frontend
│   ├── src/
│   │   ├── components/                # React components
│   │   │   ├── ConnectWallet.js
│   │   │   ├── UploadData.js
│   │   │   ├── ProposalList.js
│   │   │   ├── ProposalDetail.js
│   │   │   ├── MyAssets.js
│   │   │   └── Dashboard.js
│   │   ├── pages/                     # Page components
│   │   │   ├── Home.js
│   │   │   ├── Upload.js
│   │   │   ├── Proposals.js
│   │   │   ├── MyData.js
│   │   │   └── About.js
│   │   ├── services/                  # Service layers
│   │   │   ├── web3Service.js        # Ethereum interaction
│   │   │   ├── suiWalrusService.js   # Sui/Walrus integration
│   │   │   └── apiService.js         # Backend API calls
│   │   ├── utils/                     # Utility functions
│   │   ├── App.js                     # Main app component
│   │   └── index.js                   # Entry point
│   ├── public/
│   ├── package.json
│   └── .env.example
│
├── backend/                            # Express Backend
│   ├── src/
│   │   ├── routes/                    # API routes
│   │   │   ├── genomicData.js        # Data upload/management
│   │   │   ├── proposals.js          # Proposal endpoints
│   │   │   ├── users.js              # User management
│   │   │   └── computation.js        # Computation triggers
│   │   ├── services/                  # Business logic
│   │   │   ├── blockchainService.js
│   │   │   ├── walrusService.js
│   │   │   └── oasisService.js
│   │   ├── utils/                     # Helper functions
│   │   ├── middleware/                # Express middleware
│   │   └── server.js                  # Express server
│   ├── config/
│   ├── package.json
│   └── .env.example
│
├── oasis/                              # Oasis ROFL
│   ├── src/
│   │   ├── rofl_computation.py       # TEE computation logic
│   │   ├── snp_calculator.py         # SNP analysis
│   │   └── reward_distributor.py     # Token distribution
│   ├── config/
│   ├── tests/
│   └── requirements.txt
│
├── sui/                                # Sui Integration
│   ├── sources/                       # Move contracts (if any)
│   ├── tests/
│   └── Move.toml
│
└── docs/                              # Documentation
    ├── ARCHITECTURE.md                # System architecture
    ├── DEPLOYMENT.md                  # Deployment guide
    ├── TESTING.md                     # Testing guide
    ├── API.md                         # API documentation
    └── SECURITY.md                    # Security considerations
```

## 🔗 Component Interactions

### Data Upload Flow
```
User/Sequencing Company
    ↓ (Genomic Data)
Frontend UI
    ↓ (API Call)
Backend Server
    ↓ (Encrypt)
Sui Seal Encryption
    ↓ (Upload)
Walrus Storage ← (Storage ID)
    ↓
Backend Server
    ↓ (Register)
GenomicDataRegistry Smart Contract
    ↓ (Mint NFT)
BioAssetNFT Smart Contract
    ↓ (Distribute Tokens)
BioToken Smart Contract
    ↓ (Rewards)
User Wallet (ImToken/MetaMask)
```

### Research Proposal Flow
```
Researcher
    ↓ (Create Proposal)
ResearchProposal Contract
    ↓ (Submit for Approval)
BioDAO
    ↓ (DAO Members Vote)
BioToken Holders
    ↓ (If Approved)
ResearchProposal Contract (Active)
    ↓ (Users Consent)
Participants Join
    ↓ (Trigger Computation)
Oasis ROFL TEE
    ↓ (Retrieve Encrypted Data)
Walrus Storage
    ↓ (Decrypt in TEE)
Sui Seal Decryption
    ↓ (Compute Results)
SNP Calculation
    ↓ (Return Results)
Researcher
    ↓ (Distribute Rewards)
All Participants
```

## 🛠️ Technology Stack Summary

### Blockchain Layer
- **Ethereum Sepolia**: Main smart contract platform
  - GenomicDataRegistry: Data ownership registry
  - BioAssetNFT: ERC-721 ownership tokens
  - BioToken: ERC-20 governance/reward token
  - BioDAO: OpenZeppelin Governor-based DAO
  - ResearchProposal: Proposal lifecycle management

### Storage & Privacy Layer
- **Sui Network**: Blockchain integration
- **Sui Seal**: Data encryption
- **Walrus**: Decentralized storage
- **Oasis ROFL**: Trusted Execution Environment (TEE) for computation

### Application Layer
- **Frontend**: React + ethers.js + Sui SDK
- **Backend**: Node.js + Express
- **Database**: Optional MongoDB for metadata

### Development Tools
- **Hardhat**: Ethereum development environment
- **OpenZeppelin**: Secure smart contract library
- **Web3.js/Ethers.js**: Blockchain interaction
- **Python**: Oasis ROFL computation scripts

## 📋 Prerequisites Checklist

Before starting development, ensure you have:

- [ ] Node.js v18+ installed
- [ ] Python 3.9+ installed
- [ ] Git installed
- [ ] MetaMask browser extension
- [ ] Sepolia testnet ETH ([Faucet](https://sepoliafaucet.com/))
- [ ] Basic understanding of:
  - [ ] Solidity
  - [ ] React
  - [ ] Node.js/Express
  - [ ] Blockchain concepts

## 🚀 Deployment Checklist

### Local Development
- [ ] Clone repository
- [ ] Install all dependencies
- [ ] Configure environment variables
- [ ] Deploy contracts to local Hardhat network
- [ ] Start backend server
- [ ] Start frontend application
- [ ] Test basic workflows

### Sepolia Testnet
- [ ] Get Sepolia testnet ETH
- [ ] Configure Sepolia RPC in .env
- [ ] Deploy all smart contracts
- [ ] Verify contracts on Etherscan
- [ ] Update frontend/backend with contract addresses
- [ ] Setup Sui testnet integration
- [ ] Configure Walrus storage
- [ ] Test end-to-end workflows
- [ ] Add sequencing companies
- [ ] Create test proposals

### Production (Future)
- [ ] Complete security audit
- [ ] Deploy to Ethereum mainnet
- [ ] Setup production Sui integration
- [ ] Configure production Walrus
- [ ] Setup monitoring and alerts
- [ ] Configure CDN and SSL
- [ ] Setup backup systems
- [ ] Prepare incident response
- [ ] Launch marketing campaign

## 📊 Smart Contract Addresses (Template)

After deployment, fill in your contract addresses:

### Sepolia Testnet
```
GenomicDataRegistry: 0x...
BioAssetNFT:         0x...
BioToken:            0x...
BioDAO:              0x...
TimelockController:  0x...
ResearchProposal:    0x...
```

## 🔑 Key Features Implemented

### ✅ Core Features
- [x] Genomic data registration on blockchain
- [x] Encrypted storage in Walrus
- [x] BioAsset NFT minting
- [x] BioToken distribution
- [x] DAO governance system
- [x] Research proposal creation
- [x] Selective disclosure
- [x] Consent management
- [x] Privacy-preserving computation (ROFL)
- [x] Reward distribution

### 🔄 In Progress / Future Features
- [ ] Mobile app (React Native)
- [ ] Enhanced privacy features
- [ ] Cross-chain bridging
- [ ] Advanced analytics dashboard
- [ ] Research marketplace
- [ ] Data quality verification
- [ ] Reputation system
- [ ] Insurance mechanisms

## 📈 Performance Metrics

### Expected Gas Costs (Sepolia)
- Register Genomic Data: ~200,000 gas
- Mint BioAsset NFT: ~150,000 gas
- Create Proposal: ~300,000 gas
- Join Proposal: ~100,000 gas
- Distribute Rewards: ~150,000 gas

### Target Performance
- API Response Time: <500ms
- Contract Deployment: <5 minutes
- Data Upload: <10 seconds
- Computation Time: <2 minutes (per 1000 samples)

## 🔒 Security Considerations

### Smart Contract Security
- All contracts use OpenZeppelin libraries
- Access control via roles (RBAC)
- Reentrancy guards on sensitive functions
- Pausable contracts for emergencies
- Timelock for governance actions

### Data Privacy
- Encryption at rest (Sui Seal)
- Encryption in transit (HTTPS)
- TEE for computation (Oasis ROFL)
- No raw data exposure
- Consent-based access

### Application Security
- Environment variables for secrets
- Rate limiting on API
- Input validation
- SQL injection prevention
- XSS protection

## 📞 Support & Resources

### Documentation
- Main README: Project overview
- QUICKSTART: Get started quickly
- DEPLOYMENT: Full deployment guide
- TESTING: Testing procedures
- API: API reference

### Community
- GitHub Issues: Bug reports and features
- Discord: Community discussion (coming soon)
- Documentation: Detailed guides

### Development Resources
- Ethereum Docs: https://ethereum.org/developers
- OpenZeppelin: https://docs.openzeppelin.com/
- Hardhat: https://hardhat.org/
- Sui Docs: https://docs.sui.io/
- Oasis Docs: https://docs.oasis.io/

## 🎯 Project Goals

### Mission
Enable secure, privacy-preserving genomic data sharing for research while ensuring:
- Data ownership by individuals
- Fair compensation for data providers
- Privacy protection through TEE
- Democratic governance via DAO
- Transparent and auditable processes

### Vision
Build the leading decentralized platform for genomic data research that:
- Accelerates medical research
- Protects individual privacy
- Rewards data contributors fairly
- Enables global collaboration
- Advances personalized medicine

## 📜 License

MIT License - See LICENSE file for details

## 🙏 Acknowledgments

Built with:
- OpenZeppelin Contracts
- Hardhat Framework
- Sui Foundation
- Oasis Protocol
- React Community

---

**Ready to build the future of genomic research! 🧬🔬⛓️**

For questions or support, open an issue on GitHub or reach out to the team.
