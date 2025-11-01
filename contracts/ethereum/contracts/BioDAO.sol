// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/governance/Governor.sol";
import "@openzeppelin/contracts/governance/extensions/GovernorSettings.sol";
import "@openzeppelin/contracts/governance/extensions/GovernorCountingSimple.sol";
import "@openzeppelin/contracts/governance/extensions/GovernorVotes.sol";
import "@openzeppelin/contracts/governance/extensions/GovernorVotesQuorumFraction.sol";

/**
 * @title BioDAO
 * @dev Decentralized governance for ReCode Health platform
 * Uses BioToken for voting power (1 token = 1 vote)
 * Decides on research proposal approvals and platform parameters
 */
contract BioDAO is 
    Governor,
    GovernorSettings,
    GovernorCountingSimple,
    GovernorVotes,
    GovernorVotesQuorumFraction
{
    // Proposal types
    enum ProposalType {
        ResearchApproval,      // Approve research proposal
        ParameterChange,       // Change platform parameters
        TreasuryOperation,     // Treasury operations
        SequencingCompanyApproval // Approve sequencing company
    }
    
    // Custom proposal metadata
    struct ProposalMetadata {
        ProposalType proposalType;
        uint256 researchProposalId; // For ResearchApproval type
        uint256 suggestedPrice;      // Suggested price in BioToken
    }
    
    mapping(uint256 => ProposalMetadata) public proposalMetadata;
    
    event ResearchProposalVoted(
        uint256 indexed governanceProposalId,
        uint256 indexed researchProposalId,
        bool approved,
        uint256 price
    );
    
    constructor(
        IVotes _token
    )
        Governor("BioDAO")
        GovernorSettings(
            7200,  // 1 day voting delay (assuming 12 second blocks)
            50400, // 1 week voting period
            100e18 // 100 BioToken proposal threshold
        )
        GovernorVotes(_token)
        GovernorVotesQuorumFraction(4) // 4% quorum
    {}
    
    /**
     * @dev Create proposal to approve research project
     */
    function proposeResearchApproval(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        string memory description,
        uint256 researchProposalId,
        uint256 suggestedPrice
    ) public returns (uint256) {
        uint256 proposalId = propose(targets, values, calldatas, description);
        
        proposalMetadata[proposalId] = ProposalMetadata({
            proposalType: ProposalType.ResearchApproval,
            researchProposalId: researchProposalId,
            suggestedPrice: suggestedPrice
        });
        
        return proposalId;
    }
    
    /**
     * @dev Execute approved research proposal
     */
    function _executeResearchApproval(uint256 proposalId) internal {
        ProposalMetadata memory metadata = proposalMetadata[proposalId];
        
        if (metadata.proposalType == ProposalType.ResearchApproval) {
            emit ResearchProposalVoted(
                proposalId,
                metadata.researchProposalId,
                true,
                metadata.suggestedPrice
            );
        }
    }
    
    // Overrides required by Solidity
    function votingDelay()
        public
        view
        override(Governor, GovernorSettings)
        returns (uint256)
    {
        return super.votingDelay();
    }

    function votingPeriod()
        public
        view
        override(Governor, GovernorSettings)
        returns (uint256)
    {
        return super.votingPeriod();
    }

    function quorum(uint256 blockNumber)
        public
        view
        override(Governor, GovernorVotesQuorumFraction)
        returns (uint256)
    {
        return super.quorum(blockNumber);
    }

    function proposalThreshold()
        public
        view
        override(Governor, GovernorSettings)
        returns (uint256)
    {
        return super.proposalThreshold();
    }
}
