// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title BioToken
 * @dev ERC20 token for ReCode Health platform
 * Used for rewards, DAO voting, and payment
 */
contract BioToken is ERC20, Ownable {
    
    // Mapping of addresses authorized to mint tokens
    mapping(address => bool) public minters;
    
    // Events
    event MinterAdded(address indexed minter);
    event MinterRemoved(address indexed minter);
    event TokensMinted(address indexed to, uint256 amount, string reason);
    
    constructor() ERC20("BioToken", "BIO") Ownable(msg.sender) {
        // Mint initial supply to deployer (for testing/bootstrapping)
        _mint(msg.sender, 1000000 * 10**decimals());
    }
    
    /**
     * @dev Add a minter (BioDAO, BioAssetNFT contract, etc.)
     */
    function addMinter(address minter) external onlyOwner {
        require(minter != address(0), "Invalid minter address");
        minters[minter] = true;
        emit MinterAdded(minter);
    }
    
    /**
     * @dev Remove a minter
     */
    function removeMinter(address minter) external onlyOwner {
        minters[minter] = false;
        emit MinterRemoved(minter);
    }
    
    /**
     * @dev Mint tokens - only callable by authorized minters
     */
    function mint(address to, uint256 amount, string memory reason) external {
        require(minters[msg.sender], "Not authorized to mint");
        require(to != address(0), "Cannot mint to zero address");
        _mint(to, amount);
        emit TokensMinted(to, amount, reason);
    }
    
    /**
     * @dev Burn tokens
     */
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}
