# Business Logic Overview
The platform enables creators to mint profile NFTs that represent their digital identity. Creators earn influence points through verified social interactions (likes, shares, donations) and optional token conversions. The system automatically tracks scores and upgrades creator tiers based on achievement thresholds.

# Influence Tier Computation

## Scoring System:
Like: +10 points
Share: +25 points
Donation: +50 points
Token Boost: 10 tokens = 1 point

## Tier Thresholds:
Bronze: 0-99 points
Silver: 100-499 points
Gold: 500+ points

# Automated Progression:
Tiers are calculated in real-time using a pure function that compares current score against fixed thresholds. Each score update triggers automatic tier promotion when thresholds are crossed, with all changes logged as immutable on-chain events.
