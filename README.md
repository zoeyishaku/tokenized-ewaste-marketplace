A blockchain-based platform that incentivizes electronic waste recycling by rewarding certified collection centers with tradeable tokens based on verified collection volumes.

## Overview

This smart contract creates a transparent ecosystem where recycling centers earn tokens for collecting and processing electronic waste. The system tracks collection volumes, manages recycling center registrations, verifies contributions, and enables peer-to-peer token trading within the marketplace.

## Core Features

### Recycling Center Management
- Registration system for recycling facilities with verification status
- Track operational status and performance metrics
- Monitor total collections per center
- Maintain reputation scores based on verified activities

### E-Waste Collection Tracking
- Record individual collection batches with weight and category
- Verification workflow requiring operator approval
- Support multiple waste categories (computers, phones, appliances, batteries, cables)
- Immutable audit trail of all collections

### Token Economics
- Mint reward tokens based on verified collection volumes
- Configurable reward rates per kilogram
- Token transfers between registered participants
- Balance tracking for all holders
- Total supply monitoring

### Marketplace Trading
- Create buy and sell orders for reward tokens
- Order matching and execution system
- Price discovery through open market
- Order cancellation capabilities
- Transaction history tracking

### Governance Controls
- Operator-managed verification process
- Adjustable reward parameters
- Emergency pause functionality
- Center suspension capabilities

## Technical Specifications

**Token Symbol**: EWR (E-Waste Reward)  
**Base Reward Rate**: 10 tokens per kilogram  
**Minimum Collection**: 1 kg  
**Maximum Collection**: 10,000 kg per batch  

## Data Structures

- Recycling Centers: Registration details, status, metrics
- Collections: Batch records with verification state
- Token Balances: Account holdings
- Market Orders: Buy/sell listings with prices

## Security Features

- Authorization checks on all state-changing operations
- Input validation for weights and quantities
- Status verification before processing
- Protected operator functions
- Immutable collection records once verified

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Development Setup

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Open Clarinet console
clarinet console
```

## Usage Examples

### Register Recycling Center
```clarity
(contract-call? .ewaste-marketplace register-center "GreenTech Recyclers")
```

### Submit Collection
```clarity
(contract-call? .ewaste-marketplace submit-collection u5000 "computers")
```

### Create Market Order
```clarity
(contract-call? .ewaste-marketplace create-order "sell" u1000 u50)
```

## Architecture

The contract maintains four primary data stores:
1. Center registry with verification status
2. Collection ledger with approval workflow  
3. Token balances with transfer capabilities
4. Order book for marketplace trading

All operations emit events and maintain comprehensive state history for transparency and auditability.

## Deployment

The contract deploys with the deployer set as the initial operator. Operator privileges should be transferred to a multi-sig or DAO governance contract in production environments.

## License

MIT
