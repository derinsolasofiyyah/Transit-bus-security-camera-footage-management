# Transit Bus Security Camera Footage Management

A blockchain-based safety surveillance platform for storing video recordings, processing footage requests, and supporting incident investigations.

## Overview

This smart contract system provides secure and transparent management of transit security camera footage, ensuring proper access controls, retention schedules, and compliance with public records laws while supporting law enforcement and safety investigations.

## Features

### Footage Management
- Record and catalog video surveillance footage
- Track footage metadata (bus ID, location, timestamp, duration)
- Implement retention schedules and automated expiration
- Maintain chain of custody documentation

### Request Processing
- Handle public records requests for footage
- Manage law enforcement access requests
- Track request status and fulfillment
- Enforce authorization and approval workflows

### Investigation Support
- Link footage to incident reports
- Provide authorized access for investigators
- Document access history and audit trails
- Support multi-agency coordination

### Security & Compliance
- Role-based access controls
- Retention policy enforcement
- Privacy protection measures
- Audit logging for all access

## Smart Contract: camera-footage-manager

The core contract manages all aspects of transit surveillance footage, including:

- Footage recording and cataloging
- Request intake and processing
- Access authorization and tracking
- Retention schedule enforcement
- Investigation coordination

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/derinsolasofiyyah/Transit-bus-security-camera-footage-management.git

# Navigate to project directory
cd Transit-bus-security-camera-footage-management

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Contract Functions

### Public Functions
- `register-footage` - Catalog new video recording
- `submit-request` - File access request
- `approve-request` - Authorize footage access
- `deny-request` - Reject access request
- `access-footage` - Grant authorized access
- `link-to-incident` - Associate footage with investigation
- `extend-retention` - Extend footage retention period

### Read-Only Functions
- `get-footage-info` - Retrieve footage metadata
- `get-request-status` - Check request processing status
- `get-access-log` - View footage access history
- `get-retention-date` - Check expiration date

## Data Structures

### Footage Record
- Footage ID
- Bus identification
- Camera location
- Recording timestamp and duration
- Storage reference
- Retention expiration date
- Status (active, expired, archived)

### Access Request
- Request ID
- Requester information
- Purpose and legal basis
- Requested footage references
- Status (pending, approved, denied, fulfilled)
- Authorization details

### Access Log
- Footage accessed
- Accessing party
- Timestamp
- Purpose
- Authorization reference

## Use Cases

1. **Public Records Requests**: Process FOIA/public records requests
2. **Law Enforcement**: Support criminal investigations
3. **Incident Response**: Provide footage for accident investigations
4. **Legal Proceedings**: Supply evidence for litigation
5. **Safety Analysis**: Enable transit safety improvements

## Security Features

- Multi-signature authorization for sensitive requests
- Role-based permissions (admin, investigator, records officer)
- Immutable audit trails
- Automated retention enforcement
- Privacy-preserving access controls

## Compliance

Supports compliance with:
- Public records laws
- Law enforcement data sharing requirements
- Privacy regulations
- Transit safety standards
- Evidence handling protocols

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting pull requests.

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and Clarity for secure, transparent transit surveillance management.
