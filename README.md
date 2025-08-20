# 🌍 Cross-Border Remittance Contract

A Clarity smart contract for low-cost global money transfers with multi-currency support and automated exchange rate conversion.

## 🚀 Features

- 💱 **Multi-currency Support** - Transfer between different currencies
- 📊 **Dynamic Exchange Rates** - Real-time rate management 
- 💰 **Low Fee Structure** - Competitive base fees + percentage rates
- 🔄 **Transfer Tracking** - Complete transaction lifecycle management
- 💳 **Balance Management** - Deposit/withdraw functionality
- ⚡ **Fast Settlement** - Instant cross-border transfers

## 📋 Contract Functions

### 💼 User Functions

#### `deposit(currency, amount)`
Deposit funds to your account balance
```clarity
(contract-call? .cross-border-remittance deposit "USD" u1000)
```

#### `withdraw(currency, amount)`
Withdraw funds from your account balance
```clarity
(contract-call? .cross-border-remittance withdraw "USD" u500)
```

#### `initiate-transfer(recipient, amount, from-currency, to-currency)`
Start a new cross-border transfer
```clarity
(contract-call? .cross-border-remittance initiate-transfer 'ST1RECIPIENT... u1000 "USD" "EUR")
```

#### `complete-transfer(transfer-id)`
Complete a pending transfer (converts currency and credits recipient)
```clarity
(contract-call? .cross-border-remittance complete-transfer u1)
```

#### `cancel-transfer(transfer-id)`
Cancel your pending transfer (refunds sender)
```clarity
(contract-call? .cross-border-remittance cancel-transfer u1)
```

### 👀 Read-Only Functions

#### `get-user-balance(user, currency)`
Check account balance for specific currency
```clarity
(contract-call? .cross-border-remittance get-user-balance tx-sender "USD")
```

#### `get-transfer(transfer-id)`
View transfer details and status
```clarity
(contract-call? .cross-border-remittance get-transfer u1)
```

#### `get-exchange-rate(from-currency, to-currency)`
View current exchange rate
```clarity
(contract-call? .cross-border-remittance get-exchange-rate "USD" "EUR")
```

#### `calculate-fees(amount)`
Preview transfer fees
```clarity
(contract-call? .cross-border-remittance calculate-fees u1000)
```

### 🔐 Admin Functions

#### `set-exchange-rate(from-currency, to-currency, rate, decimals)`
Update exchange rates (owner only)
```clarity
(contract-call? .cross-border-remittance set-exchange-rate "USD" "EUR" u85 u2)
```

#### `update-fees(base-fee, fee-rate)`
Modify fee structure (owner only)
```clarity
(contract-call? .cross-border-remittance update-fees u1000 u100)
```

## 💡 Usage Examples

### Basic Transfer Flow

1. **Deposit funds**
```clarity
(contract-call? .cross-border-remittance deposit "USD" u10000)
```

2. **Check exchange rate**
```clarity
(contract-call? .cross-border-remittance get-exchange-rate "USD" "EUR")
```

3. **Initiate transfer**
```clarity
(contract-call? .cross-border-remittance initiate-transfer 'ST1RECIPIENT... u1000 "USD" "EUR")
```

4. **Complete transfer**
```clarity
(contract-call? .cross-border-remittance complete-transfer u1)
```

### Admin Setup

1. **Set exchange rates**
```clarity
(contract-call? .cross-border-remittance set-exchange-rate "USD" "EUR" u85 u2)
(contract-call? .cross-border-remittance set-exchange-rate "EUR" "USD" u117 u2)
```

2. **Configure fees**
```clarity
(contract-call? .cross-border-remittance update-fees u500 u50)
```

## 🏗️ Architecture

### Data Structures

- **Transfers** - Track transaction details, status, and timestamps
- **User Balances** - Multi-currency account balances
- **Exchange Rates** - Currency conversion rates with decimal precision

### Transfer States

- `pending` - Transfer initiated, awaiting completion
- `completed` - Transfer processed and funds delivered
- `cancelled` - Transfer cancelled and funds refunded

## 📊 Fee Structure

- **Base Fee** - Fixed fee per transfer (default: 1000 units)
- **Percentage Rate** - Variable fee based on amount (default: 1% = 100/10000)
- **Total Fee** = Base Fee + (Amount × Rate / 10000)

## 🛠️ Development

### Testing
```bash
clarinet test
```

### Local Deployment
```bash
clarinet deploy --testnet
```

## 🔒 Security

- Owner-only admin functions
- Balance validation before transfers
- Transfer state validation
- Integer overflow protection

## 📝 License

MIT License - feel free to use and modify for your projects!
