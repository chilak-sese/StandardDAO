# StandardDAO

A decentralized autonomous organization (DAO) smart contract for managing technical specifications, proposals, and community governance on the Stacks blockchain.

## Overview

StandardDAO enables communities to collaboratively develop, vote on, and adopt technical specifications through a transparent governance process. The contract provides a comprehensive framework for member management, proposal creation, voting mechanisms, and specification tracking using the Clarity smart contract language.

## Features

- **Member Management**: Add and remove DAO members with customizable voting power
- **Specification Submission**: Submit technical specifications with IPFS hash storage
- **Specification Endorsement**: Community members can endorse submitted specifications
- **Proposal System**: Create proposals for governance decisions and specification adoption
- **Weighted Voting**: Vote on proposals with member-specific voting power
- **Configurable Governance**: Adjustable voting periods, quorum, and approval thresholds
- **Proposal Execution**: Automatic specification status updates upon successful proposal execution
- **Transparent Tracking**: Complete audit trail of proposals, votes, and specifications

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Contract Name**: StandardDAO
- **Version**: 1.0.0
- **Default Voting Period**: 1440 blocks (approximately 10 days)
- **Default Quorum Threshold**: 50%
- **Default Approval Threshold**: 66%

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for contract interaction

## Installation

### 1. Clone the Repository

```bash
git clone <repository-url>
cd StandardDAO
```

### 2. Install Clarinet

Follow the [official Clarinet installation guide](https://docs.hiro.so/clarinet/getting-started).

For macOS:
```bash
brew install clarinet
```

For Linux/Windows, download from the releases page.

### 3. Install Dependencies

```bash
cd StandardDAO_contract
npm install
```

### 4. Verify Installation

```bash
clarinet --version
```

## Project Structure

```
StandardDAO/
├── README.md
└── StandardDAO_contract/
    ├── Clarinet.toml           # Project configuration
    ├── contracts/
    │   └── StandardDAO.clar    # Main DAO contract
    ├── settings/
    │   ├── Devnet.toml         # Development network settings
    │   ├── Testnet.toml        # Testnet configuration
    │   └── Mainnet.toml        # Mainnet configuration
    ├── package.json
    └── tsconfig.json
```

## Usage

### Testing the Contract

Start the Clarinet console to interact with the contract:

```bash
cd StandardDAO_contract
clarinet console
```

### Initialize the Contract

The contract owner must initialize the contract before use:

```clarity
(contract-call? .StandardDAO initialize)
```

### Adding Members

Add a new member with voting power:

```clarity
(contract-call? .StandardDAO add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u10)
```

### Submitting a Specification

Submit a technical specification with IPFS hash:

```clarity
(contract-call? .StandardDAO submit-specification
  "API Standard v1.0"
  "QmX7kH3VYzZqN8WvJZQ2K1sP9MnR4dY6tL3bF8cA5eW2vN")
```

### Endorsing a Specification

Endorse a submitted specification:

```clarity
(contract-call? .StandardDAO endorse-specification u1)
```

### Creating a Proposal

Create a governance proposal:

```clarity
(contract-call? .StandardDAO create-proposal
  "Adopt API Standard v1.0"
  "This proposal seeks to adopt the API standard as the official specification"
  (some u1))
```

### Voting on a Proposal

Cast a vote on an active proposal:

```clarity
(contract-call? .StandardDAO vote-on-proposal u1 true)
```

### Executing a Proposal

Execute a passed proposal after the voting period ends:

```clarity
(contract-call? .StandardDAO execute-proposal u1)
```

## Contract Functions

### Public Functions

#### Member Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `initialize` | None | Initialize contract and add owner as first member |
| `add-member` | `new-member: principal`, `voting-power: uint` | Add a new DAO member with specified voting power |
| `remove-member` | `member: principal` | Remove a member from the DAO (owner only) |

#### Specification Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-specification` | `title: string-ascii`, `ipfs-hash: string-ascii` | Submit a new technical specification |
| `endorse-specification` | `spec-id: uint` | Endorse an existing specification |

#### Proposal Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii`, `description: string-utf8`, `specification-id: optional uint` | Create a new governance proposal |
| `vote-on-proposal` | `proposal-id: uint`, `vote-yes: bool` | Vote on an active proposal |
| `execute-proposal` | `proposal-id: uint` | Execute a passed proposal after voting ends |
| `cancel-proposal` | `proposal-id: uint` | Cancel a proposal (proposer only) |

#### Governance Configuration

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-voting-period` | `new-period: uint` | Update the voting period in blocks (owner only) |
| `update-quorum-threshold` | `new-threshold: uint` | Update quorum threshold percentage (owner only) |
| `update-approval-threshold` | `new-threshold: uint` | Update approval threshold percentage (owner only) |

### Read-Only Functions

| Function | Parameters | Return Type | Description |
|----------|------------|-------------|-------------|
| `is-member` | `account: principal` | `bool` | Check if account is a DAO member |
| `get-voting-power` | `account: principal` | `uint` | Get voting power for an account |
| `get-proposal` | `proposal-id: uint` | `optional proposal` | Get proposal details |
| `get-specification` | `spec-id: uint` | `optional specification` | Get specification details |
| `get-vote` | `proposal-id: uint`, `voter: principal` | `optional vote` | Get vote details |
| `has-voted` | `proposal-id: uint`, `voter: principal` | `bool` | Check if account has voted |
| `get-proposal-count` | None | `uint` | Get total number of proposals |
| `get-specification-count` | None | `uint` | Get total number of specifications |
| `get-voting-period` | None | `uint` | Get current voting period |
| `get-quorum-threshold` | None | `uint` | Get current quorum threshold |
| `get-approval-threshold` | None | `uint` | Get current approval threshold |
| `is-specification-endorsed` | `spec-id: uint`, `endorser: principal` | `bool` | Check if specification is endorsed by account |
| `get-proposal-status` | `proposal-id: uint` | `status object` | Get comprehensive proposal status |

## Data Structures

### Proposal

```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-utf8 500),
  specification-id: (optional uint),
  start-block: uint,
  end-block: uint,
  yes-votes: uint,
  no-votes: uint,
  executed: bool,
  cancelled: bool
}
```

### Specification

```clarity
{
  title: (string-ascii 100),
  ipfs-hash: (string-ascii 64),
  proposer: principal,
  adoption-status: (string-ascii 20),
  created-at: uint,
  proposal-id: (optional uint)
}
```

### Vote

```clarity
{
  vote: bool,
  voting-power: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner privileges |
| u101 | `err-not-member` | Caller is not a DAO member |
| u102 | `err-already-voted` | Member has already voted on this proposal |
| u103 | `err-proposal-not-found` | Proposal does not exist |
| u104 | `err-proposal-expired` | Voting period has ended |
| u105 | `err-proposal-not-ended` | Voting period has not ended yet |
| u106 | `err-proposal-already-executed` | Proposal has already been executed |
| u107 | `err-insufficient-votes` | Proposal did not meet approval threshold |
| u108 | `err-invalid-specification` | Specification is invalid or not found |
| u109 | `err-specification-exists` | Specification already exists |

## Deployment

### Local Development (Devnet)

1. Start the local development environment:

```bash
clarinet integrate
```

2. Deploy the contract:

```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Deploy to mainnet (ensure you have sufficient STX for deployment):

```bash
clarinet deploy --mainnet
```

**Warning**: Always thoroughly test on devnet and testnet before deploying to mainnet.

## Security Considerations

### Access Control

- The contract owner has exclusive rights to remove members and update governance parameters
- Members must be explicitly added before they can participate
- Only the proposer can cancel their own proposal

### Voting Security

- Each member can vote only once per proposal
- Votes cannot be changed after submission
- Voting power is locked at the time of vote casting

### Proposal Execution

- Proposals can only be executed after the voting period ends
- Executed proposals cannot be re-executed
- Approval threshold must be met for execution to succeed

### Best Practices

1. **Initialize First**: Always call `initialize()` immediately after deployment
2. **Careful with Owner Functions**: Owner-only functions should be called carefully as they affect all members
3. **Validate Specifications**: Ensure IPFS hashes are valid and accessible before submission
4. **Monitor Voting Periods**: Track proposal deadlines to ensure timely voting
5. **Test Governance Changes**: Test voting period, quorum, and approval threshold changes on testnet first

## Development

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

### Code Analysis

```bash
clarinet analyze
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is available under the MIT License. See LICENSE file for details.

## Support

For issues, questions, or contributions:

- Open an issue on GitHub
- Review existing documentation
- Check Stacks and Clarity resources

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/overview)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
- [IPFS Documentation](https://docs.ipfs.tech/)

## Acknowledgments

Built with Clarity on the Stacks blockchain for decentralized technical specification governance.