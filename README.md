# Pollution Reporting System Smart Contract

A decentralized blockchain-based pollution reporting and tracking system built with Clarity for the Stacks blockchain. This contract enables transparent, verifiable pollution incident reporting with economic incentives.

## Overview

The Pollution Reporting System allows citizens to report environmental pollution incidents while maintaining accountability through a stake-based mechanism. Verified reports earn rewards, creating a trustworthy ecosystem for environmental monitoring.

## Key Features

### 🌍 Report Management
- Submit detailed pollution reports with location, description, type, and severity
- Four severity levels: Low, Medium, High, Critical
- Automatic timestamping with block height
- Full report lifecycle tracking (Pending → Verified → Resolved/Rejected)

### 💰 Stake-Based System
- Users must stake STX tokens to submit reports (prevents spam)
- Configurable minimum stake requirement (default: 1000 microSTX)
- Stakes returned for verified reports with bonus rewards
- Malicious reporters lose their stake

### ⭐ Reputation System
- Reporters earn reputation points (+10) for verified reports
- Track all reports submitted by each user
- Builds trust in the reporting ecosystem

### 🔐 Verifier Network
- Authorized verifiers validate submitted reports
- Only contract owner can add/remove verifiers
- Contract owner automatically becomes first verifier

### 🎁 Reward Pool
- Accumulates from verified report stakes
- Distributes 50% reward bonus to reporters when issues are resolved
- Sustainable incentive mechanism

## Contract Functions

### Public Functions

#### For All Users

**`deposit-stake (amount uint)`**
- Deposit STX tokens to build reporting stake
- Required before submitting reports
- Returns: `(ok true)`

**`submit-report (location, description, pollution-type, severity, stake-amount)`**
- Submit a new pollution report
- Parameters:
  - `location`: GPS coordinates or address (max 100 chars)
  - `description`: Detailed incident description (max 500 chars)
  - `pollution-type`: Type of pollution (e.g., "Air", "Water", "Soil")
  - `severity`: 1-4 (Low to Critical)
  - `stake-amount`: Amount to stake (≥ minimum)
- Returns: `(ok report-id)`

**`withdraw-stake (amount uint)`**
- Withdraw available stake tokens
- Cannot withdraw staked amounts in pending reports
- Returns: `(ok true)`

#### For Verifiers

**`verify-report (report-id uint, new-status uint)`**
- Verify or reject submitted reports
- Status options: 2 (Verified), 4 (Rejected)
- Verified reports move to reward pool
- Returns: `(ok true)`

**`resolve-report (report-id uint)`**
- Mark verified reports as resolved
- Triggers reward distribution to reporter
- Reporter receives stake + 50% bonus
- Returns: `(ok true)`

#### For Contract Owner

**`add-verifier (verifier principal)`**
- Grant verifier status to an address
- Returns: `(ok true)`

**`remove-verifier (verifier principal)`**
- Revoke verifier status
- Returns: `(ok true)`

**`update-min-stake (new-amount uint)`**
- Change minimum stake requirement
- Returns: `(ok true)`

**`update-report-status (report-id uint, new-status uint)`**
- Manually update any report status
- Emergency override function
- Returns: `(ok true)`

**`emergency-withdraw ()`**
- Owner emergency fund recovery
- Returns: `(ok true)`

### Read-Only Functions

- `get-report (report-id)` - Retrieve report details
- `get-reporter-reputation (reporter)` - Check user reputation score
- `is-verifier (user)` - Check if address is authorized verifier
- `get-report-count ()` - Total number of reports
- `get-reward-pool ()` - Current reward pool balance
- `get-user-stake (user)` - Check user's available stake
- `get-min-stake ()` - Current minimum stake requirement
- `get-reporter-reports (reporter)` - List all reports by a user

## Constants

### Status Values
- `STATUS_PENDING (1)` - Newly submitted, awaiting verification
- `STATUS_VERIFIED (2)` - Confirmed by verifier
- `STATUS_RESOLVED (3)` - Issue addressed and closed
- `STATUS_REJECTED (4)` - Invalid or false report

### Severity Levels
- `SEVERITY_LOW (1)` - Minor incident
- `SEVERITY_MEDIUM (2)` - Moderate concern
- `SEVERITY_HIGH (3)` - Serious pollution
- `SEVERITY_CRITICAL (4)` - Emergency situation

### Error Codes
- `ERR_UNAUTHORIZED (u100)` - Insufficient permissions
- `ERR_NOT_FOUND (u101)` - Report doesn't exist
- `ERR_ALREADY_EXISTS (u102)` - Duplicate entry
- `ERR_INVALID_STATUS (u103)` - Invalid status transition
- `ERR_INVALID_SEVERITY (u104)` - Severity out of range
- `ERR_INVALID_AMOUNT (u105)` - Invalid token amount
- `ERR_INSUFFICIENT_STAKE (u106)` - Not enough staked tokens
- `ERR_INVALID_INPUT (u107)` - Invalid input data

## Usage Example

### 1. Deposit Stake
```clarity
(contract-call? .pollution-system deposit-stake u5000)
```

### 2. Submit Report
```clarity
(contract-call? .pollution-system submit-report 
    "40.7128,-74.0060"
    u"Industrial waste dumping observed near river"
    "Water"
    u3
    u2000)
```

### 3. Verify Report (Verifier Only)
```clarity
(contract-call? .pollution-system verify-report u1 u2)
```

### 4. Resolve Report (Verifier Only)
```clarity
(contract-call? .pollution-system resolve-report u1)
```

## Security Features

- ✅ Input validation for all untrusted data
- ✅ Authorization checks on privileged functions
- ✅ Stake-based spam prevention
- ✅ Reputation system for accountability
- ✅ Economic incentives aligned with honest reporting
- ✅ No direct token manipulation by users
- ✅ Owner emergency controls

## Deployment

1. Deploy contract to Stacks blockchain
2. Contract deployer automatically becomes owner and first verifier
3. Set appropriate minimum stake amount
4. Add trusted verifiers using `add-verifier`
5. System is ready for public use

## Data Storage

- **Reports**: Up to 100 reports per user trackable
- **Votes**: Up to 20 voters per report (future feature)
- **Location**: Max 100 ASCII characters
- **Description**: Max 500 UTF-8 characters
- **Pollution Type**: Max 50 ASCII characters

## Best Practices

1. **For Reporters:**
   - Provide accurate GPS coordinates
   - Include photographic evidence descriptions
   - Use appropriate severity levels
   - Maintain sufficient stake balance

2. **For Verifiers:**
   - Verify report authenticity before approval
   - Investigate suspicious submissions
   - Resolve verified reports promptly
   - Communicate with reporters when possible

3. **For Contract Owner:**
   - Vet verifiers carefully before authorization
   - Monitor system for abuse
   - Adjust minimum stake based on usage patterns
   - Keep emergency functions for exceptional cases only
