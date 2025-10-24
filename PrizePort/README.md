# PrizePort Smart Contract

A decentralized prize distribution platform built on Stacks blockchain using Clarity smart contracts. PrizePort enables users to create, manage, and participate in prize contests with transparent winner selection and automated prize distribution.

## Overview

PrizePort is a trustless prize contest platform that allows anyone to:
- Create prize contests with customizable parameters
- Accept participants with optional entry fees
- Select winners using blockchain-based randomness
- Distribute prizes automatically with built-in platform fees

The contract is written in Clarity, Stacks' smart contract language, ensuring predictability, security, and decidability.

## Features

### Core Functionality

- **Contest Creation**: Users can create contests by depositing prize money
- **Participant Management**: Track all contest participants with entry numbers
- **Entry Fees**: Optional entry fees that add to the prize pool
- **Time-Based Contests**: Contests run for a specified number of blocks
- **Winner Selection**: Pseudo-random winner selection using block hashes
- **Prize Distribution**: Automated prize claiming with platform fee deduction
- **Contest Cancellation**: Creators can cancel contests with no participants

### Platform Features

- **Platform Fee System**: Configurable fee percentage (default 5%)
- **Earnings Tracking**: Track platform earnings per user
- **Participant History**: Users can view all contests they've entered
- **Contest Limits**: Maximum participant caps per contest
- **Active Status Tracking**: Monitor contest states (active, ended, claimed)

## Architecture

### Smart Contract Structure

```
PrizePort Contract
├── Constants (Error codes, contract owner)
├── Data Variables (Contest nonce, platform fee)
├── Data Maps
│   ├── contests
│   ├── contest-participants
│   ├── participant-contests
│   └── platform-earnings
├── Private Functions (Helper functions)
├── Read-Only Functions (Query functions)
└── Public Functions (State-changing operations)
```

### Key Components

1. **Contest Management**: Handles contest lifecycle from creation to completion
2. **Participant System**: Manages entries and tracks participation
3. **Prize Pool**: Aggregates prize amounts and entry fees
4. **Winner Selection**: Deterministic but unpredictable winner selection
5. **Payment Distribution**: Handles STX transfers for prizes and fees

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)
- Node.js (v14 or higher)

### Setup

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/prizeport.git
cd prizeport
```

2. **Initialize Clarinet project**
```bash
clarinet integrate
```

3. **Add the contract**
```bash
# Copy the contract to contracts/prizeport.clar
```

4. **Install dependencies**
```bash
npm install
```

## Usage

### Basic Workflow

1. **Create a Contest**
   - Deposit prize amount
   - Set entry fee, max participants, and duration
   - Contest becomes active after start block

2. **Users Enter Contest**
   - Pay entry fee (if required)
   - Receive entry number for tracking
   - Contest tracks all participants

3. **Contest Ends**
   - Automatically after end-block is reached
   - No new entries accepted

4. **Select Winner**
   - Creator calls select-winner function
   - Winner determined by block hash randomness

5. **Claim Prize**
   - Winner claims prize + entry fees
   - Platform fee automatically deducted

## Contract Functions

### Public Functions

#### `create-contest`
Creates a new prize contest.

**Parameters:**
- `title` (string-ascii 100): Contest title
- `prize-amount` (uint): Initial prize in microSTX
- `entry-fee` (uint): Fee to enter contest in microSTX
- `max-participants` (uint): Maximum number of participants
- `duration-blocks` (uint): Contest duration in blocks

**Returns:** `(response uint uint)` - Contest ID on success

**Example:**
```clarity
(contract-call? .prizeport create-contest 
    "Grand Prize Draw" 
    u1000000000  ;; 1000 STX
    u10000000    ;; 10 STX entry fee
    u100         ;; 100 max participants
    u1440        ;; ~10 days (assuming 10 min blocks)
)
```

#### `enter-contest`
Enter an active contest.

**Parameters:**
- `contest-id` (uint): ID of the contest to enter

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .prizeport enter-contest u1)
```

#### `select-winner`
Select a winner for an ended contest (creator only).

**Parameters:**
- `contest-id` (uint): ID of the contest

**Returns:** `(response uint uint)` - Winner's entry number

**Example:**
```clarity
(contract-call? .prizeport select-winner u1)
```

#### `claim-prize`
Claim prize for a won contest (winner only).

**Parameters:**
- `contest-id` (uint): ID of the contest

**Returns:** `(response uint uint)` - Amount claimed

**Example:**
```clarity
(contract-call? .prizeport claim-prize u1)
```

#### `cancel-contest`
Cancel a contest with no participants (creator only).

**Parameters:**
- `contest-id` (uint): ID of the contest

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .prizeport cancel-contest u1)
```

#### `update-platform-fee`
Update platform fee percentage (owner only).

**Parameters:**
- `new-fee` (uint): New fee percentage (0-20)

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .prizeport update-platform-fee u3) ;; Set to 3%
```

### Read-Only Functions

#### `get-contest`
Retrieve contest details.

**Parameters:**
- `contest-id` (uint): Contest ID

**Returns:** Contest data or none

**Example:**
```clarity
(contract-call? .prizeport get-contest u1)
```

#### `get-participant-entry`
Get participant's entry details for a contest.

**Parameters:**
- `contest-id` (uint): Contest ID
- `participant` (principal): Participant's address

**Returns:** Entry data or none

#### `get-participant-contests`
Get all contests a participant has entered.

**Parameters:**
- `participant` (principal): Participant's address

**Returns:** List of contest IDs

#### `get-platform-earnings`
Get platform earnings for a user.

**Parameters:**
- `user` (principal): User's address

**Returns:** Total earnings in microSTX

#### `get-current-contest-nonce`
Get the current contest ID counter.

**Returns:** Current nonce value

#### `get-platform-fee-percentage`
Get current platform fee percentage.

**Returns:** Fee percentage (0-100)

## Data Structures

### Contest Map
```clarity
{
    creator: principal,
    title: (string-ascii 100),
    prize-amount: uint,
    entry-fee: uint,
    max-participants: uint,
    current-participants: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    winner: (optional principal),
    prize-claimed: bool
}
```

### Contest Participant Entry
```clarity
{
    entry-block: uint,
    entry-number: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation requires contract/contest owner |
| u101 | `err-not-found` | Contest or entry not found |
| u102 | `err-already-exists` | Already entered or already claimed |
| u103 | `err-insufficient-funds` | Contest is full |
| u104 | `err-contest-not-active` | Contest is not active |
| u105 | `err-contest-ended` | Contest has ended |
| u106 | `err-already-entered` | User already entered this contest |
| u107 | `err-winner-already-selected` | Winner already selected |
| u108 | `err-no-participants` | Contest has no participants |
| u109 | `err-invalid-amount` | Invalid amount provided |
| u110 | `err-not-winner` | Caller is not the winner |

## Security Considerations

### Randomness
- **Winner Selection**: Uses block hash for pseudo-randomness
- **Limitation**: Deterministic but unpredictable at contest creation
- **Mitigation**: Block hash not available at time of contest creation

### Access Control
- **Contest Operations**: Only creator can select winner and cancel
- **Prize Claiming**: Only winner can claim prize
- **Platform Settings**: Only contract owner can update fees

### Financial Security
- **Prize Escrow**: Prizes held in contract until claimed
- **Entry Fees**: Collected and added to prize pool
- **Platform Fees**: Automatically deducted on prize claim
- **Refunds**: Available on contest cancellation (no participants only)

### Best Practices
1. Always verify contest status before operations
2. Check participant count before entering
3. Ensure sufficient balance for prize + entry fees
4. Wait for contest end before selecting winner
5. Validate all inputs for valid ranges

## Testing

### Using Clarinet

1. **Unit Tests**
```bash
clarinet test
```

2. **Console Testing**
```bash
clarinet console
```

3. **Example Test Cases**

```clarity
;; Test: Create contest
(contract-call? .prizeport create-contest 
    "Test Contest" u1000000 u10000 u10 u144)

;; Test: Enter contest
(contract-call? .prizeport enter-contest u0)

;; Test: Get contest info
(contract-call? .prizeport get-contest u0)

;; Test: Select winner (after end block)
(contract-call? .prizeport select-winner u0)

;; Test: Claim prize
(contract-call? .prizeport claim-prize u0)
```

### Test Coverage

- ✅ Contest creation with valid parameters
- ✅ Entry with sufficient balance
- ✅ Prevent duplicate entries
- ✅ Respect participant limits
- ✅ Block entries after contest ends
- ✅ Winner selection only after end
- ✅ Prize claiming by winner only
- ✅ Platform fee calculation
- ✅ Contest cancellation conditions
- ✅ Owner-only operations

## Deployment

### Mainnet Deployment

1. **Prepare deployment account**
```bash
stx make_keychain -t > keychain.json
```

2. **Fund the account**
   - Send STX to deployment address
   - Ensure sufficient balance for deployment fees

3. **Deploy contract**
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p mainnet
```

### Testnet Deployment

1. **Get testnet STX**
   - Use [Stacks Testnet Faucet](https://explorer.stacks.co/sandbox/faucet?chain=testnet)

2. **Deploy to testnet**
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

### Post-Deployment

1. Verify contract on explorer
2. Test basic functions
3. Monitor initial transactions
4. Document contract address

## Examples

### Example 1: Simple Prize Draw

```clarity
;; Creator creates a 100 STX prize draw
;; No entry fee, 50 max participants, 1 day duration
(contract-call? .prizeport create-contest 
    "Daily Draw" 
    u100000000  ;; 100 STX
    u0          ;; Free entry
    u50 
    u144        ;; ~1 day
)

;; Users enter for free
(contract-call? .prizeport enter-contest u0)

;; After 1 day, creator selects winner
(contract-call? .prizeport select-winner u0)

;; Winner claims 95 STX (100 - 5% fee)
(contract-call? .prizeport claim-prize u0)
```

### Example 2: Raffle with Entry Fees

```clarity
;; Creator creates a 1000 STX raffle
;; 10 STX entry fee, 100 max participants
(contract-call? .prizeport create-contest 
    "Grand Raffle" 
    u1000000000 
    u10000000   ;; 10 STX entry
    u100 
    u1440       ;; ~10 days
)

;; 50 users enter (500 STX in fees)
;; Total prize pool: 1500 STX

;; Winner claims 1425 STX (1500 - 5% fee)
;; Platform receives 75 STX fee
```

### Example 3: Querying Contest Data

```clarity
;; Get contest details
(contract-call? .prizeport get-contest u1)

;; Check if user entered
(contract-call? .prizeport get-participant-entry u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get all contests user entered
(contract-call? .prizeport get-participant-contests 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check platform earnings
(contract-call? .prizeport get-platform-earnings contract-owner)
```

## Gas Costs (Approximate)

| Operation | Estimated Cost |
|-----------|----------------|
| Create Contest | ~5,000 microSTX |
| Enter Contest | ~3,000 microSTX |
| Select Winner | ~4,000 microSTX |
| Claim Prize | ~4,500 microSTX |
| Cancel Contest | ~3,500 microSTX |
| Read-Only Calls | ~1,000 microSTX |

*Note: Actual costs vary based on network congestion*

## Roadmap

### Version 1.0 (Current)
- ✅ Basic contest creation
- ✅ Entry management
- ✅ Winner selection
- ✅ Prize distribution

### Version 2.0 (Planned)
- [ ] Multi-winner support
- [ ] NFT prizes
- [ ] Scheduled contests
- [ ] Referral system
- [ ] Enhanced randomness (VRF)

### Version 3.0 (Future)
- [ ] DAO governance
- [ ] Custom prize pools
- [ ] Social features
- [ ] Mobile app integration

## Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices
- Add tests for new features
- Update documentation
- Use clear commit messages
- Ensure all tests pass

## FAQ

**Q: How is the winner selected?**
A: Winners are selected using block hash-based pseudo-randomness, making it unpredictable at contest creation time.

**Q: What happens to entry fees?**
A: Entry fees are added to the prize pool and distributed to the winner (minus platform fee).

**Q: Can I cancel a contest after users enter?**
A: No, contests can only be cancelled if no users have entered.

**Q: What's the maximum platform fee?**
A: The platform fee is capped at 20% but defaults to 5%.

**Q: How long do contests last?**
A: Contest duration is specified in blocks. Each block is approximately 10 minutes.

**Q: Can I create multiple contests?**
A: Yes, there's no limit to the number of contests you can create.

## Support

- **Documentation**: [docs.prizeport.io](https://docs.prizeport.io)
- **Discord**: [discord.gg/prizeport](https://discord.gg/prizeport)
- **Twitter**: [@PrizePort](https://twitter.com/prizeport)
- **Email**: support@prizeport.io