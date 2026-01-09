RightsNet is a decentralized smart contract system built on the Stacks blockchain for recording and tracking verified human rights violations. The platform provides an immutable, transparent ledger for documenting abuses, enabling organizations, watchdogs, and verified reporters to maintain accountability records that cannot be altered or censored.

## Overview

This registry system allows authorized entities to submit detailed records of human rights violations, update their status as situations evolve, and maintain a permanent chain of custody for evidence and documentation. Each entry is timestamped, categorized, and linked to geographical and institutional contexts.

## Core Features

- **Verified Abuse Recording**: Submit detailed reports of human rights violations with comprehensive metadata
- **Multi-tier Authorization**: Contract owner, authorized organizations, and verified reporters with different permission levels
- **Violation Categories**: Structured classification system (torture, unlawful detention, forced disappearance, extrajudicial killing, restricted movement, denial of fair trial, freedom of expression violations, and other)
- **Status Tracking**: Monitor investigation progress (reported, under investigation, verified, resolved, dismissed)
- **Severity Levels**: Classify incidents by impact (low, medium, high, critical)
- **Location Tracking**: Geographic context for each violation
- **Institutional Accountability**: Link violations to responsible entities
- **Evidence Management**: Attach documentation hashes for verification
- **Statistical Reporting**: Query violation counts by country, category, severity, and status
- **Immutable Audit Trail**: Permanent record of all submissions and updates

## Contract Architecture

The system uses a single-contract design with role-based access control:

- **Contract Owner**: Full administrative control, can authorize organizations and reporters
- **Authorized Organizations**: Can submit reports, verify violations, and update statuses
- **Verified Reporters**: Can submit initial reports
- **Public**: Read-only access to all violation records

## Data Model

Each violation record contains:
- Unique incident ID
- Submitter principal (reporter or organization)
- Victim count
- Violation category and severity
- Detailed description
- Location (country and region)
- Responsible institution
- Evidence hash for documentation
- Current status
- Block height for temporal tracking

## Security Features

- Principal-based authentication
- Hierarchical authorization system
- Input validation on all submissions
- Immutable record storage
- Owner-only administrative functions

## Usage

### Authorization

```clarity
;; Authorize an organization
(contract-call? .rights-registry authorize-organization 'SP...)

;; Add verified reporter
(contract-call? .rights-registry add-verified-reporter 'SP...)
```

### Submitting Violations

```clarity
;; Record a new violation
(contract-call? .rights-registry record-violation
  u5                           ;; victim count
  u3                           ;; category (forced-disappearance)
  "Arbitrary detention without charges"
  "Country Name"
  "Region Name"
  "Institution Name"
  0x1234...                    ;; evidence hash
  u3)                          ;; severity (high)
```

### Querying Data

```clarity
;; Get violation details
(contract-call? .rights-registry get-violation u1)

;; Get statistics by country
(contract-call? .rights-registry get-violations-by-country "Country Name")
```

## Development

This project uses Clarinet for development and testing.

### Prerequisites

- Clarinet CLI installed
- Node.js for testing framework

### Commands

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local devnet
clarinet integrate
```

## Project Structure

```
RightsNet/
├── contracts/
│   └── rights-registry.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT

## Contributing

This is a human rights accountability tool. Contributions should prioritize accuracy, security, and immutability of records.
