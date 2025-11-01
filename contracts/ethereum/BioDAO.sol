// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

interface IBioToken {
    function balanceOf(address account) external view returns (uint256);
    function mint(address to, uint256 amount, string memory reason) external;
}

/**
 * @title BioDAO
 * @dev DAO for governing research proposals
 * Voting power based on BioToken holdings
 */
contract BioDAO is Ownable {
    
    IBioToken public bioToken;
    
    enum ProposalStatus { Pending, Approved, Rejected, Completed, Cancelled }
    
    struct ResearchProposal {
        uint256 proposalId;
        address researcher;
        string description;
        string criteria;            // e.g., "1000 East Asian women, age 30-40"
        string snpTarget;           // Specific SNP to analyze
        uint256 priceInBioToken;    // Price set by DAO
        uint256 votesFor;
        uint256 votesAgainst;
        uint256 votingDeadline;
        ProposalStatus status;
        uint256 createdAt;
        uint256 participantCount;   // Number of participants joined
        uint256 requiredParticipants; // Minimum participants needed
    }
    
    struct Vote {
        bool hasVoted;
        bool support;
        uint256 votingPower;
    }
    
    // Proposals
    mapping(uint256 => ResearchProposal) public proposals;
    uint256 public proposalCount;
    
    // Votes: proposalId => voter => Vote
    mapping(uint256 => mapping(address => Vote)) public votes;
    
    // Participant consent: proposalId => tokenId => bool
    mapping(uint256 => mapping(uint256 => bool)) public participantConsent;
    
    // Proposal participants: proposalId => array of tokenIds
    mapping(uint256 => uint256[]) public proposalParticipants;
    
    // Configuration
    uint256 public votingPeriod = 7 days;
    uint256 public quorumPercentage = 20; // 20% of total token supply must vote
    uint256 public approvalThreshold = 60; // 60% approval needed
    
    // Revenue sharing percentages (out of 100)
    uint256 public participantShare = 60;  // 60% to participants
    uint256 public sequencingCompanyShare = 20; // 20% to sequencing companies
    uint256 public daoShare = 20; // 20% to DAO treasury
    
    address public daoTreasury;
    
    // Events
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed researcher,
        string description,
        uint256 price
    );
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        bool support,
        uint256 votingPower
    );
    event ProposalStatusChanged(uint256 indexed proposalId, ProposalStatus status);
    event ParticipantJoined(uint256 indexed proposalId, uint256 tokenId);
    event RevenueDistributed(
        uint256 indexed proposalId,
        uint256 totalAmount,
        uint256 participantAmount,
        uint256 companyAmount,
        uint256 daoAmount
    );
    
    constructor(address _bioTokenAddress, address _daoTreasury) Ownable(msg.sender) {
        bioToken = IBioToken(_bioTokenAddress);
        daoTreasury = _daoTreasury;
    }
    
    /**
     * @dev Create a research proposal
     */
    function createProposal(
        string memory description,
        string memory criteria,
        string memory snpTarget,
        uint256 requiredParticipants
    ) external returns (uint256) {
        uint256 proposalId = proposalCount++;
        
        proposals[proposalId] = ResearchProposal({
            proposalId: proposalId,
            researcher: msg.sender,
            description: description,
            criteria: criteria,
            snpTarget: snpTarget,
            priceInBioToken: 0, // To be set by DAO
            votesFor: 0,
            votesAgainst: 0,
            votingDeadline: block.timestamp + votingPeriod,
            status: ProposalStatus.Pending,
            createdAt: block.timestamp,
            participantCount: 0,
            requiredParticipants: requiredParticipants
        });
        
        emit ProposalCreated(proposalId, msg.sender, description, 0);
        
        return proposalId;
    }
    
    /**
     * @dev Set price for a proposal (DAO governance)
     */
    function setProposalPrice(uint256 proposalId, uint256 price) external onlyOwner {
        require(proposals[proposalId].status == ProposalStatus.Pending, "Invalid status");
        proposals[proposalId].priceInBioToken = price;
    }
    
    /**
     * @dev Vote on a proposal
     * Voting power = BioToken balance
     */
    function vote(uint256 proposalId, bool support) external {
        ResearchProposal storage proposal = proposals[proposalId];
        require(proposal.status == ProposalStatus.Pending, "Proposal not active");
        require(block.timestamp < proposal.votingDeadline, "Voting period ended");
        require(!votes[proposalId][msg.sender].hasVoted, "Already voted");
        
        uint256 votingPower = bioToken.balanceOf(msg.sender);
        require(votingPower > 0, "No voting power");
        
        votes[proposalId][msg.sender] = Vote({
            hasVoted: true,
            support: support,
            votingPower: votingPower
        });
        
        if (support) {
            proposal.votesFor += votingPower;
        } else {
            proposal.votesAgainst += votingPower;
        }
        
        emit VoteCast(proposalId, msg.sender, support, votingPower);
    }
    
    /**
     * @dev Finalize voting and update proposal status
     */
    function finalizeProposal(uint256 proposalId) external {
        ResearchProposal storage proposal = proposals[proposalId];
        require(proposal.status == ProposalStatus.Pending, "Proposal not pending");
        require(block.timestamp >= proposal.votingDeadline, "Voting still active");
        
        uint256 totalVotes = proposal.votesFor + proposal.votesAgainst;
        
        // Check quorum and approval
        if (totalVotes > 0) {
            uint256 approvalRate = (proposal.votesFor * 100) / totalVotes;
            
            if (approvalRate >= approvalThreshold) {
                proposal.status = ProposalStatus.Approved;
            } else {
                proposal.status = ProposalStatus.Rejected;
            }
        } else {
            proposal.status = ProposalStatus.Rejected;
        }
        
        emit ProposalStatusChanged(proposalId, proposal.status);
    }
    
    /**
     * @dev Join a research project as participant
     */
    function joinResearchProject(uint256 proposalId, uint256 tokenId) external {
        ResearchProposal storage proposal = proposals[proposalId];
        require(proposal.status == ProposalStatus.Approved, "Proposal not approved");
        require(!participantConsent[proposalId][tokenId], "Already joined");
        
        participantConsent[proposalId][tokenId] = true;
        proposalParticipants[proposalId].push(tokenId);
        proposal.participantCount++;
        
        emit ParticipantJoined(proposalId, tokenId);
    }
    
    /**
     * @dev Distribute revenue after research completion
     * Called by authorized oracle/backend after Oasis ROFL computation
     */
    function distributeRevenue(
        uint256 proposalId,
        address[] memory participants,
        address[] memory sequencingCompanies
    ) external onlyOwner {
        ResearchProposal storage proposal = proposals[proposalId];
        require(proposal.status == ProposalStatus.Approved, "Proposal not approved");
        
        uint256 totalRevenue = proposal.priceInBioToken;
        
        uint256 participantPool = (totalRevenue * participantShare) / 100;
        uint256 companyPool = (totalRevenue * sequencingCompanyShare) / 100;
        uint256 daoPool = (totalRevenue * daoShare) / 100;
        
        // Distribute to participants
        if (participants.length > 0) {
            uint256 perParticipant = participantPool / participants.length;
            for (uint256 i = 0; i < participants.length; i++) {
                bioToken.mint(participants[i], perParticipant, "Research participation reward");
            }
        }
        
        // Distribute to sequencing companies
        if (sequencingCompanies.length > 0) {
            uint256 perCompany = companyPool / sequencingCompanies.length;
            for (uint256 i = 0; i < sequencingCompanies.length; i++) {
                bioToken.mint(sequencingCompanies[i], perCompany, "Sequencing company share");
            }
        }
        
        // Treasury share
        bioToken.mint(daoTreasury, daoPool, "DAO treasury share");
        
        proposal.status = ProposalStatus.Completed;
        
        emit RevenueDistributed(proposalId, totalRevenue, participantPool, companyPool, daoPool);
        emit ProposalStatusChanged(proposalId, ProposalStatus.Completed);
    }
    
    /**
     * @dev Get proposal participants
     */
    function getProposalParticipants(uint256 proposalId) external view returns (uint256[] memory) {
        return proposalParticipants[proposalId];
    }
    
    /**
     * @dev Update revenue sharing configuration
     */
    function updateRevenueSharing(
        uint256 _participantShare,
        uint256 _sequencingCompanyShare,
        uint256 _daoShare
    ) external onlyOwner {
        require(_participantShare + _sequencingCompanyShare + _daoShare == 100, "Must sum to 100");
        participantShare = _participantShare;
        sequencingCompanyShare = _sequencingCompanyShare;
        daoShare = _daoShare;
    }
    
    /**
     * @dev Update DAO treasury address
     */
    function updateTreasury(address newTreasury) external onlyOwner {
        require(newTreasury != address(0), "Invalid treasury address");
        daoTreasury = newTreasury;
    }
}
