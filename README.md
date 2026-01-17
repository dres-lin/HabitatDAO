# HabitatDAO

Conservation governance platform for protected area designation voting and habitat preservation decisions through stakeholder participation and expert oracle validation.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Architecture](#architecture)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [Testing](#testing)
- [License](#license)

## Overview

HabitatDAO is a decentralized autonomous organization built on the Stacks blockchain using Clarity smart contracts. The platform enables transparent, stakeholder-driven governance for environmental conservation decisions, specifically focused on designating and protecting natural habitats.

The system combines stake-weighted voting with expert oracle validation to ensure that conservation proposals are both democratically supported and scientifically sound.

## Features

### Stakeholder Management
- **Stake-Based Registration**: Users register as stakeholders by staking STX tokens
- **Voting Power**: Voting weight is proportional to staked amount
- **Flexible Staking**: Add additional stake or withdraw entirely
- **Active/Inactive Status**: Stakeholders can be deactivated upon withdrawal

### Expert Oracle System
- **Oracle Registration**: Contract owner can register conservation experts as oracles
- **Scientific Validation**: Oracles validate proposals with scores (0-100) and comments
- **Expertise Tracking**: Oracle credentials and validation history are recorded on-chain
- **Oracle Management**: Ability to deactivate oracles when needed

### Proposal Lifecycle
- **Protected Area Proposals**: Create proposals for new conservation areas
- **Detailed Metadata**: Track area name, size (hectares), and conservation type
- **Time-Bound Voting**: Configurable voting period (default ~10 days)
- **Status Tracking**: Proposals progress through defined states (Pending, Active, Approved, Rejected, Validated)

### Governance Mechanism
- **Stake-Weighted Voting**: Votes are weighted by stakeholder's staked amount
- **Quorum Requirements**: 30% participation threshold
- **Approval Threshold**: 60% approval required for passage
- **Oracle Enhancement**: Approved proposals can be elevated to "Validated" status with oracle endorsement

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Layer-2 Bitcoin blockchain |
| Language | Clarity | Non-Turing complete smart contract language |
| Version | 1.0.0 | Contract version |
| Voting Period | 1,440 blocks | Approximately 10 days (assuming 10-minute blocks) |
| Minimum Stake | 1,000,000 microSTX | 1 STX minimum to participate |
| Quorum | 30% | Minimum participation required |
| Approval Threshold | 60% | Votes needed to pass |

### Proposal Status Codes

| Code | Status | Description |
|------|--------|-------------|
| 0 | PENDING | Initial state (unused in current implementation) |
| 1 | ACTIVE | Voting is open |
| 2 | APPROVED | Passed voting but not oracle-validated |
| 3 | REJECTED | Failed to meet quorum or approval threshold |
| 4 | VALIDATED | Approved and validated by oracle |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks required permissions |
| u101 | ERR_ALREADY_REGISTERED | Stakeholder or oracle already exists |
| u102 | ERR_NOT_REGISTERED | Stakeholder not found or inactive |
| u103 | ERR_PROPOSAL_NOT_FOUND | Invalid proposal ID |
| u104 | ERR_PROPOSAL_NOT_ACTIVE | Proposal not in active voting state |
| u105 | ERR_ALREADY_VOTED | Duplicate vote attempt |
| u106 | ERR_VOTING_ENDED | Voting period has closed |
| u107 | ERR_VOTING_NOT_ENDED | Cannot finalize while voting active |
| u108 | ERR_INVALID_PROPOSAL | Proposal validation failed |
| u109 | ERR_NOT_ORACLE | Caller is not a registered oracle |
| u110 | ERR_ALREADY_VALIDATED | Oracle has already validated this proposal |
| u111 | ERR_INSUFFICIENT_STAKE | Stake amount below minimum |
| u112 | ERR_PROPOSAL_ALREADY_FINALIZED | Proposal already concluded |
| u113 | ERR_INVALID_INPUT | Invalid parameter provided |

## Architecture

```
+-------------------+     +-------------------+     +-------------------+
|   Stakeholders    |     |     Proposals     |     |      Oracles      |
+-------------------+     +-------------------+     +-------------------+
| - stake-amount    |     | - title           |     | - name            |
| - registration    |     | - description     |     | - expertise       |
| - is-active       |     | - area-name       |     | - is-active       |
+-------------------+     | - area-size       |     | - validations     |
         |                | - conservation    |     +-------------------+
         |                | - voting period   |              |
         v                | - votes for/      |              v
+-------------------+     |   against         |     +-------------------+
|      Votes        |     | - status          |     | Oracle Validations|
+-------------------+     | - oracle-validated|     +-------------------+
| - proposal-id     |     +-------------------+     | - proposal-id     |
| - voter           |                               | - oracle          |
| - vote (bool)     |                               | - is-valid        |
| - vote-weight     |                               | - score           |
| - vote-block      |                               | - comments        |
+-------------------+                               +-------------------+
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/HabitatDAO.git
cd HabitatDAO
```

2. Install dependencies:
```bash
cd HabitatDAO_contract
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage

### Starting a Local Development Environment

Launch the Clarinet console for interactive testing:

```bash
cd HabitatDAO_contract
clarinet console
```

### Example Workflows

#### 1. Register as a Stakeholder

```clarity
;; Register with 10 STX stake (10,000,000 microSTX)
(contract-call? .HabitatDAO register-stakeholder u10000000)
```

#### 2. Create a Conservation Proposal

```clarity
;; Create a proposal for a new protected forest area
(contract-call? .HabitatDAO create-proposal
    "Amazon Rainforest Sector 7"
    "Proposal to designate 5000 hectares of primary rainforest as a protected conservation area. This region contains critical habitat for endangered species."
    "Amazon Basin Sector 7"
    u5000
    "Primary Rainforest"
)
```

#### 3. Cast a Vote

```clarity
;; Vote in favor of proposal #1
(contract-call? .HabitatDAO cast-vote u1 true)

;; Vote against proposal #1
(contract-call? .HabitatDAO cast-vote u1 false)
```

#### 4. Oracle Validation (Owner registers oracle first)

```clarity
;; Owner registers an oracle
(contract-call? .HabitatDAO register-oracle
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "Dr. Jane Smith"
    "Marine Biology and Coastal Ecosystems"
)

;; Oracle validates a proposal
(contract-call? .HabitatDAO validate-proposal
    u1
    true
    u85
    "Proposal meets scientific criteria for habitat protection. Biodiversity assessment confirms presence of endangered species."
)
```

#### 5. Finalize a Proposal

```clarity
;; After voting period ends, finalize the proposal
(contract-call? .HabitatDAO finalize-proposal u1)
```

#### 6. Query Contract State

```clarity
;; Get proposal details
(contract-call? .HabitatDAO get-proposal u1)

;; Check voting status
(contract-call? .HabitatDAO get-voting-status u1)

;; Get stakeholder information
(contract-call? .HabitatDAO get-stakeholder 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get contract configuration
(contract-call? .HabitatDAO get-config)
```

## Contract Functions

### Stakeholder Management

| Function | Type | Description |
|----------|------|-------------|
| `register-stakeholder (stake uint)` | Public | Register as stakeholder with STX stake |
| `add-stake (amount uint)` | Public | Add additional stake to increase voting power |
| `withdraw-stake` | Public | Withdraw all stake and deactivate account |

### Oracle Management

| Function | Type | Description |
|----------|------|-------------|
| `register-oracle (oracle-address principal) (name string-ascii) (expertise string-ascii)` | Public | Register a new oracle (owner only) |
| `deactivate-oracle (oracle-address principal)` | Public | Deactivate an oracle (owner only) |

### Proposal Management

| Function | Type | Description |
|----------|------|-------------|
| `create-proposal (title string-ascii) (description string-ascii) (area-name string-ascii) (area-size-hectares uint) (conservation-type string-ascii)` | Public | Create new protected area proposal |
| `cast-vote (proposal-id uint) (vote-for bool)` | Public | Cast weighted vote on proposal |
| `validate-proposal (proposal-id uint) (is-valid bool) (score uint) (comments string-ascii)` | Public | Oracle validates proposal (oracle only) |
| `finalize-proposal (proposal-id uint)` | Public | Finalize proposal after voting ends |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-proposal (proposal-id uint)` | Optional tuple | Get proposal details |
| `get-stakeholder (account principal)` | Optional tuple | Get stakeholder info |
| `get-oracle (account principal)` | Optional tuple | Get oracle info |
| `get-vote (proposal-id uint) (voter principal)` | Optional tuple | Get specific vote |
| `get-oracle-validation (proposal-id uint) (oracle principal)` | Optional tuple | Get oracle validation |
| `get-total-stakeholders` | uint | Total registered stakeholders |
| `get-total-staked` | uint | Total STX staked |
| `get-proposal-count` | uint | Number of proposals created |
| `check-is-stakeholder (account principal)` | bool | Check stakeholder status |
| `check-is-oracle (account principal)` | bool | Check oracle status |
| `get-voting-status (proposal-id uint)` | tuple | Get comprehensive voting status |
| `get-config` | tuple | Get contract configuration |

## Deployment Guide

### Testnet Deployment

1. Configure your deployment wallet in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration

2. Ensure sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Register initial oracles (as contract owner):
```clarity
(contract-call? .HabitatDAO register-oracle
    'SP_ORACLE_ADDRESS
    "Expert Name"
    "Area of Expertise"
)
```

2. Verify contract configuration:
```clarity
(contract-call? .HabitatDAO get-config)
```

## Security Considerations

### Access Control

- **Contract Owner**: Only the deployer can register/deactivate oracles
- **Stakeholders**: Must stake minimum amount to participate
- **Oracles**: Only registered, active oracles can validate proposals
- **Voting**: One vote per stakeholder per proposal, no vote changes allowed

### Economic Security

- **Stake Requirements**: Minimum stake prevents Sybil attacks
- **Stake-Weighted Voting**: Larger stakeholders have more influence but more at risk
- **Quorum Requirements**: Prevents low-participation manipulation

### Voting Integrity

- **Time-Locked Voting**: Fixed voting period prevents manipulation
- **Immutable Votes**: Votes cannot be changed once cast
- **Block-Based Timing**: Uses block height for tamper-resistant timing

### Known Limitations

1. **Single Oracle Validation**: Currently only the last oracle validation is stored per proposal
2. **No Vote Delegation**: Stakeholders cannot delegate voting power
3. **Fixed Parameters**: Voting parameters are constants, not upgradeable
4. **Stake Lock**: No time-lock on stake withdrawal (could vote then immediately withdraw)

### Recommendations

- Conduct thorough testing before mainnet deployment
- Consider implementing multi-oracle validation requirements
- Add stake lockup periods aligned with voting cycles
- Implement emergency pause functionality for critical situations
- Regular security audits for production deployments

## Testing

Run the test suite:

```bash
cd HabitatDAO_contract
npm test
```

Or using Clarinet directly:

```bash
clarinet test
```

### Test Coverage

Tests should cover:
- Stakeholder registration and stake management
- Oracle registration and validation
- Proposal creation and voting
- Quorum and approval threshold calculations
- Edge cases and error conditions

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit changes (`git commit -am 'Add new feature'`)
4. Push to branch (`git push origin feature/improvement`)
5. Open a Pull Request

## License

This project is licensed under the MIT License. See LICENSE file for details.

---

Built with Clarity on Stacks for transparent conservation governance.
