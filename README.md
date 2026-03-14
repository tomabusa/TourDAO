
## Overview

TourDAO revolutionizes group travel by creating a decentralized platform where travelers can:
- Pool funds for group travel experiences
- Vote on destinations and travel plans
- Share costs transparently through tokenization
- Participate in democratic decision-making for trips
- Earn rewards for successful trip organization

## Features

### Core Functionality
- **Trip Creation**: Users can propose and create new group travel experiences
- **Token-based Participation**: Each trip has its own tokenized participation system
- **Democratic Voting**: Participants vote on destinations, dates, and travel decisions
- **Fund Management**: Secure pooling and management of travel funds
- **Reputation System**: Build trust through successful trip participation
- **Refund Mechanism**: Automated refunds for cancelled or failed trips

### Smart Contract Architecture
- **tour-dao.clar**: Main contract handling trip creation, voting, and fund management
- Pure Clarity implementation with no external dependencies
- Secure fund handling with built-in safety mechanisms
- Transparent voting and decision-making processes

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- STX tokens for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd TourDAO
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

## Usage

### Creating a Trip
1. Call `create-trip` with destination, duration, and maximum participants
2. Set minimum contribution amount and voting deadline
3. Trip becomes active and open for participation

### Joining a Trip
1. Call `join-trip` with trip ID and contribution amount
2. Receive participation tokens proportional to contribution
3. Gain voting rights for trip decisions

### Voting on Trip Decisions
1. Use `vote-on-proposal` to participate in trip governance
2. Vote weight based on token holdings
3. Proposals automatically execute when thresholds are met

### Managing Funds
- Funds are held securely in the contract escrow
- Automatic release upon successful trip completion
- Refund mechanisms for cancelled trips

## Contract Functions

### Public Functions
- `create-trip`: Create a new group travel experience
- `join-trip`: Join an existing trip with STX contribution
- `leave-trip`: Leave a trip and receive refund (if allowed)
- `vote-on-proposal`: Vote on trip-related decisions
- `finalize-trip`: Complete a trip and distribute any rewards
- `cancel-trip`: Cancel a trip and process refunds

### Read-Only Functions
- `get-trip-info`: Retrieve trip details
- `get-participant-info`: Get participant's contribution and tokens
- `get-vote-status`: Check voting status for proposals
- `get-total-trips`: Get total number of created trips

## Data Structures

### Trip
- Unique trip ID
- Destination and duration
- Creator and current participants
- Fund pool and token distribution
- Voting proposals and status

### Participant
- User principal
- Contribution amount
- Token balance
- Voting power
- Reputation score

## Security Features

- Input validation for all public functions
- Overflow protection for financial calculations
- Access controls for sensitive operations
- Emergency pause functionality
- Transparent fund management

## Testing

Run the test suite with:
```bash
clarinet test
```

Tests cover:
- Trip creation and management
- Participant joining and leaving
- Voting mechanisms
- Fund handling and refunds
- Edge cases and error conditions

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure `clarinet check` passes
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Roadmap

- [ ] Multi-signature trip management
- [ ] Integration with travel booking APIs
- [ ] NFT certificates for completed trips
- [ ] Advanced reputation system
- [ ] Mobile app integration
- [ ] Cross-chain compatibility

## Support

For questions and support, please open an issue in the GitHub repository or join our community discord.

---

*Building the future of decentralized travel, one trip at a time.* 🚀