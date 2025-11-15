# Research Grant Allocation Protocol

A transparent blockchain protocol for awarding and tracking research grants, built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Research Grant Allocation Protocol provides a decentralized, transparent, and accountable system for managing research funding. By leveraging blockchain technology, this protocol ensures fair distribution of research funds, milestone-based fund release, and complete audit trails of all grant activities.

## Features

### Transparent Fund Management
- Decentralized grant pool management
- Real-time fund tracking and allocation
- Multi-signature approval for large grants
- Automated milestone-based disbursements
- Public transparency for accountability

### Milestone-Based Release
- Structured grant approval workflow
- Progress tracking and verification
- Conditional fund release based on achievements
- Reviewer voting mechanisms
- Automated compliance checks

### Accountability & Auditing
- Complete transaction history
- Grant lifecycle tracking
- Performance metrics and reporting
- Fraud prevention mechanisms
- Regulatory compliance support

## Architecture

The system consists of two primary smart contracts:

### 1. Grant Pool Contract (`grant-pool.clar`)
Manages allocated research funds and pool operations. This contract handles:
- Fund deposits and pool initialization
- Allocation tracking and balance management
- Grant funding and distribution
- Pool statistics and reporting
- Emergency fund controls
- Multi-currency support

### 2. Grant Approval Contract (`grant-approval.clar`)
Approves and releases funds based on milestone completion. This contract manages:
- Grant application submission and review
- Reviewer assignment and voting
- Milestone definition and tracking
- Conditional fund release
- Appeal and dispute resolution
- Performance evaluation

## Smart Contract Functions

### Grant Pool Management
- `initialize-pool`: Create a new research grant pool
- `deposit-funds`: Add funds to the pool
- `allocate-grant`: Allocate funds to approved grants
- `withdraw-funds`: Release funds to grant recipients
- `get-pool-balance`: Check available funding
- `get-allocation-history`: View fund distribution

### Grant Approval & Tracking
- `submit-application`: Submit grant proposals
- `assign-reviewers`: Assign expert reviewers
- `vote-on-application`: Cast approval votes
- `approve-grant`: Finalize grant approval
- `define-milestones`: Set achievement targets
- `submit-milestone`: Report milestone completion
- `approve-milestone-release`: Release milestone funds
- `track-progress`: Monitor grant status

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/simieidan23/research-grant-allocation-protocol.git

# Navigate to project directory
cd research-grant-allocation-protocol

# Install dependencies
npm install
```

### Testing

```bash
# Check contract syntax
clarinet check

# Run unit tests
clarinet test

# Run integration tests
npm test
```

### Deployment

```bash
# Deploy to Devnet
clarinet integrate

# Deploy to Testnet
clarinet deploy --testnet

# Deploy to Mainnet
clarinet deploy --mainnet
```

## Usage Example

### Initialize Grant Pool
```clarity
(contract-call? .grant-pool initialize-pool 
  u1000000 
  "Basic Research Fund 2024")
```

### Submit Grant Application
```clarity
(contract-call? .grant-approval submit-application 
  u500000 
  "AI Research Project" 
  "Advancing machine learning algorithms")
```

### Define Milestones
```clarity
(contract-call? .grant-approval define-milestones 
  u1 
  (list 
    {description: "Literature review", amount: u100000}
    {description: "Prototype development", amount: u200000}
    {description: "Final report", amount: u200000}
  ))
```

### Approve Milestone Release
```clarity
(contract-call? .grant-approval approve-milestone-release 
  u1 
  u1 
  true)
```

## Grant Workflow

1. **Application Phase**
   - Researcher submits grant proposal
   - System validates eligibility
   - Application enters review queue

2. **Review Phase**
   - Reviewers are assigned
   - Expert evaluation conducted
   - Voting on approval/rejection
   - Final decision recorded

3. **Funding Phase**
   - Approved grants receive allocation
   - Funds locked in grant pool
   - Initial disbursement released
   - Milestones defined

4. **Execution Phase**
   - Research work conducted
   - Milestone progress submitted
   - Reviewers verify completion
   - Funds released incrementally

5. **Completion Phase**
   - Final deliverables submitted
   - Final evaluation conducted
   - Remaining funds released
   - Grant marked complete

## Key Benefits

### For Researchers
- Fair and transparent application process
- Clear milestone expectations
- Timely fund disbursements
- Reduced administrative overhead
- Blockchain-verified achievements

### For Funding Organizations
- Automated compliance enforcement
- Real-time fund tracking
- Reduced fraud risk
- Performance-based disbursements
- Complete audit trails

### For Reviewers
- Transparent voting mechanisms
- Conflict of interest management
- Reputation tracking
- Compensation for reviews
- Dispute resolution support

## Governance

The protocol supports various governance models:
- DAO-based decision making
- Committee-based approval
- Algorithmic fund allocation
- Hybrid approaches

## Security Features

- Multi-signature requirements for large transactions
- Time-locked fund releases
- Fraud detection mechanisms
- Emergency pause functionality
- Role-based access control
- Immutable audit trails

## Compliance & Reporting

The protocol generates reports for:
- Financial audits
- Research impact assessment
- Regulatory compliance
- Grant performance metrics
- Fund utilization analysis

## Development Roadmap

- [x] Core grant pool functionality
- [x] Milestone-based approval system
- [ ] Integration with academic institutions
- [ ] Mobile application for applicants
- [ ] Advanced analytics dashboard
- [ ] Cross-chain fund transfers
- [ ] AI-powered proposal screening

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests to the `development` branch.

## License

MIT License - see LICENSE file for details

## Support

For questions or support, please open an issue on GitHub or contact the development team.

## Acknowledgments

Built with Clarity smart contracts on the Stacks blockchain, bringing transparency and efficiency to research funding.
