// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title DataRegistry
 * @dev Links hashed genomic data to self-nullifiers and manages consent
 * Ensures the relationship between genomic data and individuals
 */
contract DataRegistry is AccessControl {
    bytes32 public constant SEQUENCING_COMPANY_ROLE = keccak256("SEQUENCING_COMPANY_ROLE");
    bytes32 public constant DATA_MANAGER_ROLE = keccak256("DATA_MANAGER_ROLE");
    
    struct DataEntry {
        bytes32 dataHash; // Hash of genomic data
        bytes32 selfNullifier; // Self-nullifier for privacy
        address dataProvider; // Individual who owns the data
        address sequencingCompany; // Company that sequenced the data
        string walrusId; // Sui Walrus storage ID
        uint256 timestamp; // Upload timestamp
        bool isActive; // Consent status
    }
    
    // Mapping from data hash to data entry
    mapping(bytes32 => DataEntry) public dataEntries;
    
    // Mapping from data provider to their data hashes
    mapping(address => bytes32[]) public providerToDataHashes;
    
    // Mapping from self-nullifier to data hash (for privacy-preserving lookups)
    mapping(bytes32 => bytes32) public nullifierToDataHash;
    
    // Mapping from data provider to consent status for specific research proposals
    mapping(address => mapping(uint256 => bool)) public researchConsents;
    
    // Mapping from research proposal ID to list of consenting data providers
    mapping(uint256 => address[]) public proposalParticipants;
    
    event DataRegistered(
        bytes32 indexed dataHash,
        bytes32 indexed selfNullifier,
        address indexed dataProvider,
        address sequencingCompany,
        string walrusId
    );
    
    event ConsentRevoked(bytes32 indexed dataHash, address indexed dataProvider);
    event ConsentGranted(bytes32 indexed dataHash, address indexed dataProvider);
    event ResearchConsentUpdated(
        address indexed dataProvider,
        uint256 indexed proposalId,
        bool consent
    );
    
    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(DATA_MANAGER_ROLE, msg.sender);
    }
    
    /**
     * @dev Register genomic data
     * Only sequencing companies can register data
     */
    function registerData(
        bytes32 dataHash,
        bytes32 selfNullifier,
        address dataProvider,
        string memory walrusId
    ) external onlyRole(SEQUENCING_COMPANY_ROLE) {
        require(dataHash != bytes32(0), "Invalid data hash");
        require(selfNullifier != bytes32(0), "Invalid self-nullifier");
        require(dataProvider != address(0), "Invalid data provider");
        require(dataEntries[dataHash].dataHash == bytes32(0), "Data already registered");
        
        DataEntry memory entry = DataEntry({
            dataHash: dataHash,
            selfNullifier: selfNullifier,
            dataProvider: dataProvider,
            sequencingCompany: msg.sender,
            walrusId: walrusId,
            timestamp: block.timestamp,
            isActive: true
        });
        
        dataEntries[dataHash] = entry;
        providerToDataHashes[dataProvider].push(dataHash);
        nullifierToDataHash[selfNullifier] = dataHash;
        
        emit DataRegistered(dataHash, selfNullifier, dataProvider, msg.sender, walrusId);
    }
    
    /**
     * @dev Revoke consent for data usage
     * Data provider can revoke consent at any time
     */
    function revokeConsent(bytes32 dataHash) external {
        DataEntry storage entry = dataEntries[dataHash];
        require(entry.dataProvider == msg.sender, "Not data provider");
        require(entry.isActive, "Consent already revoked");
        
        entry.isActive = false;
        emit ConsentRevoked(dataHash, msg.sender);
    }
    
    /**
     * @dev Grant consent for data usage
     * Data provider can re-grant consent
     */
    function grantConsent(bytes32 dataHash) external {
        DataEntry storage entry = dataEntries[dataHash];
        require(entry.dataProvider == msg.sender, "Not data provider");
        require(!entry.isActive, "Consent already active");
        
        entry.isActive = true;
        emit ConsentGranted(dataHash, msg.sender);
    }
    
    /**
     * @dev Update consent for specific research proposal
     */
    function updateResearchConsent(
        uint256 proposalId,
        bool consent
    ) external {
        require(providerToDataHashes[msg.sender].length > 0, "No data registered");
        
        bool previousConsent = researchConsents[msg.sender][proposalId];
        researchConsents[msg.sender][proposalId] = consent;
        
        if (consent && !previousConsent) {
            // Add to participants list
            proposalParticipants[proposalId].push(msg.sender);
        } else if (!consent && previousConsent) {
            // Remove from participants list
            address[] storage participants = proposalParticipants[proposalId];
            for (uint256 i = 0; i < participants.length; i++) {
                if (participants[i] == msg.sender) {
                    participants[i] = participants[participants.length - 1];
                    participants.pop();
                    break;
                }
            }
        }
        
        emit ResearchConsentUpdated(msg.sender, proposalId, consent);
    }
    
    /**
     * @dev Check if data provider has consented to a research proposal
     */
    function hasResearchConsent(
        address dataProvider,
        uint256 proposalId
    ) external view returns (bool) {
        return researchConsents[dataProvider][proposalId];
    }
    
    /**
     * @dev Get all participants for a research proposal
     */
    function getProposalParticipants(uint256 proposalId) external view returns (address[] memory) {
        return proposalParticipants[proposalId];
    }
    
    /**
     * @dev Get data entry by hash
     */
    function getDataEntry(bytes32 dataHash) external view returns (DataEntry memory) {
        return dataEntries[dataHash];
    }
    
    /**
     * @dev Get data hash by self-nullifier
     */
    function getDataHashByNullifier(bytes32 selfNullifier) external view returns (bytes32) {
        return nullifierToDataHash[selfNullifier];
    }
    
    /**
     * @dev Get all data hashes for a provider
     */
    function getProviderDataHashes(address provider) external view returns (bytes32[] memory) {
        return providerToDataHashes[provider];
    }
    
    /**
     * @dev Check if data is active (consent granted)
     */
    function isDataActive(bytes32 dataHash) external view returns (bool) {
        return dataEntries[dataHash].isActive;
    }
    
    /**
     * @dev Add sequencing company
     */
    function addSequencingCompany(address company) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(company != address(0), "Invalid address");
        _grantRole(SEQUENCING_COMPANY_ROLE, company);
    }
    
    /**
     * @dev Remove sequencing company
     */
    function removeSequencingCompany(address company) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _revokeRole(SEQUENCING_COMPANY_ROLE, company);
    }
}
