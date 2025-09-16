# Esports Tournament Platform Smart Contract

A comprehensive decentralized platform for managing competitive gaming tournaments built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract provides a complete solution for organizing and managing esports tournaments with automated player registration, bracket management, real-time scoring, transparent prize distribution, and community governance features.

## Features

### Core Functionality
- **Tournament Creation**: Organizers can create tournaments with customizable parameters
- **Player Registration**: Automated registration system with entry fee handling
- **Match Management**: Create and track matches with round-based organization
- **Scoring System**: Automated score tracking with win/loss records
- **Prize Distribution**: Transparent, proportional prize distribution based on performance
- **Tournament Phases**: Structured lifecycle management (Registration → Active → Complete)

### Administrative Features
- **Platform Administration**: Admin role management and maintenance mode
- **Tournament Control**: Organizer permissions for tournament management
- **Security**: Comprehensive error handling and access control

### Analytics
- **Player Statistics**: Win rates, match history, and performance metrics
- **Tournament Analytics**: Participation stats, prize pool tracking
- **Ranking System**: Performance-based player rankings

## Contract Architecture

### Data Structures

#### Tournaments
```clarity
{
  tournament-id: uint,
  name: string-ascii 50,
  description: string-ascii 255,
  organizer: principal,
  phase: uint,
  entry-fee: uint,
  prize-pool: uint,
  start-block: uint,
  end-block: uint,
  max-participants: uint,
  participant-count: uint
}
```

#### Players
```clarity
{
  tournament-id: uint,
  player: principal,
  registration-block: uint,
  score: uint,
  matches-played: uint,
  wins: uint
}
```

#### Matches
```clarity
{
  tournament-id: uint,
  match-id: uint,
  player-one: principal,
  player-two: principal,
  winner: optional principal,
  completion-block: optional uint,
  round: uint
}
```

### Constants

#### Tournament Phases
- `phase-registration` (0): Tournament accepting registrations
- `phase-active` (1): Tournament in progress
- `phase-complete` (2): Tournament finished, prizes claimable

#### Scoring System
- `points-for-win`: 3 points
- `points-for-loss`: 0 points
- `minimum-players`: 2 players required to start

#### System Limits
- Maximum name length: 50 characters
- Maximum description length: 255 characters
- Maximum participants: 1000 players
- Maximum entry fee: 1,000,000,000,000 microSTX
- Maximum tournament duration: 525,600 blocks (~1 year)

## Public Functions

### Tournament Management

#### `create-tournament`
Creates a new tournament with specified parameters.
```clarity
(create-tournament name description entry-fee start-block end-block max-participants)
```

#### `register-for-tournament`
Registers a player for a tournament and handles entry fee payment.
```clarity
(register-for-tournament tournament-id)
```

#### `start-tournament`
Transitions tournament from registration to active phase.
```clarity
(start-tournament tournament-id)
```

#### `complete-tournament`
Marks tournament as complete and enables prize claiming.
```clarity
(complete-tournament tournament-id)
```

### Match Management

#### `create-match`
Creates a match between two registered players.
```clarity
(create-match tournament-id player-one player-two round)
```

#### `record-match-result`
Records the outcome of a completed match.
```clarity
(record-match-result tournament-id match-id winner)
```

### Prize System

#### `claim-prize`
Allows players to claim their share of the prize pool.
```clarity
(claim-prize tournament-id)
```

### Administration

#### `transfer-admin-role`
Transfers platform administrator privileges.
```clarity
(transfer-admin-role new-admin)
```

#### `set-maintenance-mode`
Enables or disables platform maintenance mode.
```clarity
(set-maintenance-mode status)
```

## Read-Only Functions

### Information Retrieval
- `get-tournament-info`: Retrieve tournament details
- `get-player-info`: Get player statistics for a tournament
- `get-match-info`: Retrieve match details
- `get-tournament-stats`: Get comprehensive tournament statistics

### Analytics
- `get-player-ranking`: Calculate player's tournament ranking
- `get-player-win-rate`: Calculate player's win percentage
- `get-player-matches`: Get list of matches for a player
- `calculate-prize-share`: Calculate player's prize pool share

## Error Codes

The contract includes comprehensive error handling with specific error codes:

- `ERR-UNAUTHORIZED-ACCESS` (100): Insufficient permissions
- `ERR-TOURNAMENT-NOT-FOUND` (101): Tournament does not exist
- `ERR-PLAYER-ALREADY-REGISTERED` (102): Player already registered
- `ERR-REGISTRATION-CLOSED` (103): Registration period ended
- `ERR-MATCH-NOT-FOUND` (104): Match does not exist
- `ERR-INSUFFICIENT-BALANCE` (109): Insufficient STX balance
- `ERR-PRIZE-ALREADY-CLAIMED` (110): Prize already claimed
- `ERR-TOURNAMENT-NOT-COMPLETE` (115): Tournament not yet finished

## Usage Examples

### Creating a Tournament
```clarity
(contract-call? .tournament-contract create-tournament 
  "Summer Championship" 
  "Annual summer esports tournament"
  u1000000 ; 1 STX entry fee
  u1000 ; start block
  u2000 ; end block  
  u16) ; max 16 participants
```

### Registering for Tournament
```clarity
(contract-call? .tournament-contract register-for-tournament u1)
```

### Recording Match Results
```clarity
(contract-call? .tournament-contract record-match-result u1 u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Prize Distribution

The contract implements a proportional prize distribution system:
- Prize share = (Player Score / Total Tournament Score) × Prize Pool
- Players must have scored points (won matches) to be eligible
- Prizes can only be claimed after tournament completion

## Security Features

- **Access Control**: Role-based permissions for admin and organizers
- **Input Validation**: Comprehensive validation of all parameters
- **State Management**: Proper tournament phase transitions
- **Balance Verification**: STX balance checks before transfers
- **Maintenance Mode**: Platform-wide emergency stop functionality

## Deployment Requirements

- Stacks blockchain testnet or mainnet
- Clarity smart contract deployment tools
- Sufficient STX for contract deployment and operation

## Development

### Testing
Recommended to test on Stacks testnet before mainnet deployment:
1. Deploy contract to testnet
2. Create test tournaments
3. Simulate player registrations and matches
4. Verify prize distribution calculations

### Integration
The contract can be integrated with:
- Web-based tournament platforms
- Gaming applications
- Wallet interfaces for STX transactions
- Analytics dashboards