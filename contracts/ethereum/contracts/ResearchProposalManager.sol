// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title ResearchProposalManager
 * @dev Manages research proposals, approvals, and execution
 */
contract ResearchProposalManager is AccessControl {
    bytes32 public constant DAO_ROLE = keccak256("DAO_ROLE");
    bytes32 public constant ROFL_OPERATOR_ROLE = keccak256("ROFL_OPERATOR_ROLE");
    
    IERC20 public bioToken;
    address public daoTreasury;
    
    enum ProposalStatus {
        Pending,      // Submitted, awaiting review
        UnderReview,  // Being reviewed by DAO
        Approved,     // Approved by DAO
        Active,       // Participants signing consent
        Computing,    // In ROFL computation
        Completed,    // Computation completed
        Rejected,     // Rejected by DAO
        Cancelled     // Cancelled by proposer
    }
    
    struct ResearchCriteria {
        string ethnicity;     // Required ethnicity (empty = any)
        uint8 minAge;        // Minimum age group
        uint8 maxAge;        // Maximum age group
        uint8 sex;           // Required sex (255 = any)
        uint256 minSamples;  // Minimum number of samples needed
        string sequencingType; // Required sequencing type
    }
    
    struct Proposal {
        uint256 id;
        address proposer;
        string title;
        string description;
        string computationDescription; // What SNPs/calculations needed
        ResearchCriteria criteria;
        uint256 priceInBioToken;
        ProposalStatus status;
        uint256 submittedAt;
        uint256 approvedAt;
        uint256 completedAt;
        uint256 participantCount;
        string roflJobId; // Oasis ROFL job identifier
        string resultCid; // IPFS CID of computation result
    }
    
    uint256 private _nextProposalId;
    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => address[]) public proposalParticipants;
    mapping(uint256 => mapping(address => bool)) public hasParticipated;
    
    // Payment escrow
    mapping(uint256 => uint256) public escrowedPayments;
    
    event ProposalSubmitted(
        uint256 indexed proposalId,
        address indexed proposer,
        string title,
        uint256 priceInBioToken
    );
    
    event ProposalStatusChanged(
        uint256 indexed proposalId,
        ProposalStatus oldStatus,
        ProposalStatus newStatus
    );
    
    event ProposalPriced(uint256 indexed proposalId, uint256 priceInBioToken);
    event ParticipantAdded(uint256 indexed proposalId, address indexed participant);
    event ComputationStarted(uint256 indexed proposalId, string roflJobId);
    event ComputationCompleted(uint256 indexed proposalId, string resultCid);
    event PaymentDistributed(uint256 indexed proposalId, uint256 amount);
    
    constructor(address _bioToken, address _daoTreasury) {
        require(_bioToken != address(0), "Invalid BioToken address");
        require(_daoTreasury != address(0), "Invalid DAO treasury");
        
        bioToken = IERC20(_bioToken);
        daoTreasury = _daoTreasury;
        
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(DAO_ROLE, msg.sender);
    }
    
    /**
     * @dev Submit a research proposal
     */
    function submitProposal(
        string memory title,
        string memory description,
        string memory computationDescription,
        ResearchCriteria memory criteria
    ) external returns (uint256) {
        require(bytes(title).length > 0, "Title required");
        require(bytes(description).length > 0, "Description required");
        require(criteria.minSamples > 0, "Min samples must be > 0");
        
        uint256 proposalId = _nextProposalId++;
        
        Proposal storage proposal = proposals[proposalId];
        proposal.id = proposalId;
        proposal.proposer = msg.sender;
        proposal.title = title;
        proposal.description = description;
        proposal.computationDescription = computationDescription;
        proposal.criteria = criteria;
        proposal.status = ProposalStatus.Pending;
        proposal.submittedAt = block.timestamp;
        
        emit ProposalSubmitted(proposalId, msg.sender, title, 0);
        
        return proposalId;
    }
    
    /**
     * @dev Update proposal status (DAO only)
     */
    function updateProposalStatus(
        uint256 proposalId,
        ProposalStatus newStatus
    ) external onlyRole(DAO_ROLE) {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        
        ProposalStatus oldStatus = proposal.status;
        proposal.status = newStatus;
        
        if (newStatus == ProposalStatus.Approved) {
            proposal.approvedAt = block.timestamp;
        } else if (newStatus == ProposalStatus.Completed) {
            proposal.completedAt = block.timestamp;
        }
        
        emit ProposalStatusChanged(proposalId, oldStatus, newStatus);
    }
    
    /**
     * @dev Set price for proposal (DAO only)
     */
    function setPriceForProposal(
        uint256 proposalId,
        uint256 priceInBioToken
    ) external onlyRole(DAO_ROLE) {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        require(proposal.status == ProposalStatus.Pending || 
                proposal.status == ProposalStatus.UnderReview, "Invalid status");
        
        proposal.priceInBioToken = priceInBioToken;
        emit ProposalPriced(proposalId, priceInBioToken);
    }
    
    /**
     * @dev Approve proposal and lock payment (DAO only)
     */
    function approveProposal(uint256 proposalId) external onlyRole(DAO_ROLE) {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        require(proposal.status == ProposalStatus.UnderReview, "Invalid status");
        require(proposal.priceInBioToken > 0, "Price not set");
        
        // Transfer payment to escrow
        require(
            bioToken.transferFrom(proposal.proposer, address(this), proposal.priceInBioToken),
            "Payment transfer failed"
        );
        
        escrowedPayments[proposalId] = proposal.priceInBioToken;
        proposal.status = ProposalStatus.Approved;
        proposal.approvedAt = block.timestamp;
        
        emit ProposalStatusChanged(proposalId, ProposalStatus.UnderReview, ProposalStatus.Approved);
    }
    
    /**
     * @dev Add participant to proposal
     */
    function addParticipant(uint256 proposalId, address participant) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        require(
            proposal.status == ProposalStatus.Approved || 
            proposal.status == ProposalStatus.Active,
            "Invalid status"
        );
        require(!hasParticipated[proposalId][participant], "Already participating");
        
        proposalParticipants[proposalId].push(participant);
        hasParticipated[proposalId][participant] = true;
        proposal.participantCount++;
        
        if (proposal.status == ProposalStatus.Approved) {
            proposal.status = ProposalStatus.Active;
        }
        
        emit ParticipantAdded(proposalId, participant);
    }
    
    /**
     * @dev Start ROFL computation
     */
    function startComputation(
        uint256 proposalId,
        string memory roflJobId
    ) external onlyRole(ROFL_OPERATOR_ROLE) {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        require(proposal.status == ProposalStatus.Active, "Invalid status");
        require(
            proposal.participantCount >= proposal.criteria.minSamples,
            "Insufficient participants"
        );
        
        proposal.status = ProposalStatus.Computing;
        proposal.roflJobId = roflJobId;
        
        emit ComputationStarted(proposalId, roflJobId);
        emit ProposalStatusChanged(proposalId, ProposalStatus.Active, ProposalStatus.Computing);
    }
    
    /**
     * @dev Complete computation and store result
     */
    function completeComputation(
        uint256 proposalId,
        string memory resultCid
    ) external onlyRole(ROFL_OPERATOR_ROLE) {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        require(proposal.status == ProposalStatus.Computing, "Invalid status");
        
        proposal.status = ProposalStatus.Completed;
        proposal.resultCid = resultCid;
        proposal.completedAt = block.timestamp;
        
        emit ComputationCompleted(proposalId, resultCid);
        emit ProposalStatusChanged(proposalId, ProposalStatus.Computing, ProposalStatus.Completed);
        
        // Distribute payment
        _distributePayment(proposalId);
    }
    
    /**
     * @dev Distribute payment to participants
     */
    function _distributePayment(uint256 proposalId) private {
        uint256 totalPayment = escrowedPayments[proposalId];
        require(totalPayment > 0, "No payment to distribute");
        
        address[] memory participants = proposalParticipants[proposalId];
        uint256 participantCount = participants.length;
        require(participantCount > 0, "No participants");
        
        uint256 paymentPerParticipant = totalPayment / participantCount;
        
        for (uint256 i = 0; i < participantCount; i++) {
            bioToken.transfer(participants[i], paymentPerParticipant);
        }
        
        escrowedPayments[proposalId] = 0;
        emit PaymentDistributed(proposalId, totalPayment);
    }
    
    /**
     * @dev Get proposal details
     */
    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        return proposals[proposalId];
    }
    
    /**
     * @dev Get proposal participants
     */
    function getParticipants(uint256 proposalId) external view returns (address[] memory) {
        return proposalParticipants[proposalId];
    }
    
    /**
     * @dev Cancel proposal (proposer or admin)
     */
    function cancelProposal(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id == proposalId, "Proposal does not exist");
        require(
            msg.sender == proposal.proposer || hasRole(DEFAULT_ADMIN_ROLE, msg.sender),
            "Not authorized"
        );
        require(
            proposal.status != ProposalStatus.Computing &&
            proposal.status != ProposalStatus.Completed,
            "Cannot cancel"
        );
        
        ProposalStatus oldStatus = proposal.status;
        proposal.status = ProposalStatus.Cancelled;
        
        // Refund escrowed payment if any
        if (escrowedPayments[proposalId] > 0) {
            uint256 refundAmount = escrowedPayments[proposalId];
            escrowedPayments[proposalId] = 0;
            bioToken.transfer(proposal.proposer, refundAmount);
        }
        
        emit ProposalStatusChanged(proposalId, oldStatus, ProposalStatus.Cancelled);
    }
}
