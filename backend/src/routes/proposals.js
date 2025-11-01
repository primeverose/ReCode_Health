const express = require('express');
const router = express.Router();
const { ethers } = require('ethers');

const RESEARCH_PROPOSAL = process.env.RESEARCH_PROPOSAL_ADDRESS;
const BIO_DAO = process.env.BIO_DAO_ADDRESS;

const provider = new ethers.JsonRpcProvider(process.env.SEPOLIA_RPC_URL);
const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);

/**
 * POST /api/proposals/create
 * Create a new research proposal
 */
router.post('/create', async (req, res) => {
  try {
    const {
      title,
      description,
      researchGoal,
      requiredParticipants,
      budgetInBioToken,
      criteria,
    } = req.body;

    // Validate input
    if (!title || !requiredParticipants || !budgetInBioToken) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      wallet
    );

    const budget = ethers.parseEther(budgetInBioToken.toString());

    const tx = await researchProposal.createProposal(
      title,
      description,
      researchGoal,
      requiredParticipants,
      budget,
      criteria
    );

    const receipt = await tx.wait();

    // Extract proposal ID from events
    const event = receipt.logs.find(
      log => log.topics[0] === ethers.id('ProposalCreated(uint256,address,string,uint256,uint256,uint256)')
    );

    const proposalId = event ? parseInt(event.topics[1]) : null;

    res.json({
      success: true,
      proposalId,
      transactionHash: receipt.hash,
      message: 'Proposal created successfully',
    });
  } catch (error) {
    console.error('Create proposal error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * GET /api/proposals/:proposalId
 * Get proposal details
 */
router.get('/:proposalId', async (req, res) => {
  try {
    const { proposalId } = req.params;

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      provider
    );

    const proposal = await researchProposal.getProposal(proposalId);
    const criteria = await researchProposal.getProposalCriteria(proposalId);

    res.json({
      success: true,
      proposal: {
        proposalId: proposal.proposalId.toString(),
        researcher: proposal.researcher,
        title: proposal.title,
        description: proposal.description,
        researchGoal: proposal.researchGoal,
        requiredParticipants: proposal.requiredParticipants.toString(),
        currentParticipants: proposal.currentParticipants.toString(),
        budgetInBioToken: ethers.formatEther(proposal.budgetInBioToken),
        pricePerParticipant: ethers.formatEther(proposal.pricePerParticipant),
        status: getStatusName(proposal.status),
        createdAt: proposal.createdAt.toString(),
        approvedAt: proposal.approvedAt.toString(),
        completedAt: proposal.completedAt.toString(),
        criteriaHash: proposal.criteriaHash,
        oasisJobId: proposal.oasisJobId,
      },
      criteria: {
        ethnicity: criteria.ethnicity,
        gender: criteria.gender,
        minAge: criteria.minAge.toString(),
        maxAge: criteria.maxAge.toString(),
        requiredSNPs: criteria.requiredSNPs,
      },
    });
  } catch (error) {
    console.error('Get proposal error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * GET /api/proposals
 * Get all proposals
 */
router.get('/', async (req, res) => {
  try {
    const { status, limit = 50, offset = 0 } = req.query;

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      provider
    );

    const proposalCounter = await researchProposal.proposalCounter();
    const totalProposals = parseInt(proposalCounter);

    const proposals = [];
    const start = Math.max(0, offset);
    const end = Math.min(totalProposals, offset + parseInt(limit));

    for (let i = start; i < end; i++) {
      const proposal = await researchProposal.getProposal(i);
      
      // Filter by status if specified
      if (status && getStatusName(proposal.status) !== status) {
        continue;
      }

      proposals.push({
        proposalId: proposal.proposalId.toString(),
        researcher: proposal.researcher,
        title: proposal.title,
        requiredParticipants: proposal.requiredParticipants.toString(),
        currentParticipants: proposal.currentParticipants.toString(),
        budgetInBioToken: ethers.formatEther(proposal.budgetInBioToken),
        status: getStatusName(proposal.status),
        createdAt: proposal.createdAt.toString(),
      });
    }

    res.json({
      success: true,
      proposals,
      total: totalProposals,
      limit: parseInt(limit),
      offset: parseInt(offset),
    });
  } catch (error) {
    console.error('Get proposals error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /api/proposals/:proposalId/join
 * Join a research proposal
 */
router.post('/:proposalId/join', async (req, res) => {
  try {
    const { proposalId } = req.params;
    const { userAddress, selfNullifier } = req.body;

    if (!userAddress || !selfNullifier) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      wallet
    );

    const tx = await researchProposal.joinProposal(proposalId, selfNullifier);
    const receipt = await tx.wait();

    res.json({
      success: true,
      transactionHash: receipt.hash,
      message: 'Joined proposal successfully',
    });
  } catch (error) {
    console.error('Join proposal error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /api/proposals/:proposalId/withdraw-consent
 * Withdraw consent from a proposal
 */
router.post('/:proposalId/withdraw-consent', async (req, res) => {
  try {
    const { proposalId } = req.params;
    const { userAddress } = req.body;

    if (!userAddress) {
      return res.status(400).json({ error: 'Missing user address' });
    }

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      wallet
    );

    const tx = await researchProposal.withdrawConsent(proposalId);
    const receipt = await tx.wait();

    res.json({
      success: true,
      transactionHash: receipt.hash,
      message: 'Consent withdrawn successfully',
    });
  } catch (error) {
    console.error('Withdraw consent error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /api/proposals/:proposalId/approve
 * Approve a proposal (DAO action)
 */
router.post('/:proposalId/approve', async (req, res) => {
  try {
    const { proposalId } = req.params;

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      wallet
    );

    const tx = await researchProposal.approveProposal(proposalId);
    const receipt = await tx.wait();

    res.json({
      success: true,
      transactionHash: receipt.hash,
      message: 'Proposal approved successfully',
    });
  } catch (error) {
    console.error('Approve proposal error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /api/proposals/:proposalId/reject
 * Reject a proposal (DAO action)
 */
router.post('/:proposalId/reject', async (req, res) => {
  try {
    const { proposalId } = req.params;

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      wallet
    );

    const tx = await researchProposal.rejectProposal(proposalId);
    const receipt = await tx.wait();

    res.json({
      success: true,
      transactionHash: receipt.hash,
      message: 'Proposal rejected successfully',
    });
  } catch (error) {
    console.error('Reject proposal error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * GET /api/proposals/:proposalId/participants
 * Get proposal participants
 */
router.get('/:proposalId/participants', async (req, res) => {
  try {
    const { proposalId } = req.params;

    const researchProposal = new ethers.Contract(
      RESEARCH_PROPOSAL,
      require('../contracts/ResearchProposal.json'),
      provider
    );

    const participants = await researchProposal.getProposalParticipants(proposalId);

    res.json({
      success: true,
      participants,
      count: participants.length,
    });
  } catch (error) {
    console.error('Get participants error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * Helper: Convert status enum to string
 */
function getStatusName(status) {
  const statuses = [
    'Pending',
    'Approved',
    'Active',
    'Computing',
    'Completed',
    'Rejected',
    'Cancelled',
  ];
  return statuses[status] || 'Unknown';
}

module.exports = router;
