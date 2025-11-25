# filmRight

A Clarity smart contract for tokenizing documentary film intellectual property rights with automated royalty distribution from streaming revenue.

## Overview

filmRight enables documentary filmmakers to mint their film's IP as royalty-sharing tokens on the Stacks blockchain. The contract manages distribution rights, tracks streaming revenue from multiple platforms, and automates proportional payout calculations to token holders based on their ownership stake.

## Features

- **IP Tokenization**: Mint documentary film IP as fungible royalty tokens with configurable total supply
- **Royalty Token Management**: Transfer tokens between holders, enabling secondary markets for film IP shares
- **Distribution Rights Control**: Grant and revoke streaming platform access with customizable revenue-sharing percentages
- **Multi-Platform Revenue Tracking**: Record streaming revenue submissions from authorized platforms by period
- **Automated Royalty Calculation**: Proportional revenue distribution based on token holdings
- **Claimable Revenue System**: Token holders can claim their accumulated revenue share at any time
- **Creator Controls**: Film creators maintain authority over distribution rights and film status
- **Transparent Accounting**: On-chain tracking of all revenue submissions, distributions, and claims

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: SIP-010 compliant fungible tokens

### Contract Components

#### Data Structures

**Films Map**
- Stores film metadata, creator, token supply, revenue totals, and active status
- Tracks creation block height for audit trails

**Distribution Rights Map**
- Maps film ID and platform to authorization status
- Includes revenue-sharing percentage (0-100) and grant timestamp

**Royalty Balances Map**
- Tracks token holdings per holder and film ID
- Updated on mints, transfers, and claims

**Revenue Claimed Map**
- Records cumulative revenue claimed by each holder per film
- Prevents double-claiming and enables incremental distributions

**Platform Revenues Map**
- Logs revenue submissions by film, platform, and period
- Tracks submission timestamp and distribution status

### Security Model

**Access Controls**
- Only film creators can grant/revoke distribution rights
- Only film creators can deactivate their films
- Only authorized platforms or contract owner can submit revenue
- Any token holder can transfer their tokens
- Any token holder can claim their proportional revenue

**Error Codes**
- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Film not found
- `u103`: Already exists
- `u104`: Invalid amount
- `u105`: Insufficient balance
- `u106`: Transfer failed
- `u107`: Invalid rights
- `u108`: No revenue available

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v14+ (optional, for testing)
- Stacks wallet (Hiro Wallet, Xverse, or Leather)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd filmRight
```

2. Navigate to the contract directory:
```bash
cd filmRight_contract
```

3. Verify installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run the Clarinet console (optional):
```bash
clarinet console
```

## Usage Examples

### Minting Film IP Tokens

```clarity
;; Mint 1,000,000 royalty tokens for "Ocean's Depths Documentary"
(contract-call? .filmRight mint-film-ip "Ocean's Depths Documentary" u1000000)

;; Returns: (ok u1) - film ID
```

### Transferring Royalty Tokens

```clarity
;; Transfer 50,000 tokens from film ID 1 to another principal
(contract-call? .filmRight transfer-royalty-tokens
  u1
  u50000
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Returns: (ok true)
```

### Granting Distribution Rights

```clarity
;; Grant Netflix 80% revenue share for film ID 1
(contract-call? .filmRight grant-distribution-rights
  u1
  "Netflix"
  u80)

;; Returns: (ok true)
```

### Submitting Streaming Revenue

```clarity
;; Netflix submits $100,000 (in micro-units) for period 202401
(contract-call? .filmRight submit-streaming-revenue
  u1
  "Netflix"
  u202401
  u100000000000)

;; Returns: (ok true)
```

### Claiming Revenue Share

```clarity
;; Token holder claims their proportional revenue
(contract-call? .filmRight claim-revenue-share u1)

;; Returns: (ok [claimable-amount])
```

### Querying Film Information

```clarity
;; Get complete film information
(contract-call? .filmRight get-film-info u1)

;; Returns film metadata including title, creator, supply, revenue totals
```

### Checking Claimable Revenue

```clarity
;; Check how much revenue a holder can claim
(contract-call? .filmRight get-claimable-revenue
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1)

;; Returns: (ok [amount])
```

## Contract Functions Documentation

### Public Functions

#### mint-film-ip
```clarity
(define-public (mint-film-ip (title (string-ascii 100)) (total-supply uint)))
```
Creates a new film IP record and mints royalty tokens to the creator.

**Parameters:**
- `title`: Film title (max 100 ASCII characters)
- `total-supply`: Total number of royalty tokens to mint

**Returns:** `(ok film-id)` or error

**Access:** Any principal can mint their own film IP

---

#### transfer-royalty-tokens
```clarity
(define-public (transfer-royalty-tokens (film-id uint) (amount uint) (recipient principal)))
```
Transfers royalty tokens from sender to recipient.

**Parameters:**
- `film-id`: ID of the film
- `amount`: Number of tokens to transfer
- `recipient`: Principal receiving the tokens

**Returns:** `(ok true)` or error

**Requirements:** Sender must have sufficient balance

---

#### grant-distribution-rights
```clarity
(define-public (grant-distribution-rights (film-id uint) (platform (string-ascii 50)) (revenue-share uint)))
```
Authorizes a streaming platform to distribute the film and report revenue.

**Parameters:**
- `film-id`: ID of the film
- `platform`: Platform name (max 50 ASCII characters)
- `revenue-share`: Percentage of revenue platform keeps (0-100)

**Returns:** `(ok true)` or error

**Access:** Film creator only

---

#### revoke-distribution-rights
```clarity
(define-public (revoke-distribution-rights (film-id uint) (platform (string-ascii 50))))
```
Revokes streaming platform authorization.

**Parameters:**
- `film-id`: ID of the film
- `platform`: Platform name

**Returns:** `(ok true)` or error

**Access:** Film creator only

---

#### submit-streaming-revenue
```clarity
(define-public (submit-streaming-revenue (film-id uint) (platform (string-ascii 50)) (period uint) (amount uint)))
```
Records streaming revenue from an authorized platform.

**Parameters:**
- `film-id`: ID of the film
- `platform`: Platform name
- `period`: Revenue period identifier (e.g., 202401 for Jan 2024)
- `amount`: Revenue amount in micro-units

**Returns:** `(ok true)` or error

**Access:** Authorized platforms or contract owner

---

#### claim-revenue-share
```clarity
(define-public (claim-revenue-share (film-id uint)))
```
Claims accumulated revenue based on token holdings.

**Parameters:**
- `film-id`: ID of the film

**Returns:** `(ok claimable-amount)` or error

**Calculation:** `(holder-balance / total-supply) * total-revenue - already-claimed`

---

#### deactivate-film
```clarity
(define-public (deactivate-film (film-id uint)))
```
Marks a film as inactive (does not prevent revenue claims).

**Parameters:**
- `film-id`: ID of the film

**Returns:** `(ok true)` or error

**Access:** Film creator only

### Read-Only Functions

#### get-film-info
```clarity
(define-read-only (get-film-info (film-id uint)))
```
Retrieves complete film information.

**Returns:** Film metadata including title, creator, total-supply, streaming-revenue, total-distributed, active status, and created-at block height

---

#### get-royalty-balance
```clarity
(define-read-only (get-royalty-balance (holder principal) (film-id uint)))
```
Returns token balance for a holder.

---

#### get-distribution-rights
```clarity
(define-read-only (get-distribution-rights (film-id uint) (platform (string-ascii 50))))
```
Returns distribution rights information for a platform.

---

#### get-revenue-claimed
```clarity
(define-read-only (get-revenue-claimed (holder principal) (film-id uint)))
```
Returns cumulative revenue already claimed by a holder.

---

#### get-claimable-revenue
```clarity
(define-read-only (get-claimable-revenue (holder principal) (film-id uint)))
```
Calculates current claimable revenue for a holder.

---

#### get-platform-revenue
```clarity
(define-read-only (get-platform-revenue (film-id uint) (platform (string-ascii 50)) (period uint)))
```
Retrieves revenue submission details for a specific platform and period.

---

#### get-total-films-minted
```clarity
(define-read-only (get-total-films-minted))
```
Returns total number of films minted.

---

#### get-film-counter
```clarity
(define-read-only (get-film-counter))
```
Returns current film ID counter.

---

#### get-contract-owner
```clarity
(define-read-only (get-contract-owner))
```
Returns contract owner principal.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .filmRight mint-film-ip "Test Film" u1000000)
```

3. Run integration tests:
```bash
clarinet test
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p ./deployments/testnet.devnet-plan.yaml
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and audit contract code thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the generated plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p ./deployments/mainnet.devnet-plan.yaml
```

6. Verify contract on Stacks explorer

### Post-Deployment Verification

1. Verify contract owner:
```clarity
(contract-call? .filmRight get-contract-owner)
```

2. Test read-only functions:
```clarity
(contract-call? .filmRight get-total-films-minted)
```

3. Monitor initial transactions on block explorer

## Security Considerations

### Auditing Recommendations

- **Code Review**: Conduct thorough peer review before deployment
- **Formal Verification**: Consider formal verification of critical functions
- **Third-Party Audit**: Engage professional auditors for mainnet deployment
- **Testing**: Comprehensive unit and integration tests required

### Known Limitations

1. **Revenue Distribution**: The `claim-revenue-share` function calculates but does not actually transfer STX. Implement STX transfer mechanism for production use.

2. **Integer Division**: Revenue calculations use integer division which may result in rounding. Consider implementing precise decimal handling for production.

3. **Platform Trust**: The contract trusts authorized platforms to report accurate revenue. Consider implementing dispute resolution mechanisms.

4. **No Time Locks**: Film creators can immediately revoke platform rights. Consider implementing notice periods for production use.

5. **Single Token Pool**: All films share the same fungible token pool. Token holders should track which film IDs they hold tokens for.

### Best Practices

- **Film Creators**: Carefully vet platforms before granting distribution rights
- **Token Holders**: Regularly check and claim accumulated revenue
- **Platforms**: Submit revenue reports promptly and accurately by period
- **All Users**: Verify film IDs and amounts before transactions
- **Developers**: Implement additional validation and error handling for production

### Upgrade Considerations

Smart contracts on Stacks are immutable once deployed. Plan for upgrades by:
- Implementing clear versioning
- Maintaining upgrade documentation
- Deploying new contract versions with migration paths
- Preserving existing token holder balances

## Architecture

### Revenue Flow

1. Film creator mints IP tokens
2. Creator grants distribution rights to platforms
3. Platforms stream film and generate revenue
4. Platforms submit revenue reports by period
5. Contract accumulates total streaming revenue
6. Token holders claim proportional share anytime
7. Contract tracks claimed amounts to prevent double-claiming

### Token Economics

- **Initial Supply**: Set by creator at mint time
- **Token Type**: Fungible (divisible and transferable)
- **Revenue Distribution**: Proportional to token holdings
- **No Inflation**: Total supply fixed at creation
- **Secondary Market**: Tokens freely transferable between principals

## Development

### Project Structure

```
filmRight/
├── README.md
└── filmRight_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── filmRight.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── tests/
    ├── package.json
    └── tsconfig.json
```

### Testing

Create test files in the `tests/` directory:

```typescript
// Example test structure
import { describe, expect, it } from "vitest";

describe("filmRight contract", () => {
  it("should mint film IP tokens", () => {
    // Test implementation
  });

  it("should transfer tokens correctly", () => {
    // Test implementation
  });

  it("should calculate revenue shares accurately", () => {
    // Test implementation
  });
});
```

Run tests:
```bash
clarinet test
```

### Contributing

Contributions are welcome. Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

Specify your license here (MIT, Apache 2.0, etc.)

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [Clarity Language Reference](https://docs.stacks.co/clarity/)

## Resources

- [Stacks Blockchain Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [SIP-010 Fungible Token Standard](https://github.com/stacksgov/sips/blob/main/sips/sip-010/sip-010-fungible-token-standard.md)

## Version History

### Version 1.0.0
- Initial release
- Film IP tokenization with SIP-010 tokens
- Distribution rights management
- Streaming revenue tracking
- Automated royalty calculations
- Multi-platform support
