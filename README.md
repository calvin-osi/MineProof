# MineProof

A Clarity smart contract for tokenizing mineral batches with on-chain origin verification, ensuring ethical sourcing and transparency in the mineral supply chain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

MineProof provides a decentralized solution for tracking mineral batches from extraction to final delivery. Each mineral batch is represented as a unique Non-Fungible Token (NFT) on the Stacks blockchain, enabling immutable provenance tracking, third-party verification, and complete chain of custody management.

The system addresses critical challenges in mineral supply chains including:
- Origin authenticity verification
- Ethical sourcing compliance
- Supply chain transparency
- Ownership transfer tracking

## Features

### NFT-Based Batch Tokenization
- Each mineral batch is minted as a unique NFT
- Immutable association between token and batch metadata
- Standard NFT transfer capabilities

### Multi-Stage Verification System
- Authorized verifier management by contract owner
- Independent third-party verification of batch origins
- Verification timestamps recorded on-chain
- Batch rejection capability for non-compliant batches

### Comprehensive Batch Tracking
- Mineral type, weight, and origin details
- Extraction date and mine location
- Custom metadata URI support
- Five-stage status lifecycle:
  - Registered (1)
  - Verified (2)
  - In Transit (3)
  - Delivered (4)
  - Rejected (5)

### Chain of Custody Management
- Complete transfer history for each batch
- Timestamped custody records with notes
- Traceable ownership lineage
- Indexed custody entries for efficient retrieval

### Access Control
- Contract owner privileges for verifier management
- Batch owner restrictions for transfers and updates
- Verifier-only batch verification and rejection

## Technical Specifications

| Property | Value |
|----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Contract Version | 1.0.0 |
| Token Type | Non-Fungible Token (NFT) |

### Data Structures

**Batch Record:**
```clarity
{
    mineral-type: (string-ascii 64),
    weight-kg: uint,
    origin-mine: (string-ascii 128),
    origin-country: (string-ascii 64),
    extraction-date: uint,
    owner: principal,
    status: uint,
    verified: bool,
    verifier: (optional principal),
    verification-date: (optional uint),
    metadata-uri: (string-ascii 256)
}
```

**Custody Entry:**
```clarity
{
    from: principal,
    to: principal,
    timestamp: uint,
    notes: (string-ascii 256)
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not the contract owner |
| u101 | err-not-found | Batch ID does not exist |
| u102 | err-unauthorized | Caller is not authorized for this action |
| u103 | err-already-verified | Batch has already been verified |
| u104 | err-invalid-status | Invalid status value provided |
| u105 | err-already-exists | Resource already exists |
| u106 | err-not-verifier | Caller is not an authorized verifier |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16+ (for testing utilities)
- Git

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/MineProof.git
cd MineProof
```

2. Navigate to the contract directory:
```bash
cd MineProof_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run the test console:
```bash
clarinet console
```

## Usage Examples

### Registering a New Mineral Batch

```clarity
(contract-call? .MineProof register-batch
    "Gold"
    u1000
    "Sunrise Mine"
    "Canada"
    u1704067200
    "ipfs://QmXyZ..."
)
;; Returns: (ok u1)
```

### Adding an Authorized Verifier

```clarity
;; Only contract owner can execute
(contract-call? .MineProof add-verifier 'ST1VERIFIER...)
;; Returns: (ok true)
```

### Verifying a Batch

```clarity
;; Only authorized verifiers can execute
(contract-call? .MineProof verify-batch u1)
;; Returns: (ok true)
```

### Transferring Batch Ownership

```clarity
;; Only current batch owner can execute
(contract-call? .MineProof transfer-batch
    u1
    'ST2NEWOWNER...
    "Transfer to processing facility"
)
;; Returns: (ok true)
```

### Querying Batch Information

```clarity
;; Get complete batch details
(contract-call? .MineProof get-batch u1)

;; Check verification status
(contract-call? .MineProof is-batch-verified u1)

;; Get custody transfer history
(contract-call? .MineProof get-custody-entry u1 u0)

;; Get total registered batches
(contract-call? .MineProof get-batch-count)
```

### Updating Batch Status

```clarity
;; Update to "Delivered" status
(contract-call? .MineProof update-status u1 u4)
;; Returns: (ok true)
```

## Contract Functions

### Public Functions

#### register-batch
Registers a new mineral batch and mints an NFT.

**Parameters:**
- `mineral-type` (string-ascii 64): Type of mineral
- `weight-kg` (uint): Weight in kilograms
- `origin-mine` (string-ascii 128): Name of the mine
- `origin-country` (string-ascii 64): Country of origin
- `extraction-date` (uint): Unix timestamp of extraction
- `metadata-uri` (string-ascii 256): URI to additional metadata

**Returns:** `(ok uint)` - The new batch ID

---

#### add-verifier
Adds an address as an authorized verifier.

**Parameters:**
- `verifier-address` (principal): Address to authorize

**Returns:** `(ok true)`

**Access:** Contract owner only

---

#### remove-verifier
Removes an address from authorized verifiers.

**Parameters:**
- `verifier-address` (principal): Address to remove

**Returns:** `(ok true)`

**Access:** Contract owner only

---

#### verify-batch
Verifies a batch's origin authenticity.

**Parameters:**
- `batch-id` (uint): ID of the batch to verify

**Returns:** `(ok true)`

**Access:** Authorized verifiers only

---

#### reject-batch
Rejects a batch that fails verification.

**Parameters:**
- `batch-id` (uint): ID of the batch to reject

**Returns:** `(ok true)`

**Access:** Authorized verifiers only

---

#### transfer-batch
Transfers batch ownership to a new address.

**Parameters:**
- `batch-id` (uint): ID of the batch
- `new-owner` (principal): New owner address
- `notes` (string-ascii 256): Transfer notes

**Returns:** `(ok true)`

**Access:** Current batch owner only

---

#### update-status
Updates the status of a batch.

**Parameters:**
- `batch-id` (uint): ID of the batch
- `new-status` (uint): New status (1-5)

**Returns:** `(ok true)`

**Access:** Current batch owner only

---

#### update-metadata
Updates the metadata URI of a batch.

**Parameters:**
- `batch-id` (uint): ID of the batch
- `new-uri` (string-ascii 256): New metadata URI

**Returns:** `(ok true)`

**Access:** Current batch owner only

---

### Read-Only Functions

#### get-batch
Returns complete batch information.

**Parameters:**
- `batch-id` (uint)

**Returns:** `(optional {...})` - Batch data or none

---

#### get-batch-owner
Returns the NFT owner of a batch.

**Parameters:**
- `batch-id` (uint)

**Returns:** `(optional principal)`

---

#### is-verifier
Checks if an address is an authorized verifier.

**Parameters:**
- `address` (principal)

**Returns:** `bool`

---

#### get-batch-count
Returns the total number of registered batches.

**Returns:** `uint`

---

#### get-custody-entry
Returns a specific custody history entry.

**Parameters:**
- `batch-id` (uint)
- `index` (uint)

**Returns:** `(optional {...})` - Custody entry or none

---

#### get-custody-count
Returns the number of custody transfers for a batch.

**Parameters:**
- `batch-id` (uint)

**Returns:** `uint`

---

#### is-batch-verified
Checks if a batch is verified.

**Parameters:**
- `batch-id` (uint)

**Returns:** `bool`

---

#### get-batch-status
Returns the current status of a batch.

**Parameters:**
- `batch-id` (uint)

**Returns:** `(optional uint)`

---

#### get-verification-info
Returns verification details for a batch.

**Parameters:**
- `batch-id` (uint)

**Returns:** `(optional {verified, verifier, verification-date})`

---

#### get-contract-owner
Returns the contract owner address.

**Returns:** `principal`

## Deployment Guide

### Testnet Deployment

1. Configure your deployment wallet in Clarinet:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Note the deployed contract address for integration.

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully
4. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. **Add Initial Verifiers:**
   ```clarity
   (contract-call? .MineProof add-verifier 'SP1VERIFIER...)
   ```

2. **Register Test Batch:**
   Verify functionality with a test registration.

3. **Monitor Events:**
   Use Stacks Explorer or Hiro API to monitor contract activity.

### Integration with Frontend

Use the [@stacks/transactions](https://www.npmjs.com/package/@stacks/transactions) library:

```javascript
import { makeContractCall, broadcastTransaction } from '@stacks/transactions';

const txOptions = {
  contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
  contractName: 'MineProof',
  functionName: 'register-batch',
  functionArgs: [
    stringAsciiCV('Gold'),
    uintCV(1000),
    stringAsciiCV('Sunrise Mine'),
    stringAsciiCV('Canada'),
    uintCV(1704067200),
    stringAsciiCV('ipfs://QmXyZ...')
  ],
  senderKey: privateKey,
  network: 'testnet',
};

const transaction = await makeContractCall(txOptions);
const broadcastResponse = await broadcastTransaction(transaction);
```

## Security Notes

### Access Control
- The contract owner is set at deployment and cannot be changed
- Only the contract owner can manage verifiers
- Batch operations are restricted to current owners
- Verifier status can be revoked at any time

### Verification Integrity
- Once a batch is verified, it cannot be re-verified
- Verification timestamps use block height for immutability
- Rejected batches cannot be subsequently verified

### Data Immutability
- NFT minting creates permanent on-chain record
- Custody history entries are append-only
- Batch registration data cannot be modified (only metadata URI)

### Best Practices
- Validate all input parameters before contract calls
- Store sensitive batch details off-chain, referenced by metadata URI
- Implement multi-signature wallets for verifier accounts
- Regularly audit verifier list and remove inactive accounts
- Use secure key management for contract owner account

### Known Limitations
- String fields have maximum length constraints
- Status values are limited to predefined constants (1-5)
- No bulk operations for batch registration
- Custody history must be queried entry by entry

### Audit Recommendations
- Conduct formal security audit before mainnet deployment
- Test all error conditions and edge cases
- Verify access control on all public functions
- Review integration code for proper error handling

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

## Contributing

Contributions are welcome. Please submit issues and pull requests on the project repository.

## Support

For questions or support, please open an issue on the GitHub repository.
