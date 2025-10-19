# EventProduction

A multi-signature wallet smart contract for event planning that requires dual approval from both event organizers and venue managers before executing financial transactions.

## Overview

EventProduction is a Clarity smart contract built for the Stacks blockchain that provides a secure, transparent way to manage event funds. The contract implements a 2-of-2 multi-signature wallet requiring approval from both the event organizer and venue before any funds can be disbursed. This ensures mutual accountability and trust between parties involved in event production.

## Features

- **Dual Authorization**: All transactions require approval from both organizer and venue
- **Transparent Workflow**: Propose, approve, and execute transactions with full on-chain tracking
- **Auto-Approval**: Transaction proposer automatically approves their own proposal
- **Fund Management**: Secure deposit and withdrawal of STX tokens
- **Transaction History**: Complete audit trail with transaction details and timestamps
- **Safety Checks**: Comprehensive validation to prevent unauthorized access and invalid operations
- **Balance Verification**: Ensures sufficient funds before executing transactions

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 2)
- **Epoch**: 2.5
- **Token**: STX (native Stacks token)
- **Contract Pattern**: Multi-signature wallet (2-of-2)

## Architecture

### Data Structures

**State Variables:**
- `contract-owner`: Principal who deployed the contract
- `organizer`: Event organizer's principal address
- `venue`: Venue manager's principal address
- `initialized`: Contract initialization status
- `transaction-nonce`: Counter for transaction IDs

**Transaction Map:**
Each transaction stores:
- `recipient`: Destination principal address
- `amount`: Amount in microSTX
- `description`: Transaction purpose (max 256 characters)
- `organizer-approved`: Organizer approval status
- `venue-approved`: Venue approval status
- `executed`: Execution status
- `created-by`: Transaction proposer
- `created-at`: Block height at creation

### Error Codes

- `u100`: ERR-NOT-AUTHORIZED - Caller lacks permission
- `u101`: ERR-ALREADY-INITIALIZED - Contract already initialized
- `u102`: ERR-NOT-INITIALIZED - Contract not yet initialized
- `u103`: ERR-INVALID-AMOUNT - Amount must be greater than zero
- `u104`: ERR-INSUFFICIENT-BALANCE - Contract lacks sufficient funds
- `u105`: ERR-TRANSACTION-NOT-FOUND - Invalid transaction ID
- `u106`: ERR-ALREADY-APPROVED - Party already approved transaction
- `u107`: ERR-NOT-ENOUGH-APPROVALS - Missing required approvals
- `u108`: ERR-ALREADY-EXECUTED - Transaction already completed
- `u109`: ERR-TRANSFER-FAILED - STX transfer failed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0+
- Node.js v18+
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EventProduction
```

2. Navigate to the contract directory:
```bash
cd EventProduction_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Initializing the Contract

After deployment, the contract owner must initialize the contract with organizer and venue addresses:

```clarity
(contract-call? .EventProduction initialize
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7    ;; organizer address
    'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159)   ;; venue address
```

### Depositing Funds

Anyone can deposit STX into the contract:

```clarity
(contract-call? .EventProduction deposit u1000000)  ;; Deposit 1 STX (1,000,000 microSTX)
```

### Proposing a Transaction

Either the organizer or venue can propose a transaction:

```clarity
(contract-call? .EventProduction propose-transaction
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7    ;; recipient
    u500000                                        ;; 0.5 STX
    "Payment for catering services")               ;; description
```

This returns a transaction ID (e.g., `u0`) and auto-approves for the proposer.

### Approving a Transaction

The other party must approve the transaction:

```clarity
(contract-call? .EventProduction approve-transaction u0)
```

### Executing a Transaction

After both parties approve, anyone can execute the transaction:

```clarity
(contract-call? .EventProduction execute-transaction u0)
```

### Checking Contract Balance

```clarity
(contract-call? .EventProduction get-balance)
```

### Viewing Transaction Details

```clarity
(contract-call? .EventProduction get-transaction u0)
```

### Checking Approval Status

```clarity
(contract-call? .EventProduction get-approval-status u0)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(define-public (initialize (organizer-address principal) (venue-address principal)))
```
Initializes the contract with organizer and venue addresses. Can only be called once by the contract owner.

**Parameters:**
- `organizer-address`: Principal address of the event organizer
- `venue-address`: Principal address of the venue manager

**Returns:** `(ok true)` on success

**Errors:**
- ERR-NOT-AUTHORIZED: Caller is not contract owner
- ERR-ALREADY-INITIALIZED: Contract already initialized

#### `deposit`
```clarity
(define-public (deposit (amount uint)))
```
Deposits STX tokens into the contract.

**Parameters:**
- `amount`: Amount in microSTX to deposit

**Returns:** `(ok amount)` on success

**Errors:**
- ERR-NOT-INITIALIZED: Contract not initialized
- ERR-INVALID-AMOUNT: Amount is zero or negative

#### `propose-transaction`
```clarity
(define-public (propose-transaction (recipient principal) (amount uint) (description (string-ascii 256))))
```
Proposes a new transaction. Proposer automatically approves.

**Parameters:**
- `recipient`: Destination address for funds
- `amount`: Amount in microSTX
- `description`: Purpose of transaction (max 256 chars)

**Returns:** `(ok tx-id)` with the new transaction ID

**Errors:**
- ERR-NOT-INITIALIZED: Contract not initialized
- ERR-INVALID-AMOUNT: Amount is zero or negative
- ERR-NOT-AUTHORIZED: Caller is neither organizer nor venue

#### `approve-transaction`
```clarity
(define-public (approve-transaction (tx-id uint)))
```
Approves a pending transaction. Must be called by the party that didn't propose it.

**Parameters:**
- `tx-id`: Transaction ID to approve

**Returns:** `(ok true)` on success

**Errors:**
- ERR-NOT-INITIALIZED: Contract not initialized
- ERR-TRANSACTION-NOT-FOUND: Invalid transaction ID
- ERR-ALREADY-EXECUTED: Transaction already executed
- ERR-NOT-AUTHORIZED: Caller is neither organizer nor venue
- ERR-ALREADY-APPROVED: Caller already approved this transaction

#### `execute-transaction`
```clarity
(define-public (execute-transaction (tx-id uint)))
```
Executes a fully approved transaction. Can be called by anyone once both parties have approved.

**Parameters:**
- `tx-id`: Transaction ID to execute

**Returns:** `(ok true)` on success

**Errors:**
- ERR-NOT-INITIALIZED: Contract not initialized
- ERR-TRANSACTION-NOT-FOUND: Invalid transaction ID
- ERR-ALREADY-EXECUTED: Transaction already executed
- ERR-NOT-ENOUGH-APPROVALS: Missing organizer or venue approval
- ERR-INSUFFICIENT-BALANCE: Contract lacks sufficient funds
- ERR-TRANSFER-FAILED: STX transfer failed

### Read-Only Functions

#### `get-balance`
Returns the current STX balance of the contract.

**Returns:** `(ok uint)` balance in microSTX

#### `get-organizer`
Returns the organizer's principal address.

**Returns:** `(ok principal)`

#### `get-venue`
Returns the venue's principal address.

**Returns:** `(ok principal)`

#### `get-transaction`
Returns full transaction details for a given ID.

**Parameters:**
- `tx-id`: Transaction ID

**Returns:** `(ok (some transaction-data))` or `(ok none)` if not found

#### `get-transaction-nonce`
Returns the current transaction counter (next transaction ID).

**Returns:** `(ok uint)`

#### `is-initialized`
Checks if the contract has been initialized.

**Returns:** `(ok bool)`

#### `is-transaction-approved`
Checks if a transaction has both approvals.

**Parameters:**
- `tx-id`: Transaction ID

**Returns:** `(ok bool)`

#### `get-approval-status`
Returns detailed approval status for a transaction.

**Parameters:**
- `tx-id`: Transaction ID

**Returns:** `(ok {organizer-approved: bool, venue-approved: bool, executed: bool})`

**Errors:**
- ERR-TRANSACTION-NOT-FOUND: Invalid transaction ID

## Deployment Guide

### Using Clarinet

1. **Configure deployment settings** in `EventProduction_contract/settings/`:
   - `Devnet.toml` for local testing
   - `Testnet.toml` for testnet deployment
   - `Mainnet.toml` for production deployment

2. **Deploy to Devnet** (local):
```bash
cd EventProduction_contract
clarinet integrate
```

3. **Deploy to Testnet**:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

4. **Deploy to Mainnet**:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

### Post-Deployment Steps

1. Note the deployed contract address
2. Call `initialize` with organizer and venue addresses
3. Fund the contract with initial STX if needed
4. Share contract address with authorized parties

## Testing

Run the test suite:

```bash
cd EventProduction_contract
npm test
```

Run tests with coverage:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

## Security Considerations

### Best Practices

1. **Initialization**: Always initialize the contract immediately after deployment to set correct organizer and venue addresses
2. **Address Verification**: Double-check organizer and venue addresses before initialization - these cannot be changed
3. **Amount Verification**: Always verify transaction amounts before approving (amounts are in microSTX: 1 STX = 1,000,000 microSTX)
4. **Execution Rights**: Anyone can execute a fully-approved transaction - ensure approvals are intentional
5. **No Reversal**: Executed transactions cannot be reversed - verify all details before final approval

### Known Limitations

1. **No Address Updates**: Organizer and venue addresses cannot be changed after initialization
2. **No Transaction Cancellation**: Proposed transactions cannot be cancelled, only left unexecuted
3. **Single Owner**: Contract owner is set at deployment and cannot be transferred
4. **No Timelock**: Approved transactions have no expiration and can be executed at any time
5. **No Withdrawal Limits**: No built-in limits on transaction amounts

### Security Audit

This contract has not undergone a formal security audit. Use at your own risk, especially on mainnet with significant funds.

## Workflow Example

A typical event planning workflow:

1. **Setup**: Contract owner deploys and initializes with organizer and venue addresses
2. **Funding**: Organizer deposits event budget into the contract
3. **Vendor Payment**:
   - Organizer proposes transaction for vendor payment
   - Venue reviews and approves
   - Either party executes the transaction
4. **Additional Expenses**:
   - Venue proposes transaction for equipment rental
   - Organizer reviews and approves
   - Transaction is executed
5. **Transparency**: Both parties can view all transactions and approvals on-chain

## Use Cases

- Event production with shared financial responsibility
- Joint venture fund management
- Escrow services requiring dual approval
- Partnership expense management
- Venue and promoter collaboration
- Multi-party project budgets

## Contributing

Contributions are welcome! Please ensure:

- All tests pass before submitting
- Code follows Clarity best practices
- Documentation is updated for new features
- Security implications are considered

## License

[Specify your license here]

## Support

For questions or issues:
- Open an issue in the repository
- Review the Clarity documentation: https://docs.stacks.co/clarity
- Join the Stacks community: https://stacks.org/community

## Version History

**v1.0.0** - Initial release
- Multi-signature wallet functionality
- Dual approval system
- Transaction proposal and execution
- Balance management
- Read-only query functions
