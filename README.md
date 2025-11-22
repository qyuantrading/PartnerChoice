# PartnerChoice

A blockchain platform enabling takeover bid coordination and strategic partnership approvals through time-locked voting and competing proposal mechanisms on the Stacks blockchain.

## Overview

PartnerChoice is a decentralized governance smart contract built with Clarity that facilitates transparent decision-making for strategic partnerships and takeover bids. The platform implements a robust voting system with time-locked proposals, authorized voter management, and support for competing proposals targeting the same entity.

## Features

- **Time-Locked Voting**: Proposals have configurable voting periods between 1-30 days with automatic expiration
- **Authorized Voter System**: Weighted voting power assigned to authorized participants
- **Competing Proposals**: Multiple proposals can target the same entity simultaneously
- **Stakeholder Support**: Track stakeholder commitments and support for proposals
- **Proposal Lifecycle Management**: Create, vote, execute, and cancel proposals with proper access controls
- **Transparent Vote Tracking**: Individual vote records with voting power attribution
- **Flexible Proposal Types**: Support for both partnership and takeover bid proposals
- **Simple Majority Approval**: Proposals approved when votes-for exceed votes-against

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Minimum Voting Period**: 144 blocks (~1 day)
- **Maximum Voting Period**: 4320 blocks (~30 days)
- **Maximum Competing Proposals per Entity**: 10

### Block Time Assumptions
- Average block time: 10 minutes
- Blocks per day: ~144
- Blocks per 30 days: ~4,320

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 14+ (for testing)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PartnerChoice
```

2. Navigate to the contract directory:
```bash
cd PartnerChoice_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Authorize a Voter

Only the contract owner can authorize voters and assign voting power.

```clarity
(contract-call? .PartnerChoice authorize-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### 2. Create a Partnership Proposal

Authorized voters can create proposals with specified parameters.

```clarity
(contract-call? .PartnerChoice create-proposal
    "Strategic Partnership with TechCorp"
    "Proposal to establish a strategic partnership for joint product development and market expansion"
    "partnership"
    "TechCorp Inc"
    u5000000
    u288  ;; 2 days voting period
)
```

### 3. Create a Takeover Bid Proposal

```clarity
(contract-call? .PartnerChoice create-proposal
    "Acquisition of StartupXYZ"
    "Proposal to acquire 100% stake in StartupXYZ for strategic market positioning"
    "takeover"
    "StartupXYZ"
    u10000000
    u720  ;; 5 days voting period
)
```

### 4. Vote on a Proposal

Authorized voters can vote on active proposals before the voting period ends.

```clarity
;; Vote in favor (true = for, false = against)
(contract-call? .PartnerChoice vote-on-proposal u1 true)
```

### 5. Add Stakeholder Support

Stakeholders can signal their support and commitment to a proposal.

```clarity
(contract-call? .PartnerChoice add-stakeholder-support u1 u50000)
```

### 6. Execute a Proposal

After the voting period ends, anyone can execute the proposal to finalize results.

```clarity
(contract-call? .PartnerChoice execute-proposal u1)
```

### 7. Query Proposal Status

```clarity
(contract-call? .PartnerChoice get-proposal-status u1)
```

### 8. Check Competing Proposals

```clarity
(contract-call? .PartnerChoice get-competing-proposals "TechCorp Inc")
```

## Contract Functions Documentation

### Public Functions

#### authorize-voter
```clarity
(authorize-voter (voter principal) (voting-power uint))
```
- **Access**: Contract owner only
- **Description**: Authorizes a voter and assigns their voting power
- **Returns**: `(ok true)` on success

#### revoke-voter
```clarity
(revoke-voter (voter principal))
```
- **Access**: Contract owner only
- **Description**: Revokes voter authorization and sets voting power to 0
- **Returns**: `(ok true)` on success

#### create-proposal
```clarity
(create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 20))
    (target-entity (string-ascii 100))
    (offer-amount uint)
    (voting-duration uint))
```
- **Access**: Authorized voters only
- **Description**: Creates a new proposal for partnership or takeover
- **Requirements**:
  - Caller must be authorized voter
  - Voting duration must be between min-voting-period (144) and max-voting-period (4320)
- **Returns**: `(ok proposal-id)` on success

#### vote-on-proposal
```clarity
(vote-on-proposal (proposal-id uint) (vote-for bool))
```
- **Access**: Authorized voters only
- **Description**: Cast a vote on an active proposal
- **Requirements**:
  - Voter must be authorized
  - Proposal must be active
  - Voting period must not be expired
  - Voter must not have already voted
- **Returns**: `(ok true)` on success

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
- **Access**: Public (any caller)
- **Description**: Executes a proposal after voting period ends, determining approval status
- **Requirements**:
  - Proposal must be active
  - Voting period must be ended
  - Proposal must not already be executed
- **Returns**: `(ok {executed: bool, approved: bool})`

#### cancel-proposal
```clarity
(cancel-proposal (proposal-id uint))
```
- **Access**: Proposer or contract owner
- **Description**: Cancels an active proposal
- **Requirements**:
  - Caller must be proposer or contract owner
  - Proposal must be active
- **Returns**: `(ok true)` on success

#### add-stakeholder-support
```clarity
(add-stakeholder-support (proposal-id uint) (stake-amount uint))
```
- **Access**: Public (any caller)
- **Description**: Register stakeholder support for a proposal
- **Requirements**:
  - Proposal must be active
  - Voting period must not be expired
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Returns complete proposal details including votes, status, and metadata.

#### get-voter-info
```clarity
(get-voter-info (voter principal))
```
Returns voter's authorization status and voting power.

#### has-voted
```clarity
(has-voted (proposal-id uint) (voter principal))
```
Checks if a specific voter has voted on a proposal.

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns vote details for a specific voter on a proposal.

#### get-proposal-status
```clarity
(get-proposal-status (proposal-id uint))
```
Returns current status summary including active state, execution status, and vote counts.

#### get-proposal-count
```clarity
(get-proposal-count)
```
Returns the total number of proposals created.

#### is-voting-active
```clarity
(is-voting-active (proposal-id uint))
```
Checks if voting is currently active for a proposal.

#### get-competing-proposals
```clarity
(get-competing-proposals (target-entity (string-ascii 100)))
```
Returns list of proposal IDs targeting the same entity.

#### get-stakeholder-support
```clarity
(get-stakeholder-support (proposal-id uint) (stakeholder principal))
```
Returns stakeholder support information for a specific proposal.

#### is-authorized-voter
```clarity
(is-authorized-voter (voter principal))
```
Checks if a principal is an authorized voter.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-found | Proposal or resource not found |
| u102 | err-already-exists | Resource already exists (e.g., proposal already executed) |
| u103 | err-proposal-expired | Voting period has ended |
| u104 | err-proposal-not-expired | Voting period has not ended yet |
| u105 | err-already-voted | Voter has already voted on this proposal |
| u106 | err-invalid-proposal | Invalid proposal parameters |
| u107 | err-insufficient-approval | Proposal did not receive sufficient approval |
| u108 | err-proposal-not-active | Proposal is not active |
| u109 | err-invalid-duration | Voting duration outside allowed range |
| u110 | err-unauthorized | Caller is not authorized |

## Deployment Guide

### Deploy to Devnet

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .PartnerChoice authorize-voter tx-sender u100)
```

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Thoroughly test on testnet first

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment on Stacks explorer

## Security Notes

### Access Control
- **Owner Privileges**: Only the contract owner can authorize/revoke voters. Ensure the owner address is secured with a hardware wallet or multi-sig setup.
- **Voter Authorization**: All proposal creation and voting requires prior authorization. Carefully manage voter permissions.

### Voting Integrity
- **One Vote Per Voter**: The contract enforces one vote per voter per proposal to prevent double voting.
- **Time-Lock Protection**: Proposals cannot be executed before the voting period ends, and votes cannot be cast after expiration.
- **Immutable Votes**: Once cast, votes cannot be changed. Voters should carefully review before voting.

### Proposal Management
- **Cancellation Rights**: Both the proposer and contract owner can cancel active proposals. This provides flexibility but requires trusted operators.
- **Execution Finality**: Once executed, proposals cannot be re-executed or modified.
- **Approval Logic**: Uses simple majority (votes-for > votes-against). Consider if quorum requirements are needed for your use case.

### Best Practices
1. **Test Thoroughly**: Always test on devnet and testnet before mainnet deployment
2. **Audit Code**: Consider professional security audits before production use
3. **Monitor Activity**: Track proposal creation and voting patterns for anomalies
4. **Backup Data**: Maintain off-chain records of critical proposals
5. **Gradual Rollout**: Start with limited authorized voters and increase gradually
6. **Documentation**: Keep clear records of all authorized voters and their voting power rationale

### Known Limitations
- Maximum 10 competing proposals per target entity
- String length limits: title (100), description (500), proposal-type (20), target-entity (100)
- No built-in quorum requirements (can be added in future versions)
- No vote delegation mechanism
- Voting power changes don't affect already-cast votes

## Project Structure

```
PartnerChoice/
├── README.md
└── PartnerChoice_contract/
    ├── contracts/
    │   └── PartnerChoice.clar        # Main smart contract
    ├── settings/
    │   ├── Devnet.toml               # Devnet configuration
    │   ├── Testnet.toml              # Testnet configuration
    │   └── Mainnet.toml              # Mainnet configuration
    ├── Clarinet.toml                 # Clarinet project configuration
    ├── package.json                  # Node.js dependencies
    └── tsconfig.json                 # TypeScript configuration
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Changelog

### Version 1.0.0
- Initial release
- Time-locked voting mechanism
- Authorized voter system with weighted voting
- Competing proposals support
- Stakeholder support tracking
- Proposal lifecycle management (create, vote, execute, cancel)
