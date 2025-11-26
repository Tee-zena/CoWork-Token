# CoWork Token - Coworking Space Membership Smart Contract

A comprehensive smart contract built on the Stacks blockchain using Clarity for managing coworking space memberships, billing, and space utilization.

## Overview

CoWork Token is a decentralized membership management system that enables coworking spaces to handle memberships, payments, desk assignments, meeting room bookings, and loyalty rewards entirely on-chain. The contract supports multiple membership tiers, flexible billing periods, and a complete suite of space management features.

## Features

### Membership Management
- **Multiple Membership Plans**: Daily, Monthly, Quarterly, and Annual memberships
- **Tiered System**: Bronze, Silver, Gold, and Day-pass tiers with varying benefits
- **Auto-Renewal**: Optional automatic membership renewal
- **Flexible Upgrades**: Members can renew and extend their memberships at any time

### Pricing Structure
- Daily Pass: 2 STX
- Monthly Membership: 50 STX
- Quarterly Membership: 135 STX (10% discount)
- Annual Membership: 480 STX (20% discount)
- Guest Pass: 1 STX per guest

### Space Management
- **Desk Tracking**: Monitor total and available desks in real-time
- **Dedicated Desks**: Assign permanent desks to premium members
- **Meeting Rooms**: 5 bookable meeting rooms with time-slot management
- **Check-in/Check-out System**: Track daily space usage and desk assignments

### Loyalty and Rewards Program
- Earn 10 loyalty points per STX spent
- Redeem points for discounts on renewals
- Track referral success and earn bonus points
- Member tier upgrades based on spending

### Referral Program
- Members can refer new users
- Referrers receive bonus loyalty points
- Track referral count per member
- Automatic reward distribution

### Guest Pass System
- Purchase day passes for guests
- Tier-based guest limits:
  - Gold members: 5 guests
  - Silver members: 3 guests
  - Bronze members: 1 guest
- Date-specific guest access tracking

### Member Preferences
- Notification settings
- Preferred desk zone selection
- Newsletter subscription management

## Contract Functions

### Read-Only Functions

#### get-all-prices
Returns all membership pricing information.
```clarity
(get-all-prices)
```

#### get-membership
Retrieves complete membership details for a specific member.
```clarity
(get-membership (member principal))
```

#### is-member-active
Checks if a member's membership is currently active.
```clarity
(is-member-active (member principal))
```

#### get-member-tier
Returns the tier level of a member.
```clarity
(get-member-tier (member principal))
```

#### get-loyalty-points
Returns the loyalty points balance for a member.
```clarity
(get-loyalty-points (member principal))
```

#### get-desk-availability
Returns total and available desk counts.
```clarity
(get-desk-availability)
```

#### get-check-in-status
Retrieves check-in status for a member on a specific date.
```clarity
(get-check-in-status (member principal) (date uint))
```

#### get-meeting-booking
Checks meeting room booking status.
```clarity
(get-meeting-booking (room-id uint) (date uint) (time-slot uint))
```

#### get-desk-assignment
Returns desk assignment information.
```clarity
(get-desk-assignment (desk-number uint))
```

#### get-referral-info
Retrieves referral information for a member.
```clarity
(get-referral-info (member principal))
```

#### get-contract-balance
Returns the total STX balance held by the contract.
```clarity
(get-contract-balance)
```

### Public Functions - Membership

#### purchase-membership
Purchase a new membership with optional referral code.
```clarity
(purchase-membership (plan (string-ascii 20)) (referrer (optional principal)))
```
Plans: "monthly", "quarterly", "annual"

#### purchase-daily-pass
Purchase a single-day access pass.
```clarity
(purchase-daily-pass)
```

#### renew-membership
Extend an existing membership.
```clarity
(renew-membership (plan (string-ascii 20)))
```

#### toggle-auto-renew
Enable or disable automatic membership renewal.
```clarity
(toggle-auto-renew)
```

### Public Functions - Space Usage

#### check-in
Check into the coworking space with optional desk selection.
```clarity
(check-in (desk-number (optional uint)))
```

#### check-out
Check out from the coworking space and release desk.
```clarity
(check-out)
```

#### book-meeting-room
Reserve a meeting room for a specific date and time.
```clarity
(book-meeting-room (room-id uint) (date uint) (time-slot uint) (duration uint) (participants uint))
```

#### cancel-meeting-booking
Cancel a meeting room reservation.
```clarity
(cancel-meeting-booking (room-id uint) (date uint) (time-slot uint))
```

### Public Functions - Guest Management

#### purchase-guest-pass
Buy a guest pass for a visitor.
```clarity
(purchase-guest-pass (guest principal) (date uint))
```

#### use-guest-pass
Redeem a guest pass for entry.
```clarity
(use-guest-pass (host principal) (date uint))
```

### Public Functions - Loyalty

#### redeem-loyalty-points
Redeem accumulated loyalty points.
```clarity
(redeem-loyalty-points (points uint))
```

### Public Functions - Preferences

#### set-preferences
Update member notification and preference settings.
```clarity
(set-preferences (notifications bool) (desk-zone (string-ascii 20)) (newsletter bool))
```

### Admin Functions

#### assign-dedicated-desk
Assign a permanent desk to a member.
```clarity
(assign-dedicated-desk (member principal) (desk-number uint))
```

#### update-pricing
Modify all membership pricing.
```clarity
(update-pricing (monthly uint) (quarterly uint) (annual uint) (daily uint) (guest uint))
```

#### update-space-capacity
Adjust total desk and meeting room capacity.
```clarity
(update-space-capacity (desks uint) (meeting-rooms uint))
```

#### withdraw-funds
Withdraw collected membership fees (owner only).
```clarity
(withdraw-funds (amount uint) (recipient principal))
```

#### cancel-membership
Remove a member's membership (owner only).
```clarity
(cancel-membership (member principal))
```

#### grant-bonus-points
Award bonus loyalty points to a member.
```clarity
(grant-bonus-points (member principal) (points uint))
```

## Error Codes

- `u100` - Owner only operation
- `u101` - Not a member
- `u102` - Already a member
- `u103` - Insufficient payment
- `u104` - Membership expired
- `u105` - Invalid referral
- `u106` - Desk unavailable
- `u107` - Already checked in
- `u108` - Not checked in
- `u109` - Booking conflict
- `u110` - Invalid plan
- `u111` - Maximum guests exceeded

## Technical Details

### Block Height Calculations
The contract uses Stacks block height for time tracking:
- 1 day ≈ 144 blocks (10-minute block time)
- 1 month ≈ 4,320 blocks (30 days)
- 1 quarter ≈ 12,960 blocks (90 days)
- 1 year ≈ 51,840 blocks (360 days)

### Data Storage
The contract uses multiple data maps for efficient storage:
- `memberships` - Core membership data
- `daily-checkins` - Check-in/out records
- `meeting-bookings` - Room reservations
- `desk-assignments` - Desk allocation
- `guest-passes` - Guest access tracking
- `referrals` - Referral relationships
- `service-usage` - Additional service tracking
- `member-preferences` - User settings

## Deployment

### Prerequisites
- Clarinet installed
- Stacks wallet with STX for deployment

### Steps
1. Clone the repository
2. Navigate to the contracts directory
3. Run `clarinet check` to verify syntax
4. Run `clarinet test` to execute test suite
5. Deploy to testnet: `clarinet deploy --testnet`
6. Deploy to mainnet: `clarinet deploy --mainnet`

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## Security Considerations

- All payment functions use `stx-transfer?` for secure token transfers
- Admin functions are restricted to contract owner only
- Membership validity is checked before allowing space access
- Guest pass limits enforced based on member tier
- Meeting room bookings prevent double-booking conflicts

## Use Cases

### For Coworking Spaces
- Automate membership billing and renewals
- Track space utilization in real-time
- Manage desk and meeting room allocations
- Build member loyalty through rewards program
- Reduce administrative overhead

### For Members
- Transparent, on-chain membership records
- Earn rewards for referrals and spending
- Flexible membership options
- Easy guest pass management
- Self-service check-in/out

## Future Enhancements

Potential features for future versions:
- NFT-based membership cards
- Integration with IoT door locks
- Dynamic pricing based on demand
- Multi-location support
- Member-to-member desk subletting
- Event booking system
- Amenity reservation (parking, lockers, etc.)

## License

This project is open source and available under the MIT License.

## Support

For questions, issues, or feature requests, please open an issue in the repository or contact the development team.

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks and Clarity communities for their documentation and support.