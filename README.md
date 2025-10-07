# 🗳️ NFT Holders Voting Contract

A Clarity smart contract that enables voting exclusively for NFT holders, demonstrating composability between contracts on the Stacks blockchain.

## 🌟 Features

- ✅ **NFT-Gated Voting**: Only holders of specific NFTs can participate in voting
- 🏗️ **Proposal Creation**: Anyone can create proposals with custom duration
- ⚖️ **Weighted Voting**: Vote weight is determined by the number of NFTs owned
- 🔒 **One Vote Per Address**: Prevents double voting on the same proposal
- 📊 **Real-time Results**: Track voting progress and final outcomes
- 🎯 **Proposal Execution**: Automatic execution tracking for passed proposals

## 🚀 Quick Start

### Prerequisites

- Clarinet installed
- Stacks wallet for testing

### Installation

```bash
clarinet new voting-nft-project
cd voting-nft-project
```

Copy the contract files into the `contracts/` directory.

### Testing

```bash
clarinet console
```

## 📋 Contract Functions

### 🏛️ Administrative Functions

- `set-nft-contract(principal)` - Set the NFT contract address (owner only)
- `create-proposal(title, description, duration)` - Create a new voting proposal

### 🗳️ Voting Functions

- `vote(proposal-id, vote-choice, nft-ids)` - Cast vote using owned NFTs
- `execute-proposal(proposal-id)` - Execute a passed proposal

### 📖 Read-Only Functions

- `get-proposal(proposal-id)` - Get proposal details
- `get-vote(proposal-id, voter)` - Get specific vote information
- `get-proposal-results(proposal-id)` - Get voting results and status
- `is-proposal-active(proposal-id)` - Check if voting is ongoing
- `has-voting-ended(proposal-id)` - Check if voting period ended

## 💡 Usage Examples

### Creating a Proposal

```clarity
(contract-call? .voting-with-nft-holders-only create-proposal 
  "Increase community fund" 
  "Proposal to allocate 1000 STX to community development" 
  u1000)
```

### Voting on a Proposal

```clarity
(contract-call? .voting-with-nft-holders-only vote 
  u1 
  true 
  (list u1 u2 u3))
```

### Checking Results

```clarity
(contract-call? .voting-with-nft-holders-only get-proposal-results u1)
```

## 🔧 How It Works

1. **NFT Verification**: Contract verifies NFT ownership before allowing votes
2. **Weighted Voting**: Each NFT counts as one vote weight
3. **Composability**: Integrates with any NFT contract following the standard
4. **Governance**: Proposals pass when yes votes exceed no votes

## 🛡️ Security Features

- Owner-only administrative functions
- NFT ownership verification
- Double-voting prevention
- Voting period enforcement
- Input validation and error handling

## 🎯 Error Codes

- `u100` - Not authorized
- `u101` - Proposal not found
- `u102` - Voting period ended
- `u103` - Voting not ended yet
- `u104` - Already voted
- `u105` - Not an NFT holder
- `u106` - Invalid vote

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

This project is open source and available under the MIT License.
```

**Git Commit Message:**
```
feat: implement NFT-gated voting system with weighted votes and composability
```

**GitHub Pull Request Title:**
```
🗳️ Add NFT Holders Only Voting Contract with Composability Features
```

**GitHub Pull Request Description:**
```
## Summary
Added a complete NFT-gated voting system that demonstrates contract composability on Stacks blockchain.

## What's Added
- **Main Contract**: `voting-with-nft-holders-only.clar` - Core voting logic with NFT verification
- **Sample NFT Contract**: `sample-nft.clar` - Reference NFT implementation for testing
- **Documentation**: Comprehensive README with usage examples and API reference

## Key Features
✅ NFT ownership verification before voting
✅ Weighted voting based on NFT count
✅ Proposal creation and management
✅ Real-time vote tracking and results
✅ Security measures against double voting
✅ Contract composability demonstration

## Technical Implementation
- Uses contract-call for NFT verification
- Implements weighted voting mechanism
- Includes comprehensive error handling
- Follows Clarity best practices
- Ready for production deployment

This MVP demonstrates how to build composable smart contracts that interact with NFT collections for governance purposes.
