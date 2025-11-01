// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Burnable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title BioAssetNFT
 * @dev NFT representing ownership of genomic data
 * Each NFT is minted to an individual when they provide genomic data
 * Can be used for staking in the future
 */
contract BioAssetNFT is ERC721, ERC721URIStorage, ERC721Burnable, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    
    uint256 private _nextTokenId;
    
    // Mapping from token ID to data hash (stored in DataRegistry)
    mapping(uint256 => bytes32) public tokenToDataHash;
    
    // Mapping from token ID to Walrus storage ID
    mapping(uint256 => string) public tokenToWalrusId;
    
    // Mapping from token ID to sequencing company
    mapping(uint256 => address) public tokenToSequencingCompany;
    
    // Mapping from token ID to upload timestamp
    mapping(uint256 => uint256) public tokenToTimestamp;
    
    // Mapping from token ID to metadata
    struct GenomicMetadata {
        string ethnicity;
        uint8 ageGroup; // 0: <18, 1: 18-30, 2: 30-40, 3: 40-50, 4: 50-60, 5: 60+
        uint8 sex; // 0: Male, 1: Female, 2: Other
        string sequencingType; // WGS, WES, Array, etc.
    }
    
    mapping(uint256 => GenomicMetadata) public tokenMetadata;
    
    event BioAssetMinted(
        uint256 indexed tokenId,
        address indexed owner,
        bytes32 dataHash,
        string walrusId,
        address sequencingCompany
    );
    
    event MetadataUpdated(uint256 indexed tokenId, GenomicMetadata metadata);
    
    constructor() ERC721("BioAsset", "BIOASSET") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
    }
    
    /**
     * @dev Mint a new BioAsset NFT
     * @param to Address of the data provider (owner)
     * @param dataHash Hash of the genomic data (from DataRegistry)
     * @param walrusId Sui Walrus storage identifier
     * @param sequencingCompany Address of the sequencing company
     * @param uri Token URI for metadata
     */
    function mintBioAsset(
        address to,
        bytes32 dataHash,
        string memory walrusId,
        address sequencingCompany,
        string memory uri
    ) external onlyRole(MINTER_ROLE) returns (uint256) {
        require(to != address(0), "Invalid recipient");
        require(dataHash != bytes32(0), "Invalid data hash");
        require(bytes(walrusId).length > 0, "Invalid Walrus ID");
        require(sequencingCompany != address(0), "Invalid sequencing company");
        
        uint256 tokenId = _nextTokenId++;
        
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, uri);
        
        tokenToDataHash[tokenId] = dataHash;
        tokenToWalrusId[tokenId] = walrusId;
        tokenToSequencingCompany[tokenId] = sequencingCompany;
        tokenToTimestamp[tokenId] = block.timestamp;
        
        emit BioAssetMinted(tokenId, to, dataHash, walrusId, sequencingCompany);
        
        return tokenId;
    }
    
    /**
     * @dev Update metadata for selective disclosure
     * @param tokenId Token ID
     * @param metadata Genomic metadata
     */
    function updateMetadata(
        uint256 tokenId,
        GenomicMetadata memory metadata
    ) external {
        require(ownerOf(tokenId) == msg.sender || hasRole(DEFAULT_ADMIN_ROLE, msg.sender), 
                "Not authorized");
        
        tokenMetadata[tokenId] = metadata;
        emit MetadataUpdated(tokenId, metadata);
    }
    
    /**
     * @dev Get genomic metadata for a token
     */
    function getMetadata(uint256 tokenId) external view returns (GenomicMetadata memory) {
        require(ownerOf(tokenId) != address(0), "Token does not exist");
        return tokenMetadata[tokenId];
    }
    
    /**
     * @dev Check if token matches research criteria
     * @param tokenId Token ID
     * @param requiredEthnicity Required ethnicity (empty string means any)
     * @param minAge Minimum age group
     * @param maxAge Maximum age group
     * @param requiredSex Required sex (255 means any)
     */
    function matchesCriteria(
        uint256 tokenId,
        string memory requiredEthnicity,
        uint8 minAge,
        uint8 maxAge,
        uint8 requiredSex
    ) external view returns (bool) {
        require(ownerOf(tokenId) != address(0), "Token does not exist");
        
        GenomicMetadata memory metadata = tokenMetadata[tokenId];
        
        // Check ethnicity
        if (bytes(requiredEthnicity).length > 0) {
            if (keccak256(bytes(metadata.ethnicity)) != keccak256(bytes(requiredEthnicity))) {
                return false;
            }
        }
        
        // Check age group
        if (metadata.ageGroup < minAge || metadata.ageGroup > maxAge) {
            return false;
        }
        
        // Check sex
        if (requiredSex != 255 && metadata.sex != requiredSex) {
            return false;
        }
        
        return true;
    }
    
    /**
     * @dev Get all tokens owned by an address
     */
    function tokensOfOwner(address owner) external view returns (uint256[] memory) {
        uint256 balance = balanceOf(owner);
        uint256[] memory tokens = new uint256[](balance);
        uint256 index = 0;
        
        for (uint256 i = 0; i < _nextTokenId; i++) {
            if (_ownerOf(i) == owner) {
                tokens[index] = i;
                index++;
                if (index == balance) break;
            }
        }
        
        return tokens;
    }
    
    // Required overrides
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
        override(ERC721, ERC721URIStorage, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
