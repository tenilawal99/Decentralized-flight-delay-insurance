# Decentralized Flight Delay Insurance

## Overview

A parametric insurance platform that automatically compensates passengers for flight delays without requiring traditional claims processing. The system leverages real-time flight data to trigger instant payouts when delays exceed predefined thresholds.

## Market Opportunity

- **Air Travel Market**: $1 trillion globally
- **Delay Insurance Growth**: 40% annually
- **Problem Solved**: Traditional insurance claims take weeks; parametric insurance settles instantly

## Real-World Use Case

A passenger purchases a $50 policy for their flight. When the flight is delayed by more than 2 hours, the smart contract automatically releases a $200 compensation directly to their wallet—no forms, no waiting, no hassle.

## How It Works

1. **Policy Purchase**: Passengers buy delay insurance before their flight
2. **Flight Monitoring**: Oracle services track flight status in real-time
3. **Automatic Trigger**: When delay exceeds threshold, payout is triggered
4. **Instant Compensation**: Funds are released immediately to the passenger

## Key Features

- **Parametric Payouts**: Automatic compensation based on delay duration
- **Real-Time Monitoring**: Continuous flight status tracking
- **Fraud Prevention**: Built-in mechanisms to prevent duplicate claims
- **Policy Management**: Flexible terms and coverage amounts
- **Transparent**: All transactions recorded on blockchain

## Smart Contracts

### delay-payout-automator

Manages the complete lifecycle of flight delay insurance:
- Tracks flights in real-time using oracle data
- Automatically triggers payouts when delay thresholds are met
- Manages policy terms, premiums, and coverage amounts
- Prevents fraud through verification mechanisms
- Handles policy lifecycle from purchase to payout

## Benefits

**For Passengers:**
- Instant compensation without claims process
- Transparent policy terms
- Automatic monitoring—no need to file claims

**For Insurance Providers:**
- Reduced operational costs
- No claims processing overhead
- Automated risk assessment
- Fraud reduction through blockchain verification

## Technology Stack

- **Blockchain**: Stacks (Bitcoin L2)
- **Smart Contracts**: Clarity
- **Development**: Clarinet
- **Oracle Integration**: Real-time flight data feeds

## Getting Started

### Prerequisites

- Clarinet installed
- Node.js and npm
- Stacks wallet

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Decentralized-flight-delay-insurance

# Install dependencies
npm install

# Run tests
clarinet test

# Check contracts
clarinet check
```

## Project Structure

```
.
├── contracts/          # Clarity smart contracts
├── tests/             # Contract tests
├── settings/          # Network configurations
└── Clarinet.toml      # Project configuration
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Contact

For questions and support, please open an issue in the repository.
