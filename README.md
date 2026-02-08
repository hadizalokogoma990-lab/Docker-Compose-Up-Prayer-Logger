# Docker-Compose-Up-Prayer-Logger

A humorous yet functional smart contract system built on the Stacks blockchain using Clarity. This project provides developer-centric certification and monitoring services through decentralized smart contracts.

## Overview

The Docker-Compose-Up-Prayer-Logger system consists of two core smart contracts that bring levity to common developer experiences while maintaining robust blockchain functionality:

1. **Works On My Machine Certification Service** - Issues official certifications when code mysteriously works locally but fails elsewhere
2. **Cache Invalidation Existential Crisis Monitor** - Detects and logs when developers spend hours debugging before trying the classic "clear cache" solution

## Project Description

This project records anxiety levels and tracks developer frustrations during common software development scenarios. Built with Clarity smart contracts, it provides transparent, immutable records of these universal developer experiences on the Stacks blockchain.

## Features

### Works On My Machine Certification Service
- Issue certifications for "works locally" scenarios
- Track certification history and counts
- Verify certification authenticity
- Monitor environment discrepancies

### Cache Invalidation Existential Crisis Monitor
- Log debugging sessions and durations
- Track cache clearing events
- Monitor crisis severity levels
- Provide analytics on debugging patterns

## Smart Contracts

### 1. works-on-my-machine-certification-service.clar
Issues official certificates when your code mysteriously works locally but nowhere else. This contract manages certification issuance, verification, and historical tracking.

### 2. cache-invalidation-existential-crisis-monitor.clar
Detects when you've been staring at the same bug for 4 hours before trying 'clear cache'. This contract logs debugging sessions and provides crisis monitoring capabilities.

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

## Installation

```bash
# Clone the repository
git clone https://github.com/hadizalokogoma990-lab/Docker-Compose-Up-Prayer-Logger.git

# Navigate to the project directory
cd Docker-Compose-Up-Prayer-Logger

# Install dependencies
npm install
```

## Usage

### Check Contract Syntax
```bash
clarinet check
```

### Run Tests
```bash
npm test
```

### Deploy to Devnet
```bash
clarinet integrate
```

## Project Structure

```
Docker-Compose-Up-Prayer-Logger/
├── contracts/
│   ├── works-on-my-machine-certification-service.clar
│   └── cache-invalidation-existential-crisis-monitor.clar
├── tests/
│   ├── works-on-my-machine-certification-service.test.ts
│   └── cache-invalidation-existential-crisis-monitor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
├── tsconfig.json
├── vitest.config.js
└── README.md
```

## Development

This project follows standard Clarity development practices:

- **No cross-contract calls** - Each contract is self-contained
- **No trait usage** - Contracts use direct implementations
- **Clean syntax** - All code follows Clarity best practices
- **Comprehensive testing** - Each function is thoroughly tested

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Author

hadizalokogoma990-lab

## Acknowledgments

Built with Clarinet and Clarity for the Stacks blockchain ecosystem.

---

*"It works on my machine" - Every developer, ever* 🚀
