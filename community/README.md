# Community Commerce

Support local businesses with loyalty rewards and community crowdfunding.

## What It Does

Community Commerce helps local businesses build customer loyalty through automated reward points and enables community members to crowdfund business expansion or recovery efforts.

## Key Features

- **Loyalty Rewards**: Automatic points on every purchase (1 STX = 10 points)
- **Business Registry**: Verified local business directory
- **Community Funding**: Crowdfunding campaigns for local businesses
- **Customer Tracking**: Visit history and spending analytics
- **Reward Redemption**: Use points for discounts or perks

## How It Works

**For Businesses:**
1. Register with name, category, location
2. Get verified by platform admin
3. Customers earn points on purchases
4. Launch funding campaigns when needed

**For Customers:**
1. Make purchases at local businesses
2. Earn loyalty points automatically
3. Redeem points for rewards
4. Support businesses through crowdfunding

## Core Functions

**Business Management:**
- `register-business` - Add business to platform
- `toggle-business-status` - Activate/deactivate
- `toggle-rewards` - Enable/disable loyalty program
- `create-funding-campaign` - Launch crowdfunding

**Customer Actions:**
- `record-purchase` - Log purchase and earn points
- `redeem-points` - Use points for rewards
- `contribute-to-campaign` - Fund local businesses

**Admin:**
- `verify-business` - Approve legitimate businesses
- `update-reward-multiplier` - Adjust point earnings

## Loyalty Program

**Points System:**
- Default: 1 STX spent = 10 points earned
- Points tracked per business
- Redeem anytime at participating businesses
- No expiration

**Example:**
```
Purchase: 10 STX at Coffee Shop
Points Earned: 100 points
Total Points: 350 points
Redeem: 300 points = $3 discount