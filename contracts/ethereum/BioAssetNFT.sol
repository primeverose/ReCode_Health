// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

interface IBioToken {
    function mint(address to, uint256 amount, string memory reason) external;
}

/**
 * @title BioAssetNFT
 * @dev NFT representing ownership of genomic data
 * Each NFT links to encrypted genomic data stored in Sui Walrus
 */
contract BioAssetNFT is ERC721, ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    Counters.Counter private _tokenIdCounter;
    
    // BioToken contract for rewards
    IBioToken public bioToken;
    
    // Reward amount for data contribution
    uint256 public constant DATA_CONTRIBUTION_REWARD = 100 * 10**18; // 100 BIO tokens
    
    struct GenomicDataRecord {
        bytes32 dataHash;           // Hash of genomic data
        bytes32 selfNullifier;      // Self nullifier for privacy
        string walrusStorageId;     // Sui Walrus storage identifier
        address sequencingCompany;  // Authorized sequencing company
        uint256 uploadTimestamp;    // When data was uploaded
        bool consentActive;         // Whether user consent is active
        string metadata;            // Additional metadata (age range, ethnicity, etc.)
    }
    
    // Mapping from tokenId to genomic data record
    mapping(uint256 => GenomicDataRecord) public genomicData;
    
    // Mapping from user address to their token IDs
    mapping(address => uint256[]) public userTokens;
    
    // Authorized sequencing companies
    mapping(address => bool) public authorizedCompanies;
    
    // Events
    event DataUploaded(
        uint256 indexed tokenId,
        address indexed owner,
        bytes32 dataHash,
        string walrusStorageId
    );
    event ConsentRevoked(uint256 indexed tokenId);
    event ConsentRestored(uint256 indexed tokenId);
    event SequencingCompanyAuthorized(address indexed company);
    event SequencingCompanyRevoked(address indexed company);
    
    constructor(address _bioTokenAddress) 
        ERC721("BioAsset", "BIOASSET") 
        Ownable(msg.sender) 
    {
        bioToken = IBioToken(_bioTokenAddress);
    }
    
    /**
     * @dev Authorize a sequencing company
     */
    function authorizeCompany(address company) external onlyOwner {
        require(company != address(0), "Invalid company address");
        authorizedCompanies[company] = true;
        emit SequencingCompanyAuthorized(company);
    }
    
    /**
     * @dev Revoke sequencing company authorization
     */
    function revokeCompany(address company) external onlyOwner {
        authorizedCompanies[company] = false;
        emit SequencingCompanyRevoked(company);
    }
    
    /**
     * @dev Upload genomic data and mint NFT
     * Only authorized sequencing companies can call this
     */
    function uploadGenomicData(
        address user,
        bytes32 dataHash,
        bytes32 selfNullifier,
        string memory walrusStorageId,
        string memory metadata,
        string memory tokenURI
    ) external returns (uint256) {
        require(authorizedCompanies[msg.sender], "Not authorized sequencing company");
        require(user != address(0), "Invalid user address");
        
        uint256 tokenId = _tokenIdCounter.current();
        _tokenIdCounter.increment();
        
        // Mint NFT to user
        _safeMint(user, tokenId);
        _setTokenURI(tokenId, tokenURI);
        
        // Store genomic data record
        genomicData[tokenId] = GenomicDataRecord({
            dataHash: dataHash,
            selfNullifier: selfNullifier,
            walrusStorageId: walrusStorageId,
            sequencingCompany: msg.sender,
            uploadTimestamp: block.timestamp,
            consentActive: true,
            metadata: metadata
        });
        
        // Track user's tokens
        userTokens[user].push(tokenId);
        
        // Reward user with BioTokens
        bioToken.mint(user, DATA_CONTRIBUTION_REWARD, "Data contribution reward");
        
        emit DataUploaded(tokenId, user, dataHash, walrusStorageId);
        
        return tokenId;
    }
    
    /**
     * @dev Revoke consent for data usage
     */
    function revokeConsent(uint256 tokenId) external {
        require(ownerOf(tokenId) == msg.sender, "Not token owner");
        require(genomicData[tokenId].consentActive, "Consent already revoked");
        
        genomicData[tokenId].consentActive = false;
        emit ConsentRevoked(tokenId);
    }
    
    /**
     * @dev Restore consent for data usage
     */
    function restoreConsent(uint256 tokenId) external {
        require(ownerOf(tokenId) == msg.sender, "Not token owner");
        require(!genomicData[tokenId].consentActive, "Consent already active");
        
        genomicData[tokenId].consentActive = true;
        emit ConsentRestored(tokenId);
    }
    
    /**
     * @dev Get all token IDs owned by a user
     */
    function getUserTokens(address user) external view returns (uint256[] memory) {
        return userTokens[user];
    }
    
    /**
     * @dev Get genomic data record for a token
     */
    function getGenomicData(uint256 tokenId) external view returns (GenomicDataRecord memory) {
        require(_ownerOf(tokenId) != address(0), "Token does not exist");
        return genomicData[tokenId];
    }
    
    /**
     * @dev Check if data can be used (consent is active)
     */
    function canUseData(uint256 tokenId) external view returns (bool) {
        return genomicData[tokenId].consentActive;
    }
    
    // Override required functions
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }
    
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
