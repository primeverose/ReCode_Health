# ReCode Health - Testing Guide

## Testing Overview

This guide covers testing for all components of the ReCode Health platform.

## Smart Contract Tests

### Setup
```bash
cd contracts/ethereum
npm install
```

### Run Tests
```bash
# Run all tests
npm test

# Run specific test file
npx hardhat test test/GenomicDataRegistry.test.js

# Run with gas reporting
REPORT_GAS=true npm test

# Run with coverage
npm run coverage
```

### Test Structure

Tests are organized in `contracts/ethereum/test/`:
- `GenomicDataRegistry.test.js` - Data registration tests
- `BioAssetNFT.test.js` - NFT minting and staking tests
- `BioToken.test.js` - Token distribution and voting tests
- `BioDAO.test.js` - Governance tests
- `ResearchProposal.test.js` - Proposal lifecycle tests

### Sample Test: GenomicDataRegistry

```javascript
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("GenomicDataRegistry", function () {
  let genomicDataRegistry;
  let owner, sequencingCompany, user;

  beforeEach(async function () {
    [owner, sequencingCompany, user] = await ethers.getSigners();

    const GenomicDataRegistry = await ethers.getContractFactory("GenomicDataRegistry");
    genomicDataRegistry = await GenomicDataRegistry.deploy();
    await genomicDataRegistry.waitForDeployment();

    // Grant sequencing company role
    const SEQUENCING_COMPANY_ROLE = await genomicDataRegistry.SEQUENCING_COMPANY_ROLE();
    await genomicDataRegistry.grantRole(SEQUENCING_COMPANY_ROLE, sequencingCompany.address);
  });

  it("Should register genomic data", async function () {
    const dataHash = ethers.keccak256(ethers.toUtf8Bytes("test_data"));
    const selfNullifier = ethers.keccak256(ethers.toUtf8Bytes("nullifier"));
    const walrusId = "walrus_test_id";

    await genomicDataRegistry.connect(sequencingCompany).registerGenomicData(
      dataHash,
      selfNullifier,
      user.address,
      walrusId
    );

    const record = await genomicDataRegistry.getGenomicData(dataHash);
    expect(record.owner).to.equal(user.address);
    expect(record.isActive).to.equal(true);
  });

  it("Should deactivate genomic data", async function () {
    const dataHash = ethers.keccak256(ethers.toUtf8Bytes("test_data"));
    const selfNullifier = ethers.keccak256(ethers.toUtf8Bytes("nullifier"));

    await genomicDataRegistry.connect(sequencingCompany).registerGenomicData(
      dataHash,
      selfNullifier,
      user.address,
      "walrus_id"
    );

    await genomicDataRegistry.connect(user).deactivateGenomicData(dataHash);

    const record = await genomicDataRegistry.getGenomicData(dataHash);
    expect(record.isActive).to.equal(false);
  });
});
```

## Integration Tests

### Backend API Tests

```bash
cd backend
npm test
```

### Sample Integration Test

```javascript
const request = require('supertest');
const app = require('../src/server');

describe('Genomic Data API', () => {
  it('should upload genomic data', async () => {
    const response = await request(app)
      .post('/api/genomic-data/upload')
      .send({
        genomicData: { snps: { rs1234: 'AG' } },
        userAddress: '0x1234567890123456789012345678901234567890',
        selfNullifier: '0xabcdef...',
        metadata: { ethnicity: 'East Asian' }
      });

    expect(response.status).toBe(200);
    expect(response.body.success).toBe(true);
    expect(response.body.dataHash).toBeDefined();
  });

  it('should get user genomic data', async () => {
    const userAddress = '0x1234567890123456789012345678901234567890';
    const response = await request(app)
      .get(`/api/genomic-data/user/${userAddress}`);

    expect(response.status).toBe(200);
    expect(response.body.success).toBe(true);
    expect(response.body.records).toBeInstanceOf(Array);
  });
});
```

## Frontend Tests

```bash
cd frontend
npm test
```

### Component Tests

```javascript
import { render, screen, fireEvent } from '@testing-library/react';
import { UploadDataForm } from './components/UploadDataForm';

test('renders upload form', () => {
  render(<UploadDataForm />);
  const uploadButton = screen.getByText(/Upload Genomic Data/i);
  expect(uploadButton).toBeInTheDocument();
});

test('handles file upload', async () => {
  render(<UploadDataForm />);
  const fileInput = screen.getByLabelText(/Select File/i);
  const file = new File(['test'], 'test.vcf', { type: 'text/plain' });
  
  fireEvent.change(fileInput, { target: { files: [file] } });
  
  expect(fileInput.files[0]).toBe(file);
});
```

## End-to-End Tests

### Playwright E2E Tests

```bash
cd frontend
npm run test:e2e
```

### Sample E2E Test

```javascript
const { test, expect } = require('@playwright/test');

test('complete data upload workflow', async ({ page }) => {
  // Connect wallet
  await page.goto('http://localhost:3000');
  await page.click('text=Connect Wallet');
  
  // Upload data
  await page.click('text=Upload Data');
  await page.setInputFiles('input[type="file"]', 'test-data.vcf');
  await page.fill('input[name="ethnicity"]', 'East Asian');
  await page.click('button:has-text("Submit")');
  
  // Wait for success
  await expect(page.locator('.success-message')).toBeVisible();
  
  // Verify NFT minted
  await page.click('text=My Assets');
  await expect(page.locator('.nft-card')).toBeVisible();
});

test('join research proposal', async ({ page }) => {
  await page.goto('http://localhost:3000');
  await page.click('text=Connect Wallet');
  
  await page.click('text=Research Proposals');
  await page.click('.proposal-card:first-child');
  await page.click('button:has-text("Join Proposal")');
  
  // Sign consent
  await page.click('input[type="checkbox"]');
  await page.click('button:has-text("Sign Consent")');
  
  await expect(page.locator('.success-message')).toBeVisible();
});
```

## Oasis ROFL Tests

```bash
cd oasis
python -m pytest tests/
```

### Sample Python Test

```python
import pytest
from src.rofl_computation import OasisROFLComputation, ComputationJob

@pytest.fixture
def rofl():
    return OasisROFLComputation(
        runtime_id="test_runtime",
        tee_endpoint="https://test.oasis.io"
    )

def test_snp_calculation(rofl):
    genomic_data_list = [
        {
            'snps': {
                'rs1234': {'has_variant': True},
                'rs5678': {'has_variant': False}
            }
        },
        {
            'snps': {
                'rs1234': {'has_variant': True},
                'rs5678': {'has_variant': True}
            }
        }
    ]
    
    frequencies = rofl.calculate_snp_frequency(
        genomic_data_list,
        ['rs1234', 'rs5678']
    )
    
    assert frequencies['rs1234'] == 1.0  # 2/2
    assert frequencies['rs5678'] == 0.5  # 1/2

def test_participant_filtering(rofl):
    genomic_data_list = [
        {'metadata': {'ethnicity': 'East Asian', 'age': 35}},
        {'metadata': {'ethnicity': 'European', 'age': 35}},
        {'metadata': {'ethnicity': 'East Asian', 'age': 25}}
    ]
    
    criteria = {
        'ethnicity': 'East Asian',
        'minAge': 30,
        'maxAge': 40
    }
    
    filtered = rofl.filter_participants_by_criteria(
        genomic_data_list,
        criteria
    )
    
    assert len(filtered) == 1
    assert filtered[0]['metadata']['ethnicity'] == 'East Asian'
    assert filtered[0]['metadata']['age'] == 35
```

## Performance Tests

### Load Testing with Artillery

```bash
npm install -g artillery

# Run load test
artillery run load-test.yml
```

### load-test.yml

```yaml
config:
  target: 'http://localhost:3000'
  phases:
    - duration: 60
      arrivalRate: 10
      name: "Warm up"
    - duration: 120
      arrivalRate: 50
      name: "Sustained load"
  
scenarios:
  - name: "Get proposals"
    flow:
      - get:
          url: "/api/proposals"
      - get:
          url: "/api/proposals/{{ $randomNumber(1, 100) }}"

  - name: "Get user data"
    flow:
      - get:
          url: "/api/genomic-data/user/0x1234567890123456789012345678901234567890"
```

## Security Tests

### Slither Static Analysis

```bash
cd contracts/ethereum
npm install -g slither-analyzer
slither . --config-file slither.config.json
```

### Mythril Security Analysis

```bash
myth analyze contracts/GenomicDataRegistry.sol --solv 0.8.20
```

## Gas Optimization Tests

```bash
cd contracts/ethereum
REPORT_GAS=true npm test
```

Review gas report to optimize contract functions.

## Manual Testing Checklist

### Smart Contracts
- [ ] Deploy all contracts successfully
- [ ] Grant roles correctly (sequencing company, DAO, admin)
- [ ] Register genomic data
- [ ] Mint BioAsset NFT
- [ ] Distribute BioTokens
- [ ] Create research proposal
- [ ] Approve proposal via DAO
- [ ] Join proposal as participant
- [ ] Withdraw consent
- [ ] Complete computation
- [ ] Distribute rewards

### Frontend
- [ ] Connect MetaMask wallet
- [ ] Switch to Sepolia network
- [ ] View BioToken balance
- [ ] View BioAsset NFTs
- [ ] Upload genomic data (sequencing company)
- [ ] Create research proposal (researcher)
- [ ] Browse proposals
- [ ] Join proposal (participant)
- [ ] View participation status
- [ ] Withdraw consent
- [ ] Stake/unstake NFT

### Backend
- [ ] API health check responds
- [ ] Upload genomic data endpoint
- [ ] Create proposal endpoint
- [ ] Get proposals endpoint
- [ ] Join proposal endpoint
- [ ] Withdraw consent endpoint
- [ ] All endpoints return proper errors
- [ ] Rate limiting works
- [ ] CORS configured correctly

### Integration
- [ ] Data uploaded to Walrus successfully
- [ ] Data encrypted with Sui Seal
- [ ] NFT visible in ImToken wallet
- [ ] Oasis ROFL computation executes
- [ ] Rewards distributed correctly
- [ ] Events emitted properly
- [ ] Off-chain data syncs with on-chain

## Continuous Integration

### GitHub Actions Workflow

```yaml
name: CI

on: [push, pull_request]

jobs:
  test-contracts:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: actions/setup-node@v3
      - name: Install dependencies
        run: cd contracts/ethereum && npm install
      - name: Run tests
        run: cd contracts/ethereum && npm test
      - name: Run coverage
        run: cd contracts/ethereum && npm run coverage

  test-backend:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: actions/setup-node@v3
      - name: Install dependencies
        run: cd backend && npm install
      - name: Run tests
        run: cd backend && npm test

  test-frontend:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: actions/setup-node@v3
      - name: Install dependencies
        run: cd frontend && npm install
      - name: Run tests
        run: cd frontend && npm test
```

## Test Coverage Goals

- Smart Contracts: >90%
- Backend API: >85%
- Frontend Components: >80%
- Integration Tests: All critical paths
- E2E Tests: All user workflows

## Reporting Issues

When reporting test failures:
1. Include full error messages
2. Provide steps to reproduce
3. Include environment details
4. Attach relevant logs
5. Link to failing transaction (if on-chain)

## Resources

- Hardhat Documentation: https://hardhat.org/
- Ethers.js Documentation: https://docs.ethers.org/
- React Testing Library: https://testing-library.com/
- Playwright: https://playwright.dev/
- pytest: https://pytest.org/
