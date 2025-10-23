# StackStream 

StackStream revolutionizes subscription management by bringing the power of blockchain technology to recurring payment models. Service providers can register their offerings, and users can subscribe with complete transparency, automated renewals, and full control over their subscriptions.

## Features

### For Service Providers
- **Easy Registration**: Register services with customizable monthly and annual pricing
- **Revenue Tracking**: Built-in revenue analytics per provider
- **Subscriber Analytics**: Track total subscriber counts in real-time
- **Flexible Pricing**: Support for both monthly and annual subscription tiers

### For Subscribers
- **Multiple Subscription Plans**: Choose between monthly or annual billing
- **Auto-Renewal Control**: Toggle automatic renewals on/off at any time
- **Subscription Management**: Cancel subscriptions whenever needed
- **Spending Analytics**: Track total streams and spending across all subscriptions
- **Transparency**: View exact expiration blocks and remaining subscription time

### Core Capabilities
- Decentralized subscription lifecycle management
- Payment counting and history tracking
- Active/inactive status management
- Block-based expiration system (no oracle dependencies)
- Read-only functions for querying subscription and provider data

## Smart Contract Architecture

### Data Structures

#### Stream Plans (Subscriptions)
```clarity
{
  subscriber: principal,
  provider-id: uint
} → {
  activation-block: uint,
  expiration-block: uint,
  plan-tier: string-ascii,
  auto-renew-enabled: bool,
  payment-count: uint,
  is-active: bool
}
```

#### Service Providers
```clarity
{
  provider-id: uint
} → {
  provider-name: string-ascii,
  provider-description: string-ascii,
  monthly-rate: uint,
  annual-rate: uint,
  total-subscribers: uint,
  is-active: bool
}
```

## Functions

### Public Functions (Write Operations)

#### `register-provider`
Register a new service provider with pricing tiers.
```clarity
(register-provider 
  provider-id
  provider-name
  provider-description
  monthly-rate
  annual-rate)
```

#### `activate-stream`
Subscribe to a service provider with monthly or annual billing.
```clarity
(activate-stream provider-id is-annual-plan)
```

#### `renew-stream`
Manually renew an existing subscription.
```clarity
(renew-stream provider-id)
```

#### `cancel-stream`
Cancel an active subscription (disables auto-renewal and marks inactive).
```clarity
(cancel-stream provider-id)
```

#### `toggle-auto-renew`
Enable or disable automatic renewal for a subscription.
```clarity
(toggle-auto-renew provider-id)
```

### Read-Only Functions (Query Operations)

#### `is-stream-active`
Check if a subscription is currently active.
```clarity
(is-stream-active subscriber provider-id)
```

#### `get-stream-details`
Retrieve complete subscription information.
```clarity
(get-stream-details subscriber provider-id)
```

#### `get-provider-info`
Get service provider details and statistics.
```clarity
(get-provider-info provider-id)
```

#### `get-subscriber-stats`
View subscriber's total streams and spending.
```clarity
(get-subscriber-stats subscriber)
```

#### `get-provider-revenue`
Check total revenue earned by a provider.
```clarity
(get-provider-revenue provider-id)
```

#### `blocks-until-expiration`
Calculate remaining blocks until subscription expires.
```clarity
(blocks-until-expiration subscriber provider-id)
```

## Subscription Duration

- **Monthly Plan**: ~720 blocks (approximately 30 days)
- **Annual Plan**: ~6,570 blocks (approximately 365 days)

*Note: Stacks blocks are mined approximately every 10 minutes*

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | `err-unauthorized` | Caller lacks required permissions |
| u2 | `err-insufficient-funds` | Insufficient balance for operation |
| u3 | `err-stream-not-found` | Subscription or provider not found |
| u4 | `err-already-active` | Active subscription already exists |
| u5 | `err-stream-expired` | Subscription has expired |
| u6 | `err-invalid-input` | Invalid parameter provided |
| u7 | `err-invalid-tier` | Invalid subscription tier |
| u8 | `err-payment-failed` | Payment processing failed |
| u9 | `err-cannot-cancel` | Cannot cancel inactive subscription |

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/yourusername/stackstream.git
cd stackstream
```

2. Install dependencies:
```bash
clarinet install
```

3. Run tests:
```bash
clarinet test
```

### Deployment

1. Configure your deployment settings in `Clarinet.toml`
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Register a Service Provider
```clarity
(contract-call? .stackstream register-provider 
  u1 
  "Premium Streaming" 
  "High-quality video streaming service with 4K content"
  u50000
  u500000)
```

### Subscribe to a Service
```clarity
;; Monthly subscription
(contract-call? .stackstream activate-stream u1 false)

;; Annual subscription
(contract-call? .stackstream activate-stream u1 true)
```

### Check Subscription Status
```clarity
(contract-call? .stackstream is-stream-active tx-sender u1)
```

### Cancel Subscription
```clarity
(contract-call? .stackstream cancel-stream u1)
```

## Security Considerations

- Only the contract creator can register new service providers
- Subscriptions are tied to specific principal addresses
- All state changes are immutable and recorded on-chain
- Provider IDs are limited to u1000 maximum
- Price limits enforced (max 1,000,000 STX per tier)


## Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Testing

Run the test suite:
```bash
clarinet test
```

Run with coverage:
```bash
clarinet test --coverage
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with [Clarity](https://docs.stacks.co/clarity) smart contract language
- Powered by [Stacks Blockchain](https://www.stacks.co/)
- Inspired by the need for transparent subscription management

## Contact

- Project Link: [https://github.com/yourusername/stackstream](https://github.com/yourusername/stackstream)
- Documentation: [https://docs.stackstream.io](https://docs.stackstream.io)
- Twitter: [@StackStream](https://twitter.com/stackstream)



**Made with  for the Stacks ecosystem**