// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title BioToken
 * @dev ERC20 token with voting capabilities for BioDAO governance
 * Token holders can vote on research proposals
 */
contract BioToken is ERC20, ERC20Burnable, ERC20Votes, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    
    uint256 public constant INITIAL_SUPPLY = 1_000_000_000 * 10**18; // 1 billion tokens
    uint256 public constant MAX_SUPPLY = 10_000_000_000 * 10**18; // 10 billion tokens max
    
    // Reward structure (in basis points, 10000 = 100%)
    uint256 public dataProviderRewardBps = 7000; // 70%
    uint256 public sequencingCompanyRewardBps = 1500; // 15%
    uint256 public daoTreasuryRewardBps = 1000; // 10%
    uint256 public platformRewardBps = 500; // 5%
    
    address public daoTreasury;
    address public platformWallet;
    
    event RewardDistributed(
        address indexed dataProvider,
        address indexed sequencingCompany,
        uint256 dataProviderAmount,
        uint256 sequencingCompanyAmount,
        uint256 daoAmount,
        uint256 platformAmount
    );
    
    event RewardStructureUpdated(
        uint256 dataProviderBps,
        uint256 sequencingCompanyBps,
        uint256 daoBps,
        uint256 platformBps
    );
    
    constructor(
        address _daoTreasury,
        address _platformWallet
    ) ERC20("BioToken", "BIO") ERC20Permit("BioToken") {
        require(_daoTreasury != address(0), "Invalid DAO treasury");
        require(_platformWallet != address(0), "Invalid platform wallet");
        
        daoTreasury = _daoTreasury;
        platformWallet = _platformWallet;
        
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        
        // Mint initial supply to deployer
        _mint(msg.sender, INITIAL_SUPPLY);
    }
    
    /**
     * @dev Mint tokens with automatic reward distribution
     * @param dataProvider Address of the data provider
     * @param sequencingCompany Address of the sequencing company
     * @param totalAmount Total amount of tokens to mint and distribute
     */
    function mintWithRewards(
        address dataProvider,
        address sequencingCompany,
        uint256 totalAmount
    ) external onlyRole(MINTER_ROLE) {
        require(dataProvider != address(0), "Invalid data provider");
        require(sequencingCompany != address(0), "Invalid sequencing company");
        require(totalSupply() + totalAmount <= MAX_SUPPLY, "Exceeds max supply");
        
        uint256 dataProviderAmount = (totalAmount * dataProviderRewardBps) / 10000;
        uint256 sequencingCompanyAmount = (totalAmount * sequencingCompanyRewardBps) / 10000;
        uint256 daoAmount = (totalAmount * daoTreasuryRewardBps) / 10000;
        uint256 platformAmount = totalAmount - dataProviderAmount - sequencingCompanyAmount - daoAmount;
        
        _mint(dataProvider, dataProviderAmount);
        _mint(sequencingCompany, sequencingCompanyAmount);
        _mint(daoTreasury, daoAmount);
        _mint(platformWallet, platformAmount);
        
        emit RewardDistributed(
            dataProvider,
            sequencingCompany,
            dataProviderAmount,
            sequencingCompanyAmount,
            daoAmount,
            platformAmount
        );
    }
    
    /**
     * @dev Mint tokens to a specific address (for special cases)
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        require(totalSupply() + amount <= MAX_SUPPLY, "Exceeds max supply");
        _mint(to, amount);
    }
    
    /**
     * @dev Update reward distribution structure
     */
    function updateRewardStructure(
        uint256 _dataProviderBps,
        uint256 _sequencingCompanyBps,
        uint256 _daoBps,
        uint256 _platformBps
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(
            _dataProviderBps + _sequencingCompanyBps + _daoBps + _platformBps == 10000,
            "Must sum to 100%"
        );
        
        dataProviderRewardBps = _dataProviderBps;
        sequencingCompanyRewardBps = _sequencingCompanyBps;
        daoTreasuryRewardBps = _daoBps;
        platformRewardBps = _platformBps;
        
        emit RewardStructureUpdated(_dataProviderBps, _sequencingCompanyBps, _daoBps, _platformBps);
    }
    
    /**
     * @dev Update DAO treasury address
     */
    function updateDaoTreasury(address _newTreasury) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_newTreasury != address(0), "Invalid address");
        daoTreasury = _newTreasury;
    }
    
    /**
     * @dev Update platform wallet address
     */
    function updatePlatformWallet(address _newWallet) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_newWallet != address(0), "Invalid address");
        platformWallet = _newWallet;
    }
    
    // Required overrides
    function _update(address from, address to, uint256 value)
        internal
        override(ERC20, ERC20Votes)
    {
        super._update(from, to, value);
    }

    function nonces(address owner)
        public
        view
        override(ERC20Permit, Nonces)
        returns (uint256)
    {
        return super.nonces(owner);
    }
}
