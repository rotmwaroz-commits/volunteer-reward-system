## Overview

This smart contract system tracks volunteer activities, validates their work, and distributes reward tokens accordingly. Organizations can register opportunities, volunteers can log their hours, and authorized verifiers confirm completed work before tokens are awarded.

## Core Features

- **Organization Registration**: Entities can register and create volunteer opportunities
- **Opportunity Management**: Post available volunteer positions with reward amounts
- **Volunteer Participation**: Users can join opportunities and track their contributions
- **Verification Workflow**: Authorized verifiers validate completed volunteer work
- **Token Distribution**: Automatic reward distribution upon verification
- **Reputation Tracking**: Build volunteer credibility through completed activities
- **Withdrawal System**: Volunteers can claim earned rewards

## Architecture

The system uses a single comprehensive contract that manages:
- Organization profiles and permissions
- Volunteer opportunity listings
- Contribution tracking and logging
- Multi-step verification process
- Token balance management
- Historical records and statistics

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd volunteer-reward-system
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Usage

### For Organizations

1. Register your organization with `register-organization`
2. Create volunteer opportunities using `create-opportunity`
3. Fund opportunities with reward tokens
4. Assign verifiers to validate work

### For Volunteers

1. Browse available opportunities
2. Apply to join using `join-opportunity`
3. Log contribution hours with `log-contribution`
4. Wait for verification
5. Withdraw earned rewards using `withdraw-rewards`

### For Verifiers

1. Review pending contributions
2. Verify completed work using `verify-contribution`
3. Reject invalid claims if necessary

## Smart Contract Functions

### Read-Only Functions
- `get-volunteer-balance`: Check reward token balance
- `get-organization-info`: Retrieve organization details
- `get-opportunity-details`: View opportunity information
- `get-contribution-status`: Check contribution verification status
- `get-volunteer-stats`: View volunteer reputation metrics

### Public Functions
- `register-organization`: Onboard new organizations
- `create-opportunity`: Post new volunteer positions
- `join-opportunity`: Apply for volunteer work
- `log-contribution`: Record volunteer hours
- `verify-contribution`: Validate completed work
- `withdraw-rewards`: Claim earned tokens

## Security

- Only registered organizations can create opportunities
- Verifiers must be explicitly authorized
- Contributions require verification before reward distribution
- Double-claim prevention mechanisms
- Organization fund management controls

## Token Economics

Reward tokens are managed entirely on-chain with transparent distribution based on verified volunteer hours and contribution value.

## License

MIT
