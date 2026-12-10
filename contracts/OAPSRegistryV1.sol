// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title OAPS Registry - Version 1
 * @notice Upgraded registry for OAPS v0.1 audit proofs.
 * @dev Adds reportURI (data availability), supersedes (audit lineage), and revoke (retraction).
 */
contract OAPSRegistryV1 {

    struct ProofRecord {
        address auditor;      // The `auditor.id` as an Ethereum address
        uint256 timestamp;    // Block timestamp of registration
        string reportURI;     // IPFS/Arweave link to the PDF report
        bytes32 supersedes;   // The proofHash of the audit this replaces (0x0 if none)
        bool revoked;         // True if the auditor has retracted this proof
    }

    /// @dev Mapping from proofHash to the full ProofRecord.
    mapping(bytes32 => ProofRecord) public proofs;

    /// @dev Emitted when a new proof is registered.
    event ProofRegistered(
        bytes32 indexed proofHash,
        address indexed auditor,
        string reportURI,
        bytes32 supersedes,
        uint256 timestamp
    );

    /// @dev Emitted when an auditor revokes their proof.
    event ProofRevoked(
        bytes32 indexed proofHash,
        address indexed auditor,
        uint256 timestamp
    );

    /**
     * @notice Registers an OAPS proof hash with extended metadata.
     * @param _proofHash The keccak256 hash of the canonicalized OAPS proof JSON.
     * @param _signature The auditor's ECDSA signature over the payload hash.
     * @param _reportURI The IPFS/Arweave link to the audit report.
     * @param _supersedes The proofHash of the previous audit (use bytes32(0) if none).
     * @return bool True if registration was successful.
     */
    function registerProof(
        bytes32 _proofHash,
        bytes calldata _signature,
        string calldata _reportURI,
        bytes32 _supersedes
    ) external returns (bool) {
        // Prevent duplicate registration
        require(proofs[_proofHash].timestamp == 0, "OAPS: Proof already registered");

        // Combine the hash and metadata to prevent front-running
        bytes32 payloadHash = keccak256(abi.encodePacked(_proofHash, _reportURI, _supersedes));
        address auditor = _recoverSigner(payloadHash, _signature);

        // Store the full record
        proofs[_proofHash] = ProofRecord({
            auditor: auditor,
            timestamp: block.timestamp,
            reportURI: _reportURI,
            supersedes: _supersedes,
            revoked: false
        });

        // Emit event for indexers
        emit ProofRegistered(_proofHash, auditor, _reportURI, _supersedes, block.timestamp);

        return true;
    }

    /**
     * @notice Allows the original auditor to revoke a proof (e.g., if the audit was flawed).
     * @param _proofHash The proofHash to revoke.
     * @return bool True if revocation was successful.
     */
    function revokeProof(bytes32 _proofHash) external returns (bool) {
        ProofRecord storage record = proofs[_proofHash];

        require(record.timestamp != 0, "OAPS: Proof does not exist");
        require(msg.sender == record.auditor, "OAPS: Only the auditor can revoke");
        require(!record.revoked, "OAPS: Proof already revoked");

        record.revoked = true;

        emit ProofRevoked(_proofHash, msg.sender, block.timestamp);

        return true;
    }

    /**
     * @notice Retrieves the full ProofRecord for a given hash.
     * @param _proofHash The proof hash to check.
     * @return ProofRecord The full record.
     */
    function verifyProof(bytes32 _proofHash) external view returns (ProofRecord memory) {
        return proofs[_proofHash];
    }

    /**
     * @dev Internal helper to recover the signer address from a hash and signature.
     */
    function _recoverSigner(bytes32 _hash, bytes memory _signature) internal pure returns (address) {
        require(_signature.length == 65, "OAPS: Invalid signature length");

        bytes32 r;
        bytes32 s;
        uint8 v;

        assembly {
            r := mload(add(_signature, 32))
            s := mload(add(_signature, 64))
            v := byte(0, mload(add(_signature, 96)))
        }

        if (v < 27) {
            v += 27;
        }
        require(v == 27 || v == 28, "OAPS: Invalid signature 'v' value");

        // Handle the Ethereum Signed Message prefix added by MetaMask/ethers.js
        bytes32 ethSignedMessageHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", _hash));
        
        return ecrecover(ethSignedMessageHash, v, r, s);
    }
}
