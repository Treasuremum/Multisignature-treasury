# Enhanced Multi-Signature Treasury Vault

A production-ready, feature-rich multi-signature treasury vault smart contract built on the Stacks blockchain. This contract provides enterprise-grade security features including multi-signature approvals, timelocked withdrawals, spending limits, emergency controls, and comprehensive audit logging.

##  Features

### Core Functionality
- **Multi-Signature Approvals**: Configurable threshold for transaction approvals
- **Guardian Management**: Add/remove guardians with proper authorization
- **Standard Operations**: Propose, approve, and execute vault operations
- **Audit Trail**: Complete operation history for compliance and transparency

### Advanced Security Features
- **Timelocked Withdrawals**: Schedule withdrawals with mandatory waiting periods
- **Daily Spending Limits**: Per-guardian spending caps to prevent unauthorized large transfers
- **Vault Freezing**: Emergency stop mechanism to halt all operations
- **Emergency Withdrawals**: Special procedure requiring unanimous guardian approval
- **Duplicate Prevention**: Guards against double-approval attacks

### Operational Controls
- **Dynamic Threshold Updates**: Modify approval requirements as needed
- **Block Height Simulation**: Built-in testing utilities
- **Comprehensive Error Handling**: Clear error messages for debugging
- **Event Logging**: Detailed operation logs for auditing


##  Quick Start

### Installation

1. Clone the repository:
```bash
git clone https://github.com/yourusername/multisig-treasury-vault.git
cd multisig-treasury-vault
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

##  Usage Examples

### Initialize the Vault

```clarity
(contract-call? .treasury-vault initialize-vault 
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
        'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
  u2  ;; Requires 2 out of 3 approvals
)
```

### Propose a Transaction

```clarity
(contract-call? .treasury-vault propose-operation
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; Beneficiary
  u1000000  ;; 1 STX (in microSTX)
)
;; Returns: (ok u0) - Operation ID
```

### Approve a Transaction

```clarity
(contract-call? .treasury-vault approve-operation u0)
;; Returns: (ok true)
```

### Execute a Transaction

```clarity
(contract-call? .treasury-vault execute-operation u0)
;; Returns: (ok true) - Transfers funds to beneficiary
```

### Set Daily Spending Limit

```clarity
(contract-call? .treasury-vault set-guardian-spending-limit
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u5000000  ;; 5 STX daily limit
)
```

### Schedule a Timelocked Withdrawal

```clarity
(contract-call? .treasury-vault schedule-withdrawal
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; Beneficiary
  u10000000  ;; 10 STX
  u144  ;; Lock for ~1 day (144 blocks)
)
```

### Emergency Controls

#### Freeze the Vault
```clarity
(contract-call? .treasury-vault freeze-vault)
```

#### Initiate Emergency Withdrawal
```clarity
(contract-call? .treasury-vault initiate-emergency-withdrawal
  u50000000  ;; 50 STX
  "Critical security incident - unauthorized access detected"
)
```

##  Contract Functions

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-vault-operation` | Retrieve operation details | Operation data or none |
| `get-guardian-list` | Get all vault guardians | List of principals |
| `get-approval-threshold` | Get current approval threshold | uint |
| `is-guardian` | Check if account is a guardian | bool |
| `get-guardian-daily-limit` | Get guardian's daily spending limit | uint or none |
| `get-scheduled-withdrawal` | Get scheduled withdrawal details | Withdrawal data or none |
| `get-current-block` | Get simulated block height | uint |
| `is-vault-frozen` | Check if vault is frozen | bool |
| `is-emergency-mode` | Check if emergency mode active | bool |
| `get-daily-spending` | Get guardian's daily spending | uint |
| `get-operation-log` | Retrieve audit log entry | Log data or none |

### Public Functions

| Function | Description | Authorization |
|----------|-------------|---------------|
| `initialize-vault` | Initialize vault with guardians | Deployer only |
| `propose-operation` | Create new operation | Guardian only |
| `approve-operation` | Approve pending operation | Guardian only |
| `execute-operation` | Execute approved operation | Guardian only |
| `schedule-withdrawal` | Create timelocked withdrawal | Guardian only |
| `approve-scheduled-withdrawal` | Approve scheduled withdrawal | Guardian only |
| `execute-scheduled-withdrawal` | Execute timelocked withdrawal | Guardian only |
| `add-guardian` | Add new guardian | Guardian only |
| `remove-guardian` | Remove existing guardian | Guardian only |
| `set-guardian-spending-limit` | Set daily spending cap | Guardian only |
| `freeze-vault` | Emergency stop all operations | Guardian only |
| `unfreeze-vault` | Resume normal operations | Guardian only |
| `initiate-emergency-withdrawal` | Start emergency withdrawal | Guardian only |
| `approve-emergency-withdrawal` | Approve emergency withdrawal | Guardian only |
| `execute-emergency-withdrawal` | Complete emergency withdrawal | Guardian only |
| `update-threshold` | Change approval threshold | Guardian only |
| `set-block-height` | Set simulated block height | Guardian only |
| `advance-block-height` | Increment block height by 1 | Any |

##  Security Considerations

### Access Control
- All sensitive operations require guardian authorization
- Initialization is restricted to contract deployer
- Emergency withdrawals require unanimous approval

### Attack Prevention
- Duplicate approval protection
- Daily spending limits enforcement
- Vault freezing capability
- Comprehensive input validation

### Best Practices
1. **Use Strong Approval Thresholds**: Set threshold to at least 51% of guardians
2. **Enable Daily Limits**: Implement spending caps for additional security
3. **Regular Audits**: Review operation logs periodically
4. **Test Thoroughly**: Use testnet extensively before mainnet deployment
5. **Secure Key Management**: Store guardian private keys using hardware wallets
6. **Monitor Activity**: Set up alerts for vault operations

##  Testing

Run the complete test suite:

```bash
clarinet test
```

Run specific test file:

```bash
clarinet test tests/vault-operations.test.ts
```

##  License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

##  Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro Systems for development tools
- Clarity language documentation and community
- Open-source multi-sig wallet implementations for inspiration

##  Support

- **Documentation**: [Full documentation](https://docs.yourproject.com)
- **Issues**: [GitHub Issues](https://github.com/yourusername/multisig-treasury-vault/issues)
- **Discord**: [Join our community](https://discord.gg/yourserver)
- **Twitter**: [@YourProject](https://twitter.com/yourproject)

##  Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Hiro Wallet](https://www.hiro.so/wallet)

