A blockchain-based payroll management platform designed specifically for agricultural operations. This system automates wage distribution to farmworkers, enabling transparent and timely compensation through smart contracts on the Stacks blockchain.

## Overview

The Agricultural Worker Payroll System eliminates manual payment processing for farm operations by leveraging smart contracts to handle worker registration, time tracking, and automated wage disbursements. Farm administrators can configure daily or weekly payment schedules, and workers receive their earnings directly to their wallets without intermediaries.

## Core Features

### Worker Management
- Register workers with unique identifiers and wallet addresses
- Track worker status (active/inactive)
- Store wage rate information per worker
- Monitor total earnings history

### Time Tracking
- Record daily work hours for each employee
- Maintain historical work records
- Calculate accumulated unpaid hours
- Track payment periods

### Automated Payroll
- Process individual or batch payments
- Support daily and weekly payment frequencies
- Automatic calculation of wages owed
- Transparent payment history

### Administrative Controls
- Farm owner/administrator role management
- Payment schedule configuration
- Worker activation/deactivation
- Emergency pause functionality

### Financial Transparency
- View total wages paid
- Check individual worker earnings
- Monitor unpaid hours
- Query payment history by worker

## Technical Implementation

Built using Clarity smart contract language for the Stacks blockchain. The contract maintains separate data structures for worker profiles, time records, and payment transactions, ensuring data integrity and auditability.

### Key Data Structures
- **Worker Profiles**: Principal address, wage rate, hours worked, earnings, status
- **Work Records**: Daily hour entries with timestamps
- **Payment History**: Transaction logs with amounts and dates
- **System Config**: Admin address, payment frequency, operational status

## Usage Workflow

1. **Setup**: Contract owner initializes the system
2. **Registration**: Add workers with their wallet addresses and wage rates
3. **Time Entry**: Record daily work hours for each worker
4. **Payment Processing**: Execute automated payroll runs based on schedule
5. **Verification**: Workers and admins can query payment status and history

## Security Features

- Owner-only administrative functions
- Worker existence validation
- Non-negative value constraints
- Status checks before operations
- Emergency pause mechanism

## Development

This project uses Clarinet for local development and testing.

### Prerequisites
- Clarinet CLI installed
- Node.js for package management

### Commands
```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local devnet
clarinet integrate
```

## License

MIT
