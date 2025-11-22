# RealmTrade

A decentralized protocol for tokenizing metaverse land parcels, enabling digital property markets and virtual world economic growth on the Stacks blockchain.

## Overview

RealmTrade is a virtual real estate protocol that allows users to mint, trade, and manage tokenized land parcels across different metaverse worlds. Built with Clarity smart contracts on Stacks, it provides a secure and transparent marketplace for virtual property ownership.

## Features

- **NFT-Based Land Ownership**: Each virtual land parcel is represented as a unique non-fungible token (SIP-009 compliant)
- **Coordinate-Based Registry**: Prevent duplicate parcels with a coordinate system that maps world-id and x/y coordinates
- **Decentralized Marketplace**: List and purchase land parcels directly through smart contracts
- **Multi-World Support**: Manage parcels across different metaverse worlds with unique world identifiers
- **Platform Fee System**: Configurable transaction fees (default 2.5%) with owner-controlled adjustments
- **Comprehensive Statistics**: Track total parcels, trading volume, and per-world metrics
- **Secure Transfers**: Direct peer-to-peer parcel transfers with ownership verification

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-009 (Non-Fungible Token)
- **Contract Version**: 1.0.0

### Data Structures

#### Virtual Land Parcels
```clarity
{
    owner: principal,
    world-id: (string-ascii 50),
    x-coordinate: int,
    y-coordinate: int,
    size: uint,
    created-at: uint,
    last-sale-price: uint
}
```

#### Market Listings
```clarity
{
    seller: principal,
    price: uint,
    listed-at: uint
}
```

### Constants

- **Platform Fee**: 2.5% (250 basis points, adjustable up to 10%)
- **Coordinate Range**: -1,000,000 to 1,000,000 for both x and y axes

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js v16 or higher
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RealmTrade
```

2. Install dependencies:
```bash
cd RealmTrade_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Minting a New Parcel

Mint a virtual land parcel at specific coordinates in a metaverse world:

```clarity
(contract-call? .RealmTrade mint-parcel
    "metaverse-alpha"  ;; world-id
    100                ;; x-coordinate
    200                ;; y-coordinate
    u1000              ;; size in square units
)
```

### Listing a Parcel for Sale

List your parcel on the marketplace:

```clarity
(contract-call? .RealmTrade list-parcel
    u1              ;; parcel-id
    u1000000000     ;; price in microSTX (1000 STX)
)
```

### Purchasing a Listed Parcel

Buy a parcel from the marketplace:

```clarity
(contract-call? .RealmTrade buy-parcel u1)
```

### Removing a Listing

Unlist your parcel from the marketplace:

```clarity
(contract-call? .RealmTrade unlist-parcel u1)
```

### Transferring a Parcel

Transfer ownership to another user:

```clarity
(contract-call? .RealmTrade transfer-parcel
    u1                                          ;; parcel-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; recipient
)
```

## Contract Functions Documentation

### Public Functions

#### mint-parcel
```clarity
(mint-parcel (world-id (string-ascii 50)) (x-coord int) (y-coord int) (size uint))
```
Mints a new virtual land parcel NFT with specified coordinates and size.

**Parameters:**
- `world-id`: Identifier for the metaverse world
- `x-coord`: X-axis coordinate (-1,000,000 to 1,000,000)
- `y-coord`: Y-axis coordinate (-1,000,000 to 1,000,000)
- `size`: Size of the parcel in square units

**Returns:** `(response uint uint)` - Parcel ID on success

**Errors:**
- `err-invalid-coordinates` (u108): Coordinates out of valid range
- `err-parcel-already-exists` (u106): Coordinates already occupied

#### list-parcel
```clarity
(list-parcel (parcel-id uint) (price uint))
```
Lists a parcel for sale on the marketplace.

**Parameters:**
- `parcel-id`: ID of the parcel to list
- `price`: Sale price in microSTX

**Returns:** `(response bool uint)`

**Errors:**
- `err-parcel-not-found` (u104): Parcel does not exist
- `err-not-token-owner` (u101): Caller is not the owner
- `err-invalid-price` (u105): Price must be greater than zero

#### unlist-parcel
```clarity
(unlist-parcel (parcel-id uint))
```
Removes a parcel listing from the marketplace.

**Parameters:**
- `parcel-id`: ID of the parcel to unlist

**Returns:** `(response bool uint)`

**Errors:**
- `err-listing-not-found` (u102): No active listing found
- `err-not-token-owner` (u101): Caller is not the seller

#### buy-parcel
```clarity
(buy-parcel (parcel-id uint))
```
Purchases a listed parcel, transferring STX to seller and NFT to buyer.

**Parameters:**
- `parcel-id`: ID of the parcel to purchase

**Returns:** `(response bool uint)`

**Errors:**
- `err-listing-not-found` (u102): Parcel not listed for sale
- `err-parcel-not-found` (u104): Parcel does not exist

**Note:** Automatically deducts platform fee and transfers it to contract owner.

#### transfer-parcel
```clarity
(transfer-parcel (parcel-id uint) (recipient principal))
```
Transfers parcel ownership to another user (removes any active listing).

**Parameters:**
- `parcel-id`: ID of the parcel to transfer
- `recipient`: Principal address of the recipient

**Returns:** `(response bool uint)`

**Errors:**
- `err-parcel-not-found` (u104): Parcel does not exist
- `err-not-token-owner` (u101): Caller is not the owner

#### set-platform-fee
```clarity
(set-platform-fee (new-fee-percent uint))
```
Updates the platform fee percentage (owner only).

**Parameters:**
- `new-fee-percent`: New fee in basis points (max 1000 = 10%)

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Caller is not contract owner
- `err-invalid-price` (u105): Fee exceeds maximum (10%)

### Read-Only Functions

#### get-parcel
```clarity
(get-parcel (parcel-id uint))
```
Retrieves complete parcel metadata.

**Returns:** `(optional parcel-data)`

#### get-listing
```clarity
(get-listing (parcel-id uint))
```
Retrieves listing details for a parcel.

**Returns:** `(optional listing-data)`

#### get-owner
```clarity
(get-owner (parcel-id uint))
```
Gets the current owner of a parcel.

**Returns:** `(response (optional principal) uint)`

#### get-parcel-by-coordinates
```clarity
(get-parcel-by-coordinates (world-id (string-ascii 50)) (x-coord int) (y-coord int))
```
Looks up a parcel by its world and coordinates.

**Returns:** `(optional parcel-data)`

#### get-user-parcel-count
```clarity
(get-user-parcel-count (user principal))
```
Gets the number of parcels owned by a user.

**Returns:** `uint`

#### get-world-stats
```clarity
(get-world-stats (world-id (string-ascii 50)))
```
Retrieves statistics for a specific world.

**Returns:** `(optional {total-parcels: uint, total-volume: uint})`

#### get-platform-stats
```clarity
(get-platform-stats)
```
Retrieves overall platform statistics.

**Returns:** `(response {total-parcels: uint, total-volume: uint, next-parcel-id: uint} uint)`

#### get-platform-fee
```clarity
(get-platform-fee)
```
Gets the current platform fee percentage.

**Returns:** `(response uint uint)`

#### get-contract-owner
```clarity
(get-contract-owner)
```
Gets the contract owner's principal.

**Returns:** `(response principal uint)`

## Deployment Guide

### Local Deployment (Clarinet)

1. Initialize Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy .RealmTrade
```

3. Test contract interactions:
```clarity
(contract-call? .RealmTrade mint-parcel "test-world" 0 0 u100)
```

### Testnet Deployment

1. Configure your `Clarinet.toml` with testnet settings

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/testnet.yaml
```

### Mainnet Deployment

1. Ensure thorough testing and security audits are completed

2. Configure mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

3. Review deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/mainnet.yaml
```

## Security Notes

### Best Practices

1. **Ownership Verification**: All transfer and listing operations verify that the caller owns the parcel before proceeding

2. **Coordinate Validation**: Coordinates are validated to prevent integer overflow and maintain system integrity

3. **Duplicate Prevention**: The coordinate registry ensures no two parcels can exist at the same location in a world

4. **Fee Limits**: Platform fees are capped at 10% to protect users from excessive charges

5. **Atomic Transactions**: All buy operations are atomic, ensuring both payment and NFT transfer succeed or fail together

### Security Considerations

- **Front-Running**: Be aware that marketplace transactions on public blockchains can be vulnerable to front-running attacks
- **Price Validation**: Always validate listing prices are reasonable before purchasing
- **Owner Control**: The contract owner has the ability to adjust platform fees; ensure this account is properly secured
- **Testing**: Thoroughly test all functions on testnet before mainnet deployment
- **Auditing**: Consider professional smart contract audits before handling significant value

### Error Codes Reference

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-token-owner | Caller does not own the specified parcel |
| u102 | err-listing-not-found | No listing exists for the parcel |
| u103 | err-insufficient-funds | Insufficient STX balance |
| u104 | err-parcel-not-found | Parcel ID does not exist |
| u105 | err-invalid-price | Price is invalid (zero or exceeds limits) |
| u106 | err-parcel-already-exists | Coordinates already occupied |
| u107 | err-not-listed | Parcel is not listed for sale |
| u108 | err-invalid-coordinates | Coordinates out of valid range |
| u109 | err-transfer-failed | NFT transfer operation failed |

## Development

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for continuous testing
npm run test:watch
```

### Project Structure

```
RealmTrade/
├── README.md
├── RealmTrade_contract/
│   ├── contracts/
│   │   └── RealmTrade.clar
│   ├── tests/
│   ├── package.json
│   ├── tsconfig.json
│   └── .vscode/
└── .gitignore
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

Built with Clarity on Stacks blockchain
