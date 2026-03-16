
## Overview

This platform enables creators to receive ongoing financial support from their community through on-chain donations. Every transaction is recorded transparently on the blockchain, ensuring accountability and trust between creators and their supporters.

## Core Features

### For Creators
- **Creator Profiles**: Register and maintain a verified presence on the platform
- **Donation Tracking**: Monitor all incoming contributions with complete transparency
- **Flexible Withdrawal**: Access accumulated funds at any time
- **Performance Metrics**: View total support received and active supporter count

### For Supporters
- **One-Time Contributions**: Make single donations to favorite creators
- **Recurring Support**: Set up automatic monthly donations
- **Contribution History**: Track all donations made across the platform
- **Cancellation Control**: Stop recurring donations whenever desired

### Platform Features
- **Transparent Operations**: All transactions recorded on-chain
- **Optional Service Fee**: Platform fee system for sustainability
- **Creator Discovery**: Browse and search registered creators
- **Donation Analytics**: View platform-wide statistics and trends

## Smart Contract Functions

### Creator Management
- `register-creator`: Register as a content creator on the platform
- `update-creator-info`: Modify creator profile details
- `withdraw-funds`: Transfer accumulated donations to creator wallet
- `get-creator-balance`: Check available donation balance

### Supporter Functions
- `make-donation`: Send a one-time contribution to a creator
- `setup-recurring-donation`: Establish monthly automatic donations
- `cancel-recurring-donation`: Stop ongoing support subscription
- `process-recurring-payment`: Execute scheduled monthly donation

### Analytics & Queries
- `get-creator-stats`: Retrieve creator performance metrics
- `get-supporter-history`: View complete donation history
- `get-platform-stats`: Access global platform statistics
- `calculate-platform-fee`: Determine fee amount for donations

## Technical Architecture

Built entirely in Clarity smart contract language for the Stacks blockchain. The system maintains several data structures:

- **Creator Registry**: Stores verified creator information and balances
- **Recurring Donations**: Manages subscription-based support arrangements
- **Donation Records**: Logs all contribution transactions
- **Platform Configuration**: Controls fees and operational parameters

## Security Model

- Principal-based authentication ensures only authorized actions
- Balance validation prevents overspending or invalid transfers
- Recurring donation timestamps prevent duplicate processing
- Error handling with descriptive codes for troubleshooting

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Development Setup

```bash
# Navigate to project
cd creator-support-platform

# Verify contract syntax
clarinet check

# Run test suite
npm test

# Launch Clarinet console for interaction
clarinet console
```

### Interacting with the Contract

**Register as Creator:**
```clarity
(contract-call? .creator-support register-creator "Artist Name" "Digital art and illustrations")
```

**Make a Donation:**
```clarity
(contract-call? .creator-support make-donation 'ST1CREATOR... u1000000)
```

**Setup Recurring Support:**
```clarity
(contract-call? .creator-support setup-recurring-donation 'ST1CREATOR... u500000)
```

## Configuration

The platform fee can be adjusted through the contract constants:
- `platform-fee-percentage`: Default 2.5% (u250 basis points)
- Minimum donation: 1 STX
- Recurring payment cycle: 30 days (configurable)

## Use Cases

1. **Independent Artists**: Receive ongoing support for digital art, music, or visual content
2. **Writers & Journalists**: Fund investigative reporting or creative writing projects
3. **Open Source Developers**: Sustain maintenance and development of community tools
4. **Content Creators**: Support podcasters, video producers, and educators
5. **Community Projects**: Fund local initiatives and collaborative endeavors

## Project Structure

```
creator-support-platform/
├── contracts/
│   └── creator-support.clar
├── tests/
│   └── creator-support.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

This project follows clean code principles with a focus on simplicity and correctness. All contributions should maintain syntactic validity and pass `clarinet check` verification.

## License

MIT License - Free to use and modify for any purpose.
