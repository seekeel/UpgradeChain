# UpgradeChain

Network upgrade orchestration via decentralized consensus

## Overview

UpgradeChain is a decentralized governance system built on the Stacks blockchain that enables communities to propose, vote on, and execute network upgrades through transparent and democratic consensus mechanisms. The smart contract provides a robust framework for managing protocol upgrades with configurable thresholds and weighted voting.

## Features

- **Decentralized Proposal System**: Authorized voters can create network upgrade proposals with detailed descriptions and upgrade hashes
- **Weighted Voting Mechanism**: Supports customizable voting weights for different participants
- **Configurable Governance Parameters**: Adjustable quorum and approval thresholds to suit community needs
- **Time-Bound Voting Periods**: Proposals have defined voting windows (approximately 2 weeks)
- **Proposal Lifecycle Management**: Complete workflow from creation through voting to execution
- **Authorization Controls**: Owner-managed voter authorization with weight assignment
- **Proposal Cancellation**: Proposers can cancel their own proposals before voting ends
- **Execution Safeguards**: Multiple validation checks ensure only approved proposals are executed
- **Transparent Vote Tracking**: All votes are recorded on-chain with full auditability

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Governance Parameters
- **Default Quorum Threshold**: 50% (configurable)
- **Default Approval Threshold**: 66% (configurable)
- **Voting Period**: 2,016 blocks (~2 weeks at 10 min/block)
- **Voting Weight**: Customizable per authorized voter

### Data Structures

#### Proposals
```clarity
{
  proposer: principal,
  title: (string-ascii 256),
  description: (string-utf8 1024),
  upgrade-hash: (buff 32),
  start-block: uint,
  end-block: uint,
  votes-for: uint,
  votes-against: uint,
  executed: bool,
  cancelled: bool
}
```

#### Votes
```clarity
{
  vote: bool,
  weight: uint
}
```

#### Authorized Voters
```clarity
{
  authorized: bool,
  weight: uint
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd UpgradeChain
```

2. Navigate to the contract directory:
```bash
cd UpgradeChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet --version
```

### Running Tests

```bash
clarinet test
```

### Local Development

Start a local Clarinet console:
```bash
clarinet console
```

Check the contract:
```bash
clarinet check
```

## Usage Examples

### Authorizing a Voter

Only the contract owner can authorize voters and assign voting weights:

```clarity
(contract-call? .UpgradeChain authorize-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u10)
```

### Creating a Proposal

Authorized voters can propose network upgrades:

```clarity
(contract-call? .UpgradeChain propose-upgrade
  "Upgrade Network to v2.0"
  u"This upgrade introduces improved consensus mechanisms and enhanced security features."
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Voting on a Proposal

Cast a vote (true for approval, false for rejection):

```clarity
;; Vote in favor
(contract-call? .UpgradeChain vote u1 true)

;; Vote against
(contract-call? .UpgradeChain vote u1 false)
```

### Executing an Approved Proposal

After the voting period ends and thresholds are met:

```clarity
(contract-call? .UpgradeChain execute-upgrade u1)
```

### Querying Proposal Status

```clarity
;; Get proposal details
(contract-call? .UpgradeChain get-proposal u1)

;; Check if proposal is active
(contract-call? .UpgradeChain is-proposal-active u1)

;; Check quorum status
(contract-call? .UpgradeChain has-reached-quorum u1)

;; Check approval status
(contract-call? .UpgradeChain has-reached-approval u1)
```

### Retrieving Governance Parameters

```clarity
(contract-call? .UpgradeChain get-governance-params)
```

## Contract Functions Documentation

### Public Functions

#### `authorize-voter`
**Parameters**: `voter (principal)`, `weight (uint)`
**Returns**: `(response bool uint)`
**Access**: Owner only
**Description**: Authorizes a voter to participate in governance with specified voting weight.

#### `revoke-voter`
**Parameters**: `voter (principal)`
**Returns**: `(response bool uint)`
**Access**: Owner only
**Description**: Revokes voter authorization and removes their voting rights.

#### `propose-upgrade`
**Parameters**: `title (string-ascii 256)`, `description (string-utf8 1024)`, `upgrade-hash (buff 32)`
**Returns**: `(response uint uint)`
**Access**: Authorized voters only
**Description**: Creates a new network upgrade proposal with automatic voting period calculation.

#### `vote`
**Parameters**: `proposal-id (uint)`, `vote-for (bool)`
**Returns**: `(response bool uint)`
**Access**: Authorized voters only
**Description**: Casts a weighted vote on an active proposal. Each voter can vote only once per proposal.

#### `execute-upgrade`
**Parameters**: `proposal-id (uint)`
**Returns**: `(response bool uint)`
**Access**: Public (with validation)
**Description**: Executes an approved proposal after voting period ends and thresholds are met.

#### `cancel-proposal`
**Parameters**: `proposal-id (uint)`
**Returns**: `(response bool uint)`
**Access**: Proposer only
**Description**: Cancels a proposal before the voting period ends.

#### `update-quorum-threshold`
**Parameters**: `new-threshold (uint)`
**Returns**: `(response bool uint)`
**Access**: Owner only
**Description**: Updates the minimum participation threshold (0-100).

#### `update-approval-threshold`
**Parameters**: `new-threshold (uint)`
**Returns**: `(response bool uint)`
**Access**: Owner only
**Description**: Updates the minimum approval percentage required (0-100).

### Read-Only Functions

#### `get-proposal`
**Parameters**: `proposal-id (uint)`
**Returns**: `(response {...} uint)`
**Description**: Retrieves complete proposal details.

#### `get-voter-info`
**Parameters**: `voter (principal)`
**Returns**: `(response {...} uint)`
**Description**: Returns voter authorization status and weight.

#### `get-vote`
**Parameters**: `proposal-id (uint)`, `voter (principal)`
**Returns**: `(response {...} uint)`
**Description**: Retrieves a specific vote record.

#### `has-reached-quorum`
**Parameters**: `proposal-id (uint)`
**Returns**: `bool`
**Description**: Checks if a proposal has reached the required participation threshold.

#### `has-reached-approval`
**Parameters**: `proposal-id (uint)`
**Returns**: `bool`
**Description**: Checks if a proposal has reached the required approval percentage.

#### `get-proposal-count`
**Parameters**: None
**Returns**: `(response uint uint)`
**Description**: Returns the total number of proposals created.

#### `get-governance-params`
**Parameters**: None
**Returns**: `(response {...} uint)`
**Description**: Returns current governance configuration parameters.

#### `is-proposal-active`
**Parameters**: `proposal-id (uint)`
**Returns**: `bool`
**Description**: Checks if a proposal is currently in the voting phase.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. Verify contract deployment on explorer
2. Authorize initial voters using `authorize-voter`
3. Configure governance parameters if defaults need adjustment
4. Announce contract address to community
5. Document the deployment transaction ID

## Security Notes

### Access Controls
- **Owner Privileges**: The contract owner has exclusive rights to authorize/revoke voters and modify governance parameters
- **Voter Authorization**: Only authorized voters can create proposals and cast votes
- **Proposer Rights**: Only the original proposer can cancel their own proposal

### Validation Checks
- Prevents double voting by the same address on a single proposal
- Ensures proposals cannot be executed before voting period ends
- Validates quorum and approval thresholds before execution
- Prevents execution of cancelled or already-executed proposals
- Enforces time-bound voting periods

### Best Practices

1. **Voter Authorization**: Carefully vet voters before authorization and assign appropriate weights
2. **Threshold Configuration**: Set quorum and approval thresholds that balance security with participation
3. **Proposal Review**: Thoroughly review upgrade hashes before voting
4. **Time Awareness**: Monitor block heights to ensure timely participation
5. **Upgrade Hash Verification**: Always verify upgrade hashes match the intended changes
6. **Testing**: Test all upgrade procedures on testnet before mainnet execution
7. **Owner Key Management**: Secure the contract owner's private keys with multi-signature or hardware wallets

### Known Limitations

- The `calculate-total-weight` function currently uses a simplified implementation (returns total voters count)
- For production use, consider implementing a more sophisticated weight calculation that sums all authorized voter weights
- Proposal data is stored on-chain, limiting description length to 1024 UTF-8 characters

### Audit Recommendations

Before production deployment, consider:
- Professional smart contract security audit
- Formal verification of critical functions
- Extended testnet operation period
- Community review of governance parameters
- Emergency response procedures documentation

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-already-voted | Voter has already cast a vote on this proposal |
| u103 | err-proposal-expired | Voting period has ended |
| u104 | err-proposal-not-passed | Proposal did not meet approval requirements |
| u105 | err-already-executed | Proposal has already been executed |
| u106 | err-not-authorized | Caller is not authorized for this operation |
| u107 | err-proposal-active | Operation not allowed while proposal is active |
| u108 | err-invalid-threshold | Threshold value must be between 0-100 |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation
- Check the Clarity language documentation

## Version History

- **v1.0.0**: Initial release with core governance functionality
  - Proposal creation and voting
  - Weighted voting system
  - Configurable governance parameters
  - Execution safeguards

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem.