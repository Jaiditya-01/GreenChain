// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

contract H2Credits is ERC1155, AccessControl {
    bytes32 public constant PROPOSER_ROLE = keccak256("PROPOSER_ROLE");
    bytes32 public constant APPROVER_ROLE = keccak256("APPROVER_ROLE");

    // Struct for batch proposals
    struct BatchProposal {
        uint256 batchId;      // Unique batch ID (used as token ID in ERC-1155)
        address producer;     // Producer address
        uint256 amount;       // Amount of credits
        string ipfsHash;      // IPFS hash of batch details
        bool approved;        // Approval status
    }

    // Mapping for pending proposals (batchId => proposal)
    mapping(uint256 => BatchProposal) public proposals;

    // Event declarations
    event BatchProposed(uint256 indexed batchId, address producer, uint256 amount, string ipfsHash);
    event BatchApproved(uint256 indexed batchId, address producer, uint256 amount);
    event CreditsIssued(uint256 indexed batchId, address to, uint256 amount);
    event CreditsTransferred(uint256 indexed batchId, address from, address to, uint256 amount);
    event CreditsRetired(uint256 indexed batchId, address owner, uint256 amount);

    constructor() ERC1155("https://ipfs.io/ipfs/{id}.json") {  // Base URI for metadata (update as needed)
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(PROPOSER_ROLE, msg.sender);  // For testing; revoke in production
        _grantRole(APPROVER_ROLE, msg.sender);
    }

    // Propose a new batch (called by proposer, e.g., via backend)
    function proposeBatch(uint256 batchId, address producer, uint256 amount, string memory ipfsHash) public onlyRole(PROPOSER_ROLE) {
        require(proposals[batchId].batchId == 0, "Batch already proposed");
        proposals[batchId] = BatchProposal(batchId, producer, amount, ipfsHash, false);
        emit BatchProposed(batchId, producer, amount, ipfsHash);
    }

    // Approve a batch and issue (mint) credits
    function approveBatch(uint256 batchId) public onlyRole(APPROVER_ROLE) {
        BatchProposal storage proposal = proposals[batchId];
        require(proposal.batchId != 0, "Batch not proposed");
        require(!proposal.approved, "Batch already approved");
        proposal.approved = true;
        _mint(proposal.producer, batchId, proposal.amount, "");  // Mint ERC-1155 tokens
        emit BatchApproved(batchId, proposal.producer, proposal.amount);
        emit CreditsIssued(batchId, proposal.producer, proposal.amount);
    }

    // Transfer credits (overrides ERC1155 to emit custom event)
    function safeTransferFrom(address from, address to, uint256 id, uint256 amount, bytes memory data) public override {
        super.safeTransferFrom(from, to, id, amount, data);
        emit CreditsTransferred(id, from, to, amount);
    }

    // Retire (burn) credits
    function retireCredits(uint256 batchId, uint256 amount) public {
        require(balanceOf(msg.sender, batchId) >= amount, "Insufficient balance");
        _burn(msg.sender, batchId, amount);
        emit CreditsRetired(batchId, msg.sender, amount);
    }

    // Supports interface for AccessControl and ERC1155
    function supportsInterface(bytes4 interfaceId) public view override(ERC1155, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}