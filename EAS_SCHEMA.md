Paste this exactly into the editor:

```markdown
# OAPS on EAS (Ethereum Attestation Service)

EAS is the public good infrastructure for making attestations on-chain. Instead of using the OAPS custom registry, auditors can publish their OAPS proofs directly to EAS.

This gives OAPS immediate compatibility with the entire EAS ecosystem (GraphQL indexers, Explorer, Passport, etc.) while keeping the custom registry as an optional optimized layer.

## The OAPS Schema

The OAPS schema mirrors the fields of the `ProofRecord` struct so it is fully compatible with the OAPS verifier.

**Schema String:**
```

bytes32 proofHash,string reportURI,bytes32 supersedes

```

**Field Descriptions:**
- `proofHash`: The keccak256 hash of the canonicalized OAPS proof JSON.
- `reportURI`: The IPFS/Arweave URI pointing to the audit report.
- `supersedes`: The proofHash of the previous audit (use `0x0000...0000` if this is a new audit).

## Registering the Schema

Run this command using the EAS CLI:

```bash
eas schema register \
  --schema "bytes32 proofHash,string reportURI,bytes32 supersedes" \
  --resolver 0x0000000000000000000000000000000000000000 \
  --revocable true
```

Save the returned Schema UID. This is the identifier for the OAPS schema on EAS.

Publishing an Attestation

Once the schema is registered, anyone can publish an OAPS proof using the EAS SDK:

```javascript
const { EAS, SchemaEncoder } = require("@ethereum-attestation-service/eas-sdk");

const eas = new EAS("0xC2679fBD37d54388Ce493F1DB75320D236e1815e"); // Sepolia EAS contract
eas.connect(signer);

const schemaEncoder = new SchemaEncoder("bytes32 proofHash,string reportURI,bytes32 supersedes");
const encodedData = schemaEncoder.encodeData([
    { name: "proofHash", value: proofHash, type: "bytes32" },
    { name: "reportURI", value: reportURI, type: "string" },
    { name: "supersedes", value: supersedes, type: "bytes32" }
]);

const tx = await eas.attest({
    schema: "0xYOUR_SCHEMA_UID",
    data: {
        recipient: auditorAddress,
        expirationTime: 0,
        revocable: true,
        data: encodedData,
    },
});

const newAttestationUID = await tx.wait();
console.log("Attestation published:", newAttestationUID);
```

Benefits of this Integration

1. Free Infrastructure: EAS covers all gas costs for publishing schema indexes and indexing.
2. Revocability: EAS has native revocation built in, matching the revokeProof function of the OAPS registry.
3. Interoperability: Any protocol already using EAS can read OAPS proofs without writing custom integration code.
4. Distribution: OAPS proofs appear on the official EAS Explorer, increasing visibility for auditors.


