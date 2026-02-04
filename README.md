A blockchain-based savings platform designed specifically for expecting mothers to accumulate funds progressively and access them in controlled installments throughout their maternity journey.

## Overview

This smart contract provides a secure, transparent system where mothers can deposit cryptocurrency over time leading up to their due date. The accumulated funds are then released in predetermined tranches during and after childbirth, ensuring financial stability during critical maternity periods.

## Core Features

### Progressive Savings
- Create personalized savings wallets with custom due dates
- Make deposits at any time before maternity begins
- Track total accumulated balance
- View complete deposit history

### Tranche-Based Withdrawals
- Funds unlock in four distinct phases:
  - **Preparation Phase**: 30 days before due date
  - **Birth Phase**: On due date
  - **Early Care Phase**: 30 days after due date
  - **Extended Care Phase**: 90 days after due date
- Each phase releases 25% of total savings
- Prevents premature fund access

### Administrative Controls
- Contract owner can pause/unpause operations
- Emergency withdrawal capabilities for account holders
- Update due dates when circumstances change
- Close wallets and reclaim funds

## How It Works

1. **Wallet Creation**: An expecting mother creates a wallet by specifying her due date
2. **Accumulation Period**: She makes regular deposits leading up to maternity
3. **Unlocking Schedule**: Funds become available based on time-locked tranches
4. **Withdrawal Process**: Access funds as each milestone passes
5. **Completion**: After final tranche, wallet can be closed

## Technical Specifications

- Built with Clarity smart contract language
- Supports STX token deposits and withdrawals
- Time-based logic using block heights (144 blocks ≈ 1 day)
- Comprehensive error handling and validation
- Read-only functions for wallet inspection

## Use Cases

- First-time mothers planning for childbirth expenses
- Families saving for medical costs and baby essentials
- International workers sending funds home for expectant relatives
- Financial planning for adoption processes
- Surrogate compensation scheduling

## Security Features

- Wallets are owner-specific and non-transferable
- Funds cannot be withdrawn before designated unlock times
- Contract pause functionality for emergency situations
- Administrative functions restricted to contract deployer
- Transparent on-chain transaction history

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity and Stacks blockchain

### Installation
```bash
git clone <repository-url>
cd maternity-savings-wallet
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Functions

### Public Functions
- `create-wallet`: Initialize a new maternity savings wallet
- `deposit`: Add funds to an existing wallet
- `withdraw-tranche`: Claim funds from an unlocked tranche
- `emergency-withdraw`: Owner withdraws all funds (loses tranche structure)
- `update-due-date`: Modify the expected due date
- `close-wallet`: Finalize and remove wallet after all tranches claimed
- `pause-contract`: Admin function to halt operations
- `unpause-contract`: Admin function to resume operations

### Read-Only Functions
- `get-wallet`: Retrieve complete wallet information
- `get-total-balance`: Check current wallet balance
- `get-available-tranches`: See which tranches are unlocked
- `get-tranche-amount`: Calculate value of each tranche
- `is-tranche-unlocked`: Verify if specific tranche is accessible
- `get-contract-paused`: Check contract operational status

## Tranche Timeline Example

For a due date of block height 100,000:
- Tranche 1: Available at block 95,680 (30 days before)
- Tranche 2: Available at block 100,000 (due date)
- Tranche 3: Available at block 104,320 (30 days after)
- Tranche 4: Available at block 113,000 (90 days after)

## License

MIT License

## Contributing

Contributions welcome. Please submit pull requests with comprehensive tests.

## Support

For questions or issues, please open a GitHub issue or contact the development team.
