```markdown
# OAPS Integration Guide

**Open Audit Proof Standard (OAPS)** is a protocol for cryptographically verifying the existence and integrity of smart contract audits.

This guide explains how a DeFi protocol, dApp, or wallet can integrate OAPS to display a verifiable "Audit Badge" to their users.

## Why Integrate OAPS?

- **Trustless Verification:** Anyone can verify the proof without trusting the OAPS organization, you, or the auditor.
- **Zero Maintenance:** You don't need to host audit PDFs. You only need the `proofHash`.
- **Non-Custodial:** Users don't need to connect a wallet to verify a proof.

## The 4 Integration Options

### Option 1: The "Verify Now" Link (Easiest)
If you have an audit and know its `proofHash`, simply link to our hosted verifier.

```html
<a href="https://oaps-signer-dapp.vercel.app/verifier.html?hash=0xYOUR_PROOF_HASH" target="_blank">
    🛡️ Verify Audit on OAPS
</a>
```

Option 2: The Embeddable Iframe Widget (Recommended)

Embed the OAPS verifier directly into your website. It will render without headers or footers, blending natively into your UI.

```html
<iframe 
    src="https://oaps-signer-dapp.vercel.app/verifier.html?hash=0xYOUR_PROOF_HASH&embed=true" 
    width="100%" 
    height="400" 
    style="border:none; border-radius:12px; overflow:hidden;" 
    title="OAPS Audit Verifier">
</iframe>
```

Option 3: The "Quick Verify" Search Box

Add a small form on your website where users can paste a proof hash to verify it themselves. Useful for "Trust Centers" or "Security" pages.

```html
<div style="padding: 20px; border-radius: 8px; background: #111; color: white;">
    <h4>🔍 Verify an Audit</h4>
    <input type="text" id="oapsHashInput" placeholder="0x..." style="padding: 10px; width: 70%;" />
    <button onclick="window.location.href='https://oaps-signer-dapp.vercel.app/verifier.html?hash=' + document.getElementById('oapsHashInput').value" style="padding: 10px; cursor: pointer;">
        Verify
    </button>
</div>
```

Option 4: The API (Advanced / Backend)

If you want to display the audit data directly on your site (e.g., "Audited by Certik on 2025-01-01"), you can query the OAPS Registry directly.

Network: Sepolia (Testnet) / Ethereum (Mainnet - coming soon)
Registry Address: 0xE2b894dC39DA79331c99B509cF70A4a470323217
ABI Method: verifyProof(bytes32 _proofHash)

Example (JavaScript / ethers.js)

```javascript
const { ethers } = require("ethers");

const REGISTRY_ADDRESS = "0xE2b894dC39DA79331c99B509cF70A4a470323217";
const RPC_URL = "https://ethereum-sepolia-rpc.publicnode.com";
const ABI = [
    "function verifyProof(bytes32 _proofHash) external view returns (tuple(address auditor, uint256 timestamp, string reportURI, bytes32 supersedes, bool revoked))"
];

async function checkAudit(proofHash) {
    const provider = new ethers.providers.JsonRpcProvider(RPC_URL);
    const contract = new ethers.Contract(REGISTRY_ADDRESS, ABI, provider);

    try {
        const record = await contract.verifyProof(proofHash);

        if (record.timestamp.toString() === "0") {
            console.log("❌ Proof not found.");
            return null;
        }

        if (record.revoked) {
            console.log("⚠️ Proof has been revoked.");
            return null;
        }

        console.log("✅ Proof Verified!");
        console.log("Auditor:", record.auditor);
        console.log("Report URI:", record.reportURI);
        console.log("Timestamp:", new Date(Number(record.timestamp) * 1000).toISOString());

        return record;
    } catch (error) {
        console.error("Error querying registry:", error);
        return null;
    }
}
```

Frequently Asked Questions

Q: Do I need to pay gas to verify a proof?
No. Verifying a proof is a view function (read-only). It costs zero gas.

Q: Do my users need MetaMask to verify?
No. The hosted verifier and the API use a public RPC node to read the blockchain. No wallet connection is required.

Q: What happens if the auditor revokes the proof?
The verifyProof call will return revoked: true. The hosted verifier will display a red warning banner. You should handle this in your UI by hiding the "Audited" badge if a proof is revoked.

Q: How do I generate a proofHash?
Use the OAPS Proof Builder at oaps-signer-dapp.vercel.app to generate and register a proof.

```
