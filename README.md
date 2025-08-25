# Clarity Escrow System

A comprehensive multi-party escrow system built on Stacks blockchain using Clarity smart contracts. This system enables secure high-value transactions with automated milestone tracking, dispute resolution, and international transaction support.

## Features

### Core Escrow Functionality
- **Multi-party Transactions**: Support for buyer, seller, and optional third-party arbitrators
- **Secure Fund Holding**: Funds are locked in smart contracts until conditions are met
- **Automated Release**: Funds automatically released when all conditions are satisfied
- **Refund Protection**: Built-in refund mechanisms for failed transactions

### Advanced Capabilities
- **Milestone Tracking**: Break large transactions into trackable milestones
- **Dispute Resolution**: Built-in arbitration system for transaction disputes
- **Document Verification**: Legal document verification and compliance checking
- **Currency Conversion**: Support for international transactions with currency conversion
- **Time-based Controls**: Automatic timeouts and deadline enforcement

## Architecture

The system consists of five interconnected smart contracts:

1. **Core Escrow Contract** (`escrow-core.clar`)
    - Main escrow functionality
    - Fund management and release logic
    - Basic transaction lifecycle

2. **Milestone Tracking Contract** (`milestone-tracker.clar`)
    - Progress tracking for complex transactions
    - Milestone-based fund release
    - Progress verification

3. **Dispute Resolution Contract** (`dispute-resolver.clar`)
    - Arbitration system
    - Dispute filing and resolution
    - Arbitrator management

4. **Document Verification Contract** (`document-verifier.clar`)
    - Legal document hash verification
    - Compliance checking
    - Document authenticity validation

5. **Currency Conversion Contract** (`currency-converter.clar`)
    - Multi-currency support
    - Exchange rate management
    - International transaction facilitation

## Contract Interactions

\`\`\`
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   Escrow Core   │────│ Milestone Track  │────│ Document Verify │
└─────────────────┘    └──────────────────┘    └─────────────────┘
│                       │                       │
│              ┌──────────────────┐             │
└──────────────│ Dispute Resolver │─────────────┘
└──────────────────┘
│
┌──────────────────┐
│Currency Converter│
└──────────────────┘
\`\`\`

## Data Types

### Transaction States
- `pending`: Transaction created, awaiting funds
- `funded`: Funds deposited, awaiting completion
- `completed`: Transaction successfully completed
- `disputed`: Transaction under dispute
- `cancelled`: Transaction cancelled/refunded

### User Roles
- `buyer`: Initiates transaction and provides funds
- `seller`: Receives funds upon completion
- `arbitrator`: Resolves disputes (optional)

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for interaction

### Installation

\`\`\`bash
# Clone the repository
git clone <repository-url>
cd clarity-escrow-system

# Install dependencies
npm install

# Run tests
npm test

# Deploy contracts (testnet)
clarinet deploy --testnet
\`\`\`

### Basic Usage

1. **Create Escrow Transaction**
   ```clarity
   (contract-call? .escrow-core create-escrow 
     'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ; seller
     u1000000 ; amount (1 STX)
     u144 ; timeout blocks
     "Purchase Agreement Hash")
   \`\`\`

2. **Fund Escrow**
   ```clarity
   (contract-call? .escrow-core fund-escrow u1)
   \`\`\`

3. **Complete Transaction**
   ```clarity
   (contract-call? .escrow-core complete-escrow u1)
   \`\`\`

## Testing

The system includes comprehensive tests using Vitest:

\`\`\`bash
# Run all tests
npm test

# Run specific test file
npm test escrow-core.test.js

# Run tests with coverage
npm run test:coverage
\`\`\`

## Security Considerations

- All funds are held in smart contracts, not externally
- Multi-signature requirements for high-value transactions
- Time-based automatic refunds prevent fund lockup
- Dispute resolution prevents malicious actors
- Document verification ensures legal compliance

## License

MIT License - see LICENSE file for details

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## Support

For questions or issues, please open a GitHub issue or contact the development team.
