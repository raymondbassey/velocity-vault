# VelocityVault - Adaptive Multi-Asset Treasury Protocol

[![Clarity Version](https://img.shields.io/badge/Clarity-2.0-blue.svg)](https://clarity-lang.org/)
[![Stacks](https://img.shields.io/badge/Stacks-Layer%202-orange.svg)](https://stacks.co/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## Overview

VelocityVault is a cutting-edge decentralized treasury management system built on Stacks that empowers users to create intelligent, self-adjusting investment portfolios secured by Bitcoin's immutable ledger through Stacks Layer 2 infrastructure.

## 🚀 Features

### Core Capabilities

- **Algorithmic Portfolio Optimization** - Real-time market responsiveness for dynamic asset allocation
- **Zero-Custody Architecture** - Complete user asset sovereignty with non-custodial design
- **Bitcoin-Secured Settlement** - Finality and security via Stacks Layer 2 integration
- **Gas-Efficient Multi-Token Swapping** - Advanced AMM aggregation for cost optimization
- **Enterprise-Grade Multi-Signature Treasury** - Robust governance mechanisms
- **Regulatory-Compliant Allocation Tracking** - Immutable audit capabilities

### Technical Features

- Support for up to 10 tokens per portfolio
- Basis point precision (0.01%) for allocations
- Automated rebalancing mechanisms
- Portfolio ownership transfer capabilities
- Comprehensive error handling and validation

## 📋 Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) >= 1.0.0
- [Node.js](https://nodejs.org/) >= 16.0.0
- [Stacks CLI](https://docs.stacks.co/build-apps/references/stacks-cli)

## 🛠 Installation

### Clone the Repository

```bash
git clone https://github.com/raymondbassey/velocity-vault.git
cd velocity-vault
```

### Install Dependencies

```bash
npm install
```

### Local Development Setup

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Format contracts
clarinet fmt
```

## 📖 Contract Architecture

### Core Data Structures

#### Portfolios Map

```clarity
(define-map Portfolios uint
  {
    owner: principal,
    created-at: uint,
    last-rebalanced: uint,
    total-value: uint,
    active: bool,
    token-count: uint
  }
)
```

#### Portfolio Assets Map

```clarity
(define-map PortfolioAssets
  { portfolio-id: uint, token-id: uint }
  {
    target-percentage: uint,
    current-amount: uint,
    token-address: principal
  }
)
```

#### User Portfolios Map

```clarity
(define-map UserPortfolios principal (list 20 uint))
```

### Error Constants

| Error Code | Constant | Description |
|------------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller lacks required permissions |
| u101 | `ERR-INVALID-PORTFOLIO` | Portfolio not found or inactive |
| u102 | `ERR-INSUFFICIENT-BALANCE` | Token balance below required amount |
| u103 | `ERR-INVALID-TOKEN` | Token contract not supported |
| u104 | `ERR-REBALANCE-FAILED` | Rebalancing operation failed |
| u105 | `ERR-PORTFOLIO-EXISTS` | Portfolio ID already in use |
| u106 | `ERR-INVALID-PERCENTAGE` | Allocation outside valid range |
| u107 | `ERR-MAX-TOKENS-EXCEEDED` | Portfolio token limit exceeded |
| u108 | `ERR-LENGTH-MISMATCH` | Input arrays have different lengths |
| u109 | `ERR-USER-STORAGE-FAILED` | User data update failed |
| u110 | `ERR-INVALID-TOKEN-ID` | Token position does not exist |

## 🔧 API Reference

### Read-Only Functions

#### `get-portfolio`

```clarity
(define-read-only (get-portfolio (portfolio-id uint)))
```

Retrieves complete portfolio information including metadata and current state.

#### `get-portfolio-asset`

```clarity
(define-read-only (get-portfolio-asset (portfolio-id uint) (token-id uint)))
```

Fetches specific asset data within a portfolio including allocation and current amounts.

#### `get-user-portfolios`

```clarity
(define-read-only (get-user-portfolios (user principal)))
```

Returns list of all portfolio IDs owned by a specific user.

#### `calculate-rebalance-amounts`

```clarity
(define-read-only (calculate-rebalance-amounts (portfolio-id uint)))
```

Analyzes portfolio rebalancing requirements and determines if rebalancing is needed.

### Public Functions

#### `create-portfolio`

```clarity
(define-public (create-portfolio 
  (initial-tokens (list 10 principal))
  (percentages (list 10 uint))))
```

Creates a new diversified portfolio with specified token allocations.

**Parameters:**

- `initial-tokens`: List of SIP-010 token contract addresses
- `percentages`: Corresponding allocation percentages in basis points (must sum to 10,000)

**Returns:** Portfolio ID on success

#### `rebalance-portfolio`

```clarity
(define-public (rebalance-portfolio (portfolio-id uint)))
```

Executes portfolio rebalancing to target allocations.

#### `update-portfolio-allocation`

```clarity
(define-public (update-portfolio-allocation 
  (portfolio-id uint)
  (token-id uint)
  (new-percentage uint)))
```

Modifies target allocation for a specific portfolio asset.

#### `initialize`

```clarity
(define-public (initialize (new-owner principal)))
```

Transfers protocol ownership to new governance authority.

## 💡 Usage Examples

### Creating a Portfolio

```javascript
// Example: Create a 60/40 STX/USDC portfolio
const tokens = [
  'SP1H1733V5MZ3SZ9XRW9FKYGEZT0JDGEB8Y634C7R.arkadiko-token',
  'SP1H1733V5MZ3SZ9XRW9FKYGEZT0JDGEB8Y634C7R.usda-token'
];

const allocations = [6000, 4000]; // 60% and 40% in basis points

const txOptions = {
  contractAddress: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR',
  contractName: 'velocity-vault',
  functionName: 'create-portfolio',
  functionArgs: [
    listCV(tokens.map(token => contractPrincipalCV(token.split('.')[0], token.split('.')[1]))),
    listCV(allocations.map(allocation => uintCV(allocation)))
  ],
  senderKey: privateKey,
  network
};
```

### Rebalancing a Portfolio

```javascript
const rebalanceTx = {
  contractAddress: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR',
  contractName: 'velocity-vault',
  functionName: 'rebalance-portfolio',
  functionArgs: [uintCV(1)], // Portfolio ID
  senderKey: privateKey,
  network
};
```

## 🧪 Testing

The project includes comprehensive unit tests covering all major functionality:

```bash
# Run all tests
npm test

# Run specific test suite
clarinet test tests/velocity-vault.test.ts

# Check contract analysis
clarinet check
```

### Test Coverage

- Portfolio creation with various token combinations
- Allocation validation and percentage calculations
- Rebalancing logic and authorization
- Error handling for edge cases
- User portfolio management

## 🔒 Security Considerations

### Access Control

- Portfolio operations restricted to owners only
- Protocol administration requires ownership verification
- No external contract dependencies for core functionality

### Input Validation

- Comprehensive percentage validation (0-10,000 basis points)
- Token count limits (2-10 tokens per portfolio)
- Array length matching for tokens and allocations

### Economic Security

- Protocol fee mechanism (0.25% default)
- Rebalancing frequency limits to prevent manipulation
- Zero-custody design ensures user fund security

## 🚀 Deployment

### Testnet Deployment

```bash
# Deploy to Stacks testnet
clarinet deployments apply --devnet

# Verify deployment
clarinet deployments check --devnet
```

### Mainnet Deployment

```bash
# Configure mainnet settings
clarinet deployments apply --mainnet

# Monitor deployment
stacks-cli contract-status <contract-address>
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices and conventions
- Include comprehensive tests for new features
- Update documentation for API changes
- Ensure all tests pass before submitting PR

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.clarity-lang.org/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
