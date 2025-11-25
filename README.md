# ClimateDAO

A decentralized autonomous organization (DAO) smart contract that enables environmental organizations to collaboratively submit, vote on, and reward carbon offset methodology proposals. Built on the Stacks blockchain using Clarity.

## Overview

ClimateDAO facilitates a transparent and decentralized process for environmental organizations to propose and adopt carbon offset methodologies. Organizations can register, submit proposals with methodology documentation, vote on submissions from other organizations, and receive rewards when their proposals are approved by the coalition.

## Features

- **Organization Registry**: Environmental organizations can register and participate in the DAO governance process
- **Proposal Submission**: Registered organizations can submit carbon offset methodology proposals with IPFS hash references
- **Decentralized Voting**: Member organizations vote on proposals to determine adoption
- **Automated Approval Process**: Proposals are automatically approved based on vote thresholds and vote counts
- **Reward Distribution**: Approved proposals receive STX rewards that proposers can claim
- **Contract Funding**: Anyone can fund the contract to support the reward pool
- **Configurable Parameters**: Contract owner can adjust minimum vote requirements
- **Organization Management**: Contract owner can deactivate organizations if necessary

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Contract Architecture

The contract utilizes the following data structures:

**Data Variables**
- `proposal-counter`: Tracks the total number of proposals submitted
- `min-votes-for-approval`: Minimum votes required for proposal approval (default: 3)

**Data Maps**
- `organizations`: Stores registered organization details (name, active status, join date)
- `proposals`: Stores proposal information including votes, approval status, and metadata
- `votes`: Tracks individual organization votes on each proposal
- `rewards`: Manages reward allocation and claim status for approved proposals

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Resource not found |
| u102 | err-already-exists | Organization already registered |
| u103 | err-unauthorized | Caller is not authorized |
| u104 | err-already-voted | Organization has already voted on this proposal |
| u105 | err-proposal-closed | Proposal voting period has ended |
| u106 | err-insufficient-votes | Proposal does not meet minimum vote threshold |
| u107 | err-already-rewarded | Reward has already been claimed |
| u108 | err-not-approved | Proposal is not approved |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher, optional for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ClimateDAO
```

2. Navigate to the contract directory:
```bash
cd ClimateDAO_contract
```

3. Verify the installation:
```bash
clarinet --version
```

4. Check the contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register an Organization

```clarity
(contract-call? .ClimateDAO register-organization "Green Earth Coalition")
```

### 2. Submit a Methodology Proposal

```clarity
(contract-call? .ClimateDAO submit-proposal
    "Afforestation Carbon Sequestration Method"
    "A comprehensive methodology for measuring carbon sequestration through large-scale afforestation projects in degraded lands."
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### 3. Vote on a Proposal

Vote in favor of a proposal:
```clarity
(contract-call? .ClimateDAO vote-on-proposal u1 true)
```

Vote against a proposal:
```clarity
(contract-call? .ClimateDAO vote-on-proposal u1 false)
```

### 4. Close Proposal Voting

```clarity
(contract-call? .ClimateDAO close-proposal u1)
```

### 5. Set Reward for Approved Proposal (Owner Only)

```clarity
(contract-call? .ClimateDAO set-reward u1 u1000000)
```

### 6. Claim Reward (Proposer Only)

```clarity
(contract-call? .ClimateDAO claim-reward u1)
```

### 7. Fund the Contract

```clarity
(contract-call? .ClimateDAO fund-contract u5000000)
```

### 8. Query Organization Details

```clarity
(contract-call? .ClimateDAO get-organization 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 9. Get Proposal Information

```clarity
(contract-call? .ClimateDAO get-proposal u1)
```

### 10. Check Contract Balance

```clarity
(contract-call? .ClimateDAO get-contract-balance)
```

## Contract Functions Documentation

### Public Functions

#### `register-organization`
Registers an environmental organization to participate in the DAO.

**Parameters:**
- `name` (string-ascii 100): Organization name

**Returns:** `(response bool uint)`

**Errors:**
- `err-already-exists`: Organization already registered

---

#### `deactivate-organization`
Deactivates an organization (contract owner only).

**Parameters:**
- `org` (principal): Organization address to deactivate

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only`: Only contract owner can call this function
- `err-not-found`: Organization not found

---

#### `submit-proposal`
Submits a carbon offset methodology proposal.

**Parameters:**
- `title` (string-ascii 200): Proposal title
- `description` (string-utf8 500): Proposal description
- `methodology-hash` (buff 32): IPFS or similar hash of methodology documentation

**Returns:** `(response uint uint)` - Returns the new proposal ID

**Errors:**
- `err-unauthorized`: Caller is not an active organization

---

#### `vote-on-proposal`
Casts a vote on an open proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true for approval, false for rejection

**Returns:** `(response bool uint)`

**Errors:**
- `err-unauthorized`: Caller is not an active organization
- `err-not-found`: Proposal does not exist
- `err-proposal-closed`: Voting period has ended
- `err-already-voted`: Organization has already voted

---

#### `close-proposal`
Closes voting on a proposal and determines approval status.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to close

**Returns:** `(response bool uint)` - Returns approval status

**Errors:**
- `err-unauthorized`: Only proposer or contract owner can close
- `err-proposal-closed`: Proposal already closed
- `err-insufficient-votes`: Minimum vote threshold not met
- `err-not-found`: Proposal does not exist

**Requirements:**
- Minimum votes threshold must be met
- More votes for than against for approval

---

#### `set-reward`
Sets a reward amount for an approved proposal (contract owner only).

**Parameters:**
- `proposal-id` (uint): ID of the approved proposal
- `amount` (uint): Reward amount in microSTX

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only`: Only contract owner can set rewards
- `err-not-approved`: Proposal is not approved
- `err-already-rewarded`: Reward already set
- `err-not-found`: Proposal does not exist

---

#### `claim-reward`
Claims the reward for an approved proposal (proposer only).

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(response uint uint)` - Returns the claimed amount

**Errors:**
- `err-unauthorized`: Only the proposer can claim
- `err-not-approved`: Proposal is not approved
- `err-not-found`: Proposal or reward not found
- `err-already-rewarded`: Reward already claimed

---

#### `fund-contract`
Adds funds to the contract reward pool.

**Parameters:**
- `amount` (uint): Amount in microSTX to contribute

**Returns:** `(response bool uint)`

---

#### `set-min-votes`
Updates the minimum votes required for approval (contract owner only).

**Parameters:**
- `new-min` (uint): New minimum vote threshold

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only`: Only contract owner can update

---

### Read-Only Functions

#### `get-organization`
Retrieves organization details.

**Parameters:**
- `org` (principal): Organization address

**Returns:** `(optional {...})` - Organization data or none

---

#### `get-proposal`
Retrieves proposal details.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(optional {...})` - Proposal data or none

---

#### `has-voted`
Checks if an organization has voted on a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Organization address

**Returns:** `bool`

---

#### `get-vote`
Retrieves vote details.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Organization address

**Returns:** `(optional {...})` - Vote data or none

---

#### `get-reward`
Retrieves reward details for a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(optional {...})` - Reward data or none

---

#### `get-proposal-count`
Gets the total number of proposals submitted.

**Returns:** `(response uint uint)`

---

#### `get-min-votes`
Gets the current minimum votes required for approval.

**Returns:** `(response uint uint)`

---

#### `get-contract-balance`
Gets the contract's STX balance.

**Returns:** `(response uint uint)`

---

## Deployment Guide

### Local Deployment (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .ClimateDAO get-proposal-count)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment:
```bash
clarinet deployments check --network testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review the deployment plan:
```bash
clarinet deployments generate --network mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --network mainnet
```

4. Verify the contract on the Stacks Explorer

### Post-Deployment Steps

1. Fund the contract with initial STX for rewards:
```clarity
(contract-call? .ClimateDAO fund-contract u10000000)
```

2. Set the minimum votes threshold if needed:
```clarity
(contract-call? .ClimateDAO set-min-votes u5)
```

3. Share the contract address with environmental organizations for registration

## Security Notes

### Access Control

- **Contract Owner Privileges**: The contract owner can deactivate organizations, set rewards, adjust minimum vote requirements, and close proposals. Ensure the owner address is properly secured.
- **Organization Authorization**: Only registered and active organizations can submit proposals and vote.
- **Proposer Rights**: Only the original proposer can claim rewards for their approved proposals.

### Best Practices

1. **IPFS Hash Verification**: Always verify that the methodology-hash corresponds to legitimate documentation before voting.

2. **Voting Period**: Ensure adequate time for organizations to review proposals before closing. There is no automated time-based closure mechanism.

3. **Reward Funding**: Verify the contract has sufficient balance before setting rewards. The contract does not validate balance when setting rewards.

4. **Double Voting Prevention**: The contract prevents organizations from voting twice on the same proposal.

5. **Proposal Closure**: Only the proposer or contract owner can close proposals. Ensure proposals are closed in a timely manner.

### Known Considerations

- **No Time Locks**: Proposals can be closed immediately after submission if minimum votes are met. Consider implementing off-chain coordination for voting periods.

- **No Vote Changes**: Organizations cannot change their vote once cast. Ensure thorough review before voting.

- **Reward Distribution**: Rewards are transferred directly to the proposer upon claim. The contract must have sufficient balance at claim time.

- **Organization Deactivation**: Deactivating an organization does not revoke their existing votes or proposals.

- **Proposal Metadata**: Proposal titles and descriptions have length limits (200 and 500 characters respectively). Extended documentation should be referenced via the methodology-hash.

### Audit Status

This contract has not undergone a formal security audit. Users should conduct their own security review before deploying to mainnet or handling significant funds.

## License

This project is open source. Please refer to the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support, please open an issue in the repository.

---

**Version**: 1.0.0
**Contract**: ClimateDAO
**Blockchain**: Stacks
**Language**: Clarity 3