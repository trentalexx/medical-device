# Medical Device IP Registry

A blockchain-based intellectual property registry smart contract for medical device design and regulatory approval tracking on the Stacks blockchain.

## Overview

The Medical Device IP Registry provides a decentralized, immutable system for registering and tracking medical device intellectual property, including design documentation, regulatory approvals, ownership transfers, and authorization management. Built with Clarity on the Stacks blockchain, it ensures transparency and permanence for critical medical device IP records.

## Features

- **Device Registration**: Register medical devices with design documentation and metadata
- **Regulatory Approval Tracking**: Record and manage approvals from multiple regulatory authorities (FDA, CE, etc.)
- **Ownership Transfer**: Transfer device ownership with complete historical tracking
- **Authorization Management**: Grant and revoke update permissions to regulatory consultants or other parties
- **Device Information Updates**: Modify device details with proper authorization
- **Device Status Management**: Activate or deactivate device registrations
- **Comprehensive Read Functions**: Query device details, approvals, transfer history, and authorization status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Data Structures

The contract manages five primary data maps:

1. **medical-devices**: Core device registry with owner, device details, design hash, and timestamps
2. **regulatory-approvals**: Regulatory authority approvals with status, dates, and notes
3. **ownership-history**: Complete transfer history with previous/new owners and timestamps
4. **device-transfer-count**: Transfer counter for each device
5. **authorized-updaters**: Authorized principals who can update device information

### Regulatory Status Codes

- `0` - Pending
- `1` - Approved
- `2` - Rejected
- `3` - Expired

### Error Codes

- `u100` - Owner only operation
- `u101` - Device not found
- `u102` - Unauthorized access
- `u103` - Already exists
- `u104` - Invalid input
- `u105` - Invalid status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or later
- [Node.js](https://nodejs.org/) v16 or later (for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd medical-device
```

2. Navigate to the contract directory:
```bash
cd medical-device_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register a New Medical Device

```clarity
(contract-call? .medical-device register-device
  "CardioMonitor Pro X1"
  "Cardiac Monitor"
  "QmT5NvUtoM5nWFfrQdVrFtvGfKFmG7AHE8P34isapyhCxX")
```

Returns: `(ok u1)` where `u1` is the new device ID

### Add Regulatory Approval

```clarity
(contract-call? .medical-device add-regulatory-approval
  u1                                    ;; device-id
  "FDA"                                 ;; authority
  "K123456"                             ;; approval-number
  u1                                    ;; status (approved)
  u1000                                 ;; approval-date (block height)
  u10000                                ;; expiry-date (block height)
  "510(k) clearance granted")           ;; notes
```

Returns: `(ok true)`

### Transfer Device Ownership

```clarity
(contract-call? .medical-device transfer-ownership
  u1                                    ;; device-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; new-owner
  "Transfer to manufacturing partner")  ;; transfer-notes
```

Returns: `(ok true)`

### Authorize an Updater

```clarity
(contract-call? .medical-device authorize-updater
  u1                                    ;; device-id
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)  ;; updater principal
```

Returns: `(ok true)`

### Update Device Information

```clarity
(contract-call? .medical-device update-device-info
  u1                                    ;; device-id
  "CardioMonitor Pro X2"                ;; updated device-name
  "Cardiac Monitor"                     ;; device-type
  "QmNewHashAfterDesignRevision123456") ;; updated design-hash
```

Returns: `(ok true)`

### Deactivate a Device

```clarity
(contract-call? .medical-device deactivate-device u1)
```

Returns: `(ok true)`

### Query Device Information

```clarity
(contract-call? .medical-device get-device u1)
```

Returns device details including owner, name, type, design hash, and timestamps.

### Get Regulatory Approval

```clarity
(contract-call? .medical-device get-regulatory-approval u1 "FDA")
```

Returns approval details for the specified authority.

### Check Transfer History

```clarity
(contract-call? .medical-device get-transfer-history u1 u1)
```

Returns transfer record for device ID 1, transfer ID 1.

### Verify Authorization

```clarity
(contract-call? .medical-device is-authorized-updater
  u1
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

Returns: `(ok true)` or `(ok false)`

## Contract Functions Documentation

### Public Functions

#### register-device
Registers a new medical device IP in the registry.

**Parameters:**
- `device-name` (string-ascii 100): Name of the medical device
- `device-type` (string-ascii 50): Type/category of the device
- `design-hash` (string-ascii 64): IPFS or document hash of design files

**Returns:** `(ok uint)` with the new device ID

**Authorization:** Any principal can register a device

#### add-regulatory-approval
Adds or updates regulatory approval information for a device.

**Parameters:**
- `device-id` (uint): ID of the device
- `authority` (string-ascii 20): Regulatory authority name (e.g., "FDA", "CE")
- `approval-number` (string-ascii 50): Official approval/clearance number
- `status-code` (uint): Approval status (0-3)
- `approval-date` (uint): Block height of approval
- `expiry-date` (uint): Block height of expiration
- `notes` (string-ascii 256): Additional notes

**Returns:** `(ok true)`

**Authorization:** Device owner or authorized updater

#### transfer-ownership
Transfers device ownership to a new principal.

**Parameters:**
- `device-id` (uint): ID of the device
- `new-owner` (principal): Address of the new owner
- `transfer-notes` (string-ascii 256): Transfer documentation/reason

**Returns:** `(ok true)`

**Authorization:** Current device owner only

#### authorize-updater
Grants authorization to a principal to update device information.

**Parameters:**
- `device-id` (uint): ID of the device
- `updater` (principal): Address to authorize

**Returns:** `(ok true)`

**Authorization:** Device owner only

#### revoke-updater
Revokes update authorization from a principal.

**Parameters:**
- `device-id` (uint): ID of the device
- `updater` (principal): Address to revoke

**Returns:** `(ok true)`

**Authorization:** Device owner only

#### update-device-info
Updates device registration information.

**Parameters:**
- `device-id` (uint): ID of the device
- `device-name` (string-ascii 100): Updated device name
- `device-type` (string-ascii 50): Updated device type
- `design-hash` (string-ascii 64): Updated design hash

**Returns:** `(ok true)`

**Authorization:** Device owner or authorized updater

#### deactivate-device
Marks a device registration as inactive.

**Parameters:**
- `device-id` (uint): ID of the device

**Returns:** `(ok true)`

**Authorization:** Device owner only

#### reactivate-device
Marks a device registration as active.

**Parameters:**
- `device-id` (uint): ID of the device

**Returns:** `(ok true)`

**Authorization:** Device owner only

### Read-Only Functions

#### get-device
Retrieves complete device information.

**Parameters:**
- `device-id` (uint): ID of the device

**Returns:** `(ok (optional {...}))` with device details

#### get-regulatory-approval
Retrieves regulatory approval for a specific authority.

**Parameters:**
- `device-id` (uint): ID of the device
- `authority` (string-ascii 20): Regulatory authority name

**Returns:** `(ok (optional {...}))` with approval details

#### get-transfer-history
Retrieves a specific ownership transfer record.

**Parameters:**
- `device-id` (uint): ID of the device
- `transfer-id` (uint): ID of the transfer

**Returns:** `(ok (optional {...}))` with transfer details

#### get-transfer-count
Retrieves the total number of ownership transfers for a device.

**Parameters:**
- `device-id` (uint): ID of the device

**Returns:** `(ok {count: uint})`

#### is-authorized-updater
Checks if a principal is authorized to update a device.

**Parameters:**
- `device-id` (uint): ID of the device
- `updater` (principal): Address to check

**Returns:** `(ok bool)`

#### get-device-count
Retrieves the total number of registered devices.

**Returns:** `(ok uint)`

#### is-device-owner
Checks if a principal owns a specific device.

**Parameters:**
- `device-id` (uint): ID of the device
- `user` (principal): Address to check

**Returns:** `(ok bool)`

#### get-device-owner
Retrieves the owner of a device.

**Parameters:**
- `device-id` (uint): ID of the device

**Returns:** `(ok (optional principal))`

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .medical-device get-device-count)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment:
```bash
clarinet deployments check --network testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply --network mainnet
```

4. Verify and document the contract address

### Deployment Checklist

- [ ] Complete security audit
- [ ] Comprehensive test coverage
- [ ] Testnet deployment and testing
- [ ] Gas optimization review
- [ ] Documentation review
- [ ] Emergency procedures documented
- [ ] Mainnet deployment
- [ ] Post-deployment verification

## Security Notes

### Access Control

- **Ownership-based permissions**: Only device owners can transfer ownership, authorize updaters, or deactivate devices
- **Authorized updaters**: Device owners can delegate update permissions to trusted parties (e.g., regulatory consultants)
- **Immutable history**: Ownership transfers and regulatory approvals create permanent historical records

### Best Practices

1. **Design Hash Storage**: Store actual design files on IPFS or similar decentralized storage; only store hashes on-chain
2. **Input Validation**: All string inputs are validated for non-zero length
3. **Authorization Checks**: Every state-changing function verifies caller authorization
4. **Status Validation**: Regulatory status codes are validated against allowed values
5. **Transfer Prevention**: Cannot transfer device to yourself (prevents accidental transfers)

### Known Limitations

- Device IDs are sequential and predictable
- No built-in mechanism to revoke regulatory approvals (must update status)
- Design hashes are limited to 64 characters (suitable for standard hashes)
- No pagination for querying multiple devices (read functions query individual records)
- Regulatory authority names limited to 20 characters

### Audit Recommendations

Before production deployment:

1. Conduct formal security audit by qualified Clarity auditors
2. Implement comprehensive unit and integration tests
3. Test all authorization paths and edge cases
4. Review gas costs for all operations
5. Document emergency procedures for critical issues
6. Consider implementing time-locks for critical operations
7. Add event logging for important state changes (if supported in future Clarity versions)

### Responsible Disclosure

If you discover a security vulnerability, please contact the contract owner privately before public disclosure.

## License

This contract is provided as-is for intellectual property registry purposes. Review and modify according to your specific legal and regulatory requirements.

## Contributing

Contributions are welcome. Please ensure:

- All code follows Clarity best practices
- Comprehensive tests accompany new features
- Documentation is updated for any changes
- Security implications are considered and documented

## Support

For questions, issues, or contributions, please open an issue in the repository.
