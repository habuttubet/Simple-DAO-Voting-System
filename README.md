# 🗳️ Simple DAO Voting System

A decentralized autonomous organization (DAO) voting system built on Stacks blockchain using Clarity smart contracts. Features token-weighted voting where your voting power is proportional to your token holdings! 🚀

## ✨ Features

- 🪙 **Token-weighted voting** - Your vote power equals your token balance
- 📝 **Proposal creation** - Submit proposals for the DAO to vote on
- ⏰ **Time-limited voting** - Proposals have configurable voting periods
- 🔐 **Secure voting** - One vote per proposal per address
- 📊 **Transparent results** - View detailed voting statistics and results
- 👥 **Member management** - Track DAO members and their participation
- 🎯 **Delegation support** - Transfer tokens to delegate voting power
- ⚡ **Emergency controls** - Owner can pause problematic proposals
- 🎪 **Quorum requirements** - Minimum participation needed for valid proposals

## 🏗️ Architecture

The contract manages:
- **Proposals**: Text-based proposals with voting periods
- **Votes**: Token-weighted votes (yes/no) on proposals  
- **Members**: DAO participant tracking
- **Tokens**: Internal governance token balances

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
cd Simple-DAO-Voting-System
clarinet check
```

## 📖 Usage

### 1. Join the DAO
```clarity
(contract-call? .simple-dao-voting-system join-dao)
```

### 2. Get Tokens (Owner Only)
```clarity
(contract-call? .simple-dao-voting-system mint-tokens 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u5000)
```

### 3. Create a Proposal
```clarity
(contract-call? .simple-dao-voting-system create-proposal 
    "Treasury Allocation" 
    "Allocate 50% of treasury to development fund")
```

### 4. Vote on Proposals
```clarity
;; Vote YES (true) or NO (false)
(contract-call? .simple-dao-voting-system vote u1 true)
```

### 5. Execute Completed Proposals
```clarity
(contract-call? .simple-dao-voting-system execute-proposal u1)
```

## 📋 Core Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `join-dao` | 👤 Join the DAO as a member | None |
| `mint-tokens` | 🪙 Mint tokens to an address (owner only) | `recipient`, `amount` |
| `transfer-tokens` | 💸 Transfer tokens between addresses | `recipient`, `amount` |
| `create-proposal` | 📝 Create a new proposal | `title`, `description` |
| `vote` | 🗳️ Vote on a proposal | `proposal-id`, `support` |
| `execute-proposal` | ⚡ Execute a finished proposal | `proposal-id` |
| `delegate-tokens` | 🤝 Delegate tokens to another address | `delegate`, `amount` |
| `set-quorum-percentage` | 🎪 Set quorum threshold (owner only) | `new-quorum` |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-proposal` | 📋 Get proposal details | Proposal data |
| `get-vote` | 🗳️ Get specific vote details | Vote data |
| `get-token-balance` | 💰 Get token balance | Token amount |
| `get-proposal-status` | 📊 Get proposal status | Status string |
| `get-voting-power` | ⚡ Get voting power | Token balance |
| `calculate-proposal-result` | 📈 Get proposal vote breakdown | Results object |
| `get-quorum-percentage` | 🎪 Get current quorum threshold | Percentage |
| `is-quorum-met` | ✅ Check if proposal meets quorum | Boolean |
| `calculate-quorum-threshold` | 🎯 Get required quorum tokens | Token amount |

## 🎯 Example Workflow

1. **Setup**: Owner mints initial tokens to founding members
2. **Proposal**: Member with 1000+ tokens creates proposal  
3. **Voting**: Members vote during the voting period (default 1440 blocks)
4. **Execution**: Anyone can execute the proposal after voting ends
5. **Results**: Proposal passes if yes-votes > no-votes AND quorum is met (25% participation)

## ⚙️ Configuration

- **Voting Period**: `1440` blocks (adjustable by owner)
- **Min Proposal Threshold**: `1000` tokens (adjustable by owner)
- **Quorum Percentage**: `25%` (2500/10000, adjustable by owner)
- **Initial Owner Tokens**: `10000` tokens

## 🧪 Testing

```bash
clarinet test
```

Run specific tests:
```bash
clarinet test tests/voting-system_test.ts
```

## 🔧 Development

### Project Structure
```
contracts/
  └── simple-dao-voting-system.clar    # Main contract
tests/
  └── simple-dao-voting-system_test.ts # Test suite  
settings/
  └── Devnet.toml                     # Local config
```

### Local Development
```bash
clarinet console
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run `clarinet check` and `clarinet test`
6. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

---

**Built with ❤️ using Clarity and Stacks blockchain**
