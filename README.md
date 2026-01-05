
A decentralized emergency grant protocol that automatically releases crisis funds to verified beneficiaries during declared emergencies. Built on Clarity smart contracts for the Stacks blockchain.

## Overview

ReliefX provides a transparent, automated system for managing emergency relief funds. Organizations can create grant pools, declare emergencies, and distribute funds to verified recipients based on predefined eligibility criteria. The protocol ensures accountability through on-chain verification and time-based release mechanisms.

## Core Features

### Grant Pool Management
- Create dedicated emergency fund pools with custom parameters
- Set maximum grant amounts per beneficiary
- Define pool duration and activation periods
- Track total funds available and distributed

### Emergency Declaration System
- Authorized administrators can declare active emergencies
- Time-bound emergency periods with automatic expiration
- Severity levels and categorical classification
- Geographic targeting capabilities

### Beneficiary Registration
- Individuals can register for emergency assistance
- Verification status tracking
- Multiple beneficiaries per emergency support
- Priority-based distribution queues

### Automated Fund Distribution
- Instant fund release upon approval
- Claim-based withdrawal system
- Prevents double-spending per emergency
- Transaction history and audit trails

### Administrative Controls
- Multi-admin support with role-based permissions
- Fund deposit and emergency pool top-ups
- Emergency deactivation capabilities
- Protocol parameter adjustments

## Technical Architecture

The smart contract implements:
- **Data Maps** for pools, emergencies, beneficiaries, and claims
- **STX token transfers** for transparent fund movement
- **Authorization checks** at every critical operation
- **State management** for pool and emergency lifecycles
- **Error handling** with descriptive error codes

## Security Features

- Owner-only administrative functions
- Verification requirements before fund release
- Single-claim enforcement per beneficiary per emergency
- Balance validation before distributions
- Pool capacity limits

## Use Cases

1. **Natural Disaster Relief**: Rapid fund distribution after earthquakes, floods, or hurricanes
2. **Medical Emergency Support**: Healthcare cost assistance during pandemics or health crises
3. **Economic Crisis Aid**: Financial support during market crashes or unemployment spikes
4. **Humanitarian Assistance**: Cross-border aid delivery without intermediaries
5. **Community Emergency Response**: Local crisis management and mutual aid networks

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
cd reliefx
clarinet check
```

### Running Tests

```bash
npm install
npm test
```

## Contract Functions

### Administrative Functions
- `create-grant-pool`: Initialize a new emergency fund pool
- `add-administrator`: Grant admin privileges to addresses
- `remove-administrator`: Revoke admin privileges
- `deposit-to-pool`: Add funds to existing pools

### Emergency Management
- `declare-emergency`: Activate an emergency event
- `deactivate-emergency`: Close an active emergency
- `update-emergency-status`: Modify emergency parameters

### Beneficiary Operations
- `register-beneficiary`: Sign up for emergency assistance
- `verify-beneficiary`: Admin approval of registrants
- `claim-grant`: Request fund disbursement
- `withdraw-grant`: Receive approved funds

### Query Functions
- `get-pool-info`: Retrieve pool details
- `get-emergency-status`: Check emergency state
- `get-beneficiary-info`: View registration data
- `has-claimed`: Verify claim status
- `is-administrator`: Check admin privileges

## Configuration

Edit `Clarinet.toml` to adjust:
- Contract deployment parameters
- Network settings (devnet/testnet/mainnet)
- Account configurations

## Development Workflow

1. Modify contract code in `contracts/emergency-grant-protocol.clar`
2. Run `clarinet check` to validate syntax
3. Write tests in `tests/emergency-grant-protocol.test.ts`
4. Execute `npm test` for verification
5. Deploy using `clarinet deploy`

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome. Please submit pull requests with comprehensive test coverage.

## Support

For issues, questions, or feature requests, please open a GitHub issue.
