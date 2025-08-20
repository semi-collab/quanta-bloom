# QuantaBloom Yield Engine

[![Stacks](https://img.shields.io/badge/Stacks-Bitcoin%20Layer%202-orange)](https://www.stacks.co/)
[![Clarity](https://img.shields.io/badge/Language-Clarity-blue)](https://clarity-lang.org/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## Overview

QuantaBloom is a next-generation, Bitcoin-secured yield orchestrator built on Stacks that combines flexible staking, dynamic APY modulation, lock-based boosts, and comprehensive analytics. Designed for power users and protocol integrators, QuantaBloom delivers a modular yield engine with long-horizon TVL optimization, adaptive incentives, and programmatic integrations while maintaining robust guardrails.

## Key Features

### 🚀 Core Capabilities

- **Multi-Pool Architecture**: Support for multiple pool types with distinct risk profiles and lock periods
- **Dynamic APY System**: Real-time yield adjustments based on market conditions and pool utilization
- **Lock-Based Yield Boosts**: Enhanced rewards for longer commitment periods
- **Compound Staking**: Automated reward reinvestment for maximized returns
- **Emergency Controls**: Built-in safety mechanisms with emergency shutdown capabilities

### 🔧 Advanced Features

- **Flexible Pool Types**: Customizable risk levels, lock periods, and strategy parameters
- **User Position Management**: Granular tracking of individual stakes and rewards
- **Protocol Analytics**: Comprehensive telemetry and performance metrics
- **Fee Management**: Configurable protocol fees with transparent distribution
- **Slippage Protection**: Built-in safeguards against market volatility

## System Architecture

### Contract Architecture

```
QuantaBloom Yield Engine
├── Core Components
│   ├── Pool Management System
│   ├── User Position Tracking
│   ├── Reward Distribution Engine
│   └── Fee Collection & Distribution
├── Governance Layer
│   ├── Protocol Parameters
│   ├── Emergency Controls
│   └── Access Management
└── Analytics Engine
    ├── TVL Tracking
    ├── Performance Metrics
    └── User Statistics
```

### Data Models

#### Pool Types

- **Risk Levels**: Categorized pool types with associated risk profiles
- **Lock Periods**: Minimum and maximum lock durations
- **Base APY**: Foundational yield rates per pool type
- **Strategy Parameters**: Configurable pool-specific settings

#### Pool Management

- **Dynamic APY**: Real-time yield rate adjustments
- **TVL Tracking**: Total value locked per pool
- **Capacity Management**: Pool size limits and utilization monitoring
- **Reward Distribution**: Automated reward calculation and distribution

#### User Positions

- **Multi-Pool Support**: Users can stake across multiple pools simultaneously
- **Lock Mechanics**: Flexible lock periods with boost multipliers
- **Reward Accumulation**: Pending rewards tracking and claiming
- **Auto-Compounding**: Optional reward reinvestment

## Data Flow

### Staking Flow

```
User Stake → Pool Validation → Position Creation → Reward Calculation → Analytics Update
```

### Reward Distribution

```
Pool Performance → APY Calculation → User Reward Allocation → Fee Deduction → Claim/Compound
```

### Governance Operations

```
Parameter Update → Validation → State Change → Event Emission → Analytics Sync
```

## Technical Specifications

### Protocol Parameters

- **Maximum Pools**: 1,000 pools supported
- **Pool Types**: Up to 100 distinct pool types
- **Lock Period**: Up to 1 year (525,600 blocks)
- **Protocol Fee**: 0.5% (50 basis points)
- **Minimum Stake**: 1 STX (1,000,000 µSTX)
- **Pool Size Limit**: 1,000,000 STX per pool

### Error Handling

Comprehensive error code system covering:

- Authorization and access control (ERR-NOT-AUTHORIZED)
- Balance and amount validation (ERR-INSUFFICIENT-BALANCE, ERR-INVALID-AMOUNT)
- Pool management (ERR-POOL-NOT-FOUND, ERR-POOL-FULL, ERR-POOL-INACTIVE)
- Lock period validation (ERR-LOCK-PERIOD-INVALID, ERR-STILL-LOCKED)
- Emergency conditions (ERR-EMERGENCY-SHUTDOWN)

## Development Setup

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for Stacks development
- Node.js 18+ for testing framework
- TypeScript for test development

### Installation

```bash
# Clone the repository
git clone https://github.com/semi-collab/quanta-bloom.git
cd quanta-bloom

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test

# Watch mode for development
npm run test:watch
```

### Project Structure

```
quanta-bloom/
├── contracts/
│   └── quanta-bloom.clar          # Main yield engine contract
├── tests/
│   └── quanta-bloom.test.ts       # Contract test suite
├── settings/
│   ├── Devnet.toml               # Development network config
│   ├── Testnet.toml              # Testnet configuration
│   └── Mainnet.toml              # Mainnet configuration
├── Clarinet.toml                 # Clarinet project config
├── package.json                  # Node.js dependencies
└── vitest.config.js              # Test configuration
```

## Testing

The project uses Vitest with Clarinet SDK for comprehensive testing:

```bash
# Run all tests
npm test

# Generate coverage report
npm run test:report

# Watch mode for development
npm run test:watch

# Check contract formatting
clarinet fmt
```

## Security Considerations

### Access Control

- Contract owner management with transfer capabilities
- Function-level authorization checks
- Emergency shutdown mechanisms

### Economic Security

- Protocol fee caps to prevent excessive extraction
- Pool size limits to manage concentration risk
- Minimum stake requirements to prevent spam
- Slippage protection for large operations

### Operational Security

- Comprehensive input validation
- Safe arithmetic operations
- Lock period enforcement
- Emergency pause functionality

## Integration Guide

### For DeFi Protocols

```clarity
;; Example: Integrate QuantaBloom staking into your protocol
(contract-call? .quanta-bloom stake pool-id amount lock-period)
```

### For Frontend Applications

The contract exposes read-only functions for:

- Pool information retrieval
- User position queries
- Protocol analytics
- APY calculations

### For Analytics Platforms

Real-time access to:

- Total Value Locked (TVL)
- Protocol fees collected
- User statistics
- Pool performance metrics

## Governance

### Protocol Parameters

- Protocol fee rate (adjustable by owner)
- Minimum stake amounts
- Pool size limits
- Emergency controls

### Pool Management

- Pool type creation and configuration
- APY adjustments
- Strategy parameter updates
- Pool activation/deactivation

## Roadmap

### Phase 1: Core Engine ✅

- Basic staking and reward mechanics
- Multi-pool architecture
- User position management

### Phase 2: Advanced Features (In Progress)

- Dynamic APY algorithms
- Advanced analytics dashboard
- Cross-pool strategies

### Phase 3: Ecosystem Integration (Planned)

- Protocol partnerships
- Automated yield optimization
- Governance token integration

## Contributing

We welcome contributions to QuantaBloom! Please read our contributing guidelines and submit pull requests for any improvements.

### Development Workflow

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

Built with ❤️ for the Stacks ecosystem. Special thanks to the Clarity language developers and the Bitcoin DeFi community for their continued support and innovation.

---

*QuantaBloom: Yield Orchestration, Bitcoin-Secured.*
