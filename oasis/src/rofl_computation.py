"""
Oasis ROFL (Runtime Off-chain Logic) Computation Module
This module handles privacy-preserving genomic data computation in TEE
"""

import json
import hashlib
import base64
from typing import Dict, List, Any
from dataclasses import dataclass
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


@dataclass
class ComputationJob:
    """Represents a computation job in ROFL"""
    job_id: str
    proposal_id: int
    participants: List[str]
    computation_type: str
    parameters: Dict[str, Any]
    status: str


class OasisROFLComputation:
    """
    Handles secure computation in Oasis ROFL Trusted Execution Environment
    """
    
    def __init__(self, runtime_id: str, tee_endpoint: str):
        self.runtime_id = runtime_id
        self.tee_endpoint = tee_endpoint
        self.active_jobs: Dict[str, ComputationJob] = {}
    
    def generate_tee_key_pair(self) -> tuple:
        """
        Generate encryption key pair inside TEE
        In production, this would use actual TEE key generation
        
        Returns:
            tuple: (public_key, private_key_handle)
        """
        logger.info("Generating key pair in TEE...")
        
        # Placeholder for TEE key generation
        # In production: Use Oasis SDK's TEE key generation
        # from oasis_runtime import TEE
        # public_key, private_handle = TEE.generate_keypair()
        
        # For demo purposes
        public_key = hashlib.sha256(b"tee_public_key").hexdigest()
        private_key_handle = "tee_private_key_handle_secure"
        
        return public_key, private_key_handle
    
    def decrypt_genomic_data(self, encrypted_data: str, storage_metadata: Dict) -> Dict:
        """
        Decrypt genomic data inside TEE using TEE-generated private key
        
        Args:
            encrypted_data: Encrypted data from Walrus
            storage_metadata: Metadata including encryption info
            
        Returns:
            dict: Decrypted genomic data
        """
        logger.info("Decrypting genomic data in TEE...")
        
        # In production, use TEE's secure decryption
        # from oasis_runtime import TEE
        # decrypted = TEE.decrypt(encrypted_data, private_key_handle)
        
        # Placeholder decryption
        try:
            decoded = base64.b64decode(encrypted_data)
            decrypted_json = decoded.decode('utf-8')
            return json.loads(decrypted_json)
        except Exception as e:
            logger.error(f"Decryption error: {e}")
            raise
    
    def calculate_snp_frequency(self, genomic_data_list: List[Dict], 
                                target_snps: List[str]) -> Dict[str, float]:
        """
        Calculate SNP (Single Nucleotide Polymorphism) frequencies
        
        Args:
            genomic_data_list: List of decrypted genomic data
            target_snps: List of SNP identifiers to analyze
            
        Returns:
            dict: SNP frequencies
        """
        logger.info(f"Calculating SNP frequencies for {len(target_snps)} SNPs...")
        
        snp_counts = {snp: {'total': 0, 'variant': 0} for snp in target_snps}
        
        for genomic_data in genomic_data_list:
            snps = genomic_data.get('snps', {})
            
            for snp_id in target_snps:
                if snp_id in snps:
                    snp_counts[snp_id]['total'] += 1
                    if snps[snp_id].get('has_variant', False):
                        snp_counts[snp_id]['variant'] += 1
        
        # Calculate frequencies
        frequencies = {}
        for snp_id, counts in snp_counts.items():
            if counts['total'] > 0:
                frequencies[snp_id] = counts['variant'] / counts['total']
            else:
                frequencies[snp_id] = 0.0
        
        return frequencies
    
    def filter_participants_by_criteria(self, genomic_data_list: List[Dict],
                                       criteria: Dict) -> List[Dict]:
        """
        Filter participants based on demographic and genetic criteria
        
        Args:
            genomic_data_list: List of genomic data with metadata
            criteria: Filtering criteria
            
        Returns:
            list: Filtered genomic data
        """
        logger.info("Filtering participants by criteria...")
        
        filtered = []
        for data in genomic_data_list:
            metadata = data.get('metadata', {})
            
            # Check ethnicity
            if criteria.get('ethnicity') and metadata.get('ethnicity') != criteria['ethnicity']:
                continue
            
            # Check gender
            if criteria.get('gender') and metadata.get('gender') != criteria['gender']:
                continue
            
            # Check age range
            age = metadata.get('age', 0)
            if criteria.get('minAge') and age < criteria['minAge']:
                continue
            if criteria.get('maxAge') and age > criteria['maxAge']:
                continue
            
            filtered.append(data)
        
        logger.info(f"Filtered {len(filtered)} participants from {len(genomic_data_list)}")
        return filtered
    
    def compute_aggregated_statistics(self, genomic_data_list: List[Dict],
                                     computation_params: Dict) -> Dict[str, Any]:
        """
        Compute aggregated statistics without exposing individual data
        
        Args:
            genomic_data_list: List of genomic data
            computation_params: Parameters for computation
            
        Returns:
            dict: Aggregated statistics
        """
        logger.info("Computing aggregated statistics...")
        
        computation_type = computation_params.get('type', 'snp_frequency')
        
        if computation_type == 'snp_frequency':
            target_snps = computation_params.get('target_snps', [])
            return self.calculate_snp_frequency(genomic_data_list, target_snps)
        
        elif computation_type == 'variant_distribution':
            return self._compute_variant_distribution(genomic_data_list)
        
        elif computation_type == 'haplotype_analysis':
            return self._compute_haplotype_analysis(genomic_data_list, computation_params)
        
        else:
            raise ValueError(f"Unsupported computation type: {computation_type}")
    
    def _compute_variant_distribution(self, genomic_data_list: List[Dict]) -> Dict:
        """Compute variant distribution across population"""
        distribution = {}
        total_samples = len(genomic_data_list)
        
        for data in genomic_data_list:
            variants = data.get('variants', [])
            for variant in variants:
                variant_id = variant.get('id')
                if variant_id:
                    distribution[variant_id] = distribution.get(variant_id, 0) + 1
        
        # Convert to percentages
        for variant_id in distribution:
            distribution[variant_id] = (distribution[variant_id] / total_samples) * 100
        
        return distribution
    
    def _compute_haplotype_analysis(self, genomic_data_list: List[Dict],
                                   params: Dict) -> Dict:
        """Compute haplotype analysis"""
        # Placeholder for complex haplotype analysis
        return {
            'haplotype_groups': [],
            'frequency': {},
            'note': 'Haplotype analysis requires specialized algorithms'
        }
    
    async def execute_computation_job(self, job: ComputationJob) -> Dict[str, Any]:
        """
        Execute a complete computation job in TEE
        
        Args:
            job: ComputationJob instance
            
        Returns:
            dict: Computation results
        """
        logger.info(f"Executing computation job {job.job_id}...")
        
        try:
            # Step 1: Generate TEE key pair
            tee_public_key, tee_private_handle = self.generate_tee_key_pair()
            
            # Step 2: Retrieve and decrypt all participant data
            decrypted_data_list = []
            for participant_storage_id in job.participants:
                # In production: Retrieve from Walrus using participant_storage_id
                # encrypted_data = await walrus_client.retrieve(participant_storage_id)
                # decrypted = self.decrypt_genomic_data(encrypted_data, metadata)
                
                # Placeholder
                decrypted_data_list.append({
                    'participant_id': participant_storage_id,
                    'snps': self._generate_sample_snp_data(),
                    'metadata': {'ethnicity': 'East Asian', 'gender': 'Female', 'age': 35}
                })
            
            # Step 3: Filter by criteria if needed
            if 'criteria' in job.parameters:
                decrypted_data_list = self.filter_participants_by_criteria(
                    decrypted_data_list,
                    job.parameters['criteria']
                )
            
            # Step 4: Perform computation
            results = self.compute_aggregated_statistics(
                decrypted_data_list,
                job.parameters
            )
            
            # Step 5: Prepare output (aggregated results only)
            output = {
                'job_id': job.job_id,
                'proposal_id': job.proposal_id,
                'computation_type': job.computation_type,
                'participant_count': len(decrypted_data_list),
                'results': results,
                'timestamp': self._get_timestamp(),
                'tee_attestation': self._generate_attestation(job.job_id, results)
            }
            
            # Step 6: Clear sensitive data from memory
            decrypted_data_list.clear()
            
            logger.info(f"Job {job.job_id} completed successfully")
            return output
            
        except Exception as e:
            logger.error(f"Job execution failed: {e}")
            raise
    
    def _generate_sample_snp_data(self) -> Dict:
        """Generate sample SNP data for testing"""
        return {
            'rs1234567': {'has_variant': True, 'genotype': 'AG'},
            'rs2345678': {'has_variant': False, 'genotype': 'GG'},
            'rs3456789': {'has_variant': True, 'genotype': 'CT'},
            'rs4567890': {'has_variant': False, 'genotype': 'AA'},
        }
    
    def _get_timestamp(self) -> int:
        """Get current timestamp"""
        import time
        return int(time.time())
    
    def _generate_attestation(self, job_id: str, results: Dict) -> str:
        """
        Generate TEE attestation for results
        In production, this would be a cryptographic attestation from the TEE
        """
        attestation_data = {
            'job_id': job_id,
            'results_hash': hashlib.sha256(json.dumps(results).encode()).hexdigest(),
            'tee_signature': 'tee_signature_placeholder',
            'timestamp': self._get_timestamp()
        }
        return base64.b64encode(json.dumps(attestation_data).encode()).decode()
    
    def distribute_rewards(self, job: ComputationJob, participants: List[str],
                          biotoken_contract_address: str) -> Dict:
        """
        Distribute BioToken rewards after computation
        
        Args:
            job: Completed computation job
            participants: List of participant addresses
            biotoken_contract_address: BioToken contract address
            
        Returns:
            dict: Distribution results
        """
        logger.info(f"Distributing rewards for job {job.job_id}...")
        
        # Calculate reward per participant
        total_budget = job.parameters.get('budget', 0)
        reward_per_participant = total_budget / len(participants)
        
        # In production: Call smart contract to distribute tokens
        # web3_service.distribute_research_rewards(participants, amounts)
        
        distribution = {
            'job_id': job.job_id,
            'total_participants': len(participants),
            'reward_per_participant': reward_per_participant,
            'total_distributed': total_budget,
            'timestamp': self._get_timestamp(),
            'status': 'completed'
        }
        
        logger.info("Rewards distributed successfully")
        return distribution


# Example usage
if __name__ == "__main__":
    # Initialize ROFL computation
    rofl = OasisROFLComputation(
        runtime_id="test_runtime_id",
        tee_endpoint="https://testnet.oasis.io"
    )
    
    # Create a sample job
    job = ComputationJob(
        job_id="job_001",
        proposal_id=1,
        participants=["participant_1", "participant_2", "participant_3"],
        computation_type="snp_frequency",
        parameters={
            'type': 'snp_frequency',
            'target_snps': ['rs1234567', 'rs2345678', 'rs3456789'],
            'criteria': {
                'ethnicity': 'East Asian',
                'gender': 'Female',
                'minAge': 30,
                'maxAge': 40
            },
            'budget': 1000
        },
        status="pending"
    )
    
    # Execute job (in async context)
    # results = await rofl.execute_computation_job(job)
    # print(json.dumps(results, indent=2))
