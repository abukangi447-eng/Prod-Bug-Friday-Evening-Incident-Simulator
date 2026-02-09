## Overview

This PR introduces two smart contracts that track and predict deployment chaos, specifically targeting Friday evening deployments and weekend incidents. The system provides quantifiable metrics for developer confidence vs. reality and calculates the likelihood of weekend-ruining rollbacks.

## Changes

### New Smart Contracts

**1. worked-on-my-machine-confidence-betrayal.clar (271 lines)**
- Tracks developer confidence levels before deployment (1-10 scale)
- Records actual production outcomes and incident severity
- Calculates "betrayal scores" - the gap between confidence and reality
- Maintains historical deployment patterns by day of week
- Provides personalized confidence adjustment recommendations
- Stores comprehensive user statistics including average betrayal scores

**2. weekend-ruined-by-rollback-likelihood.clar (450 lines)**
- Assesses deployment risk based on timing, code complexity, and historical data
- Calculates rollback probability using multi-factor risk analysis
- Estimates weekend hours that will be lost to debugging
- Tracks user reputation scores based on past Friday deployments
- Provides color-coded deployment recommendations (GREEN/YELLOW/ORANGE/RED)
- Monitors team availability and response times

## Key Features

### Confidence Betrayal System
- **Deployment Recording**: Log confidence levels with timestamps and descriptions
- **Outcome Reporting**: Track actual incident severity post-deployment
- **Betrayal Calculation**: Algorithmic scoring based on confidence × severity
- **User Analytics**: Per-user statistics tracking deployment success/failure patterns
- **Pattern Recognition**: Historical data aggregation by day of week

### Weekend Risk Assessment
- **Multi-Factor Risk Scoring**: 
  - Time risk (40-50 points for Friday evening/weekend)
  - Complexity risk (lines changed, files modified, dependencies)
  - Historical user reputation
- **Rollback Probability**: Percentage likelihood based on risk factors
- **Recovery Time Estimates**: Predicted hours lost with weekend multipliers (2-3x)
- **Team Availability Tracking**: On-call schedules and response time modeling
- **Risk Thresholds**: LOW (<30), MEDIUM (30-60), HIGH (60-80), CRITICAL (>80)

## Technical Implementation

### Data Structures

**worked-on-my-machine-confidence-betrayal.clar:**
- `deployments` map: Stores deployment records with confidence and outcomes
- `user-stats` map: Aggregates per-user deployment history
- `deployment-patterns` map: Tracks incident rates by day of week
- 3 data variables for global counters

**weekend-ruined-by-rollback-likelihood.clar:**
- `risk-assessments` map: Stores risk calculations for deployments
- `user-weekend-history` map: Tracks Friday/weekend incident patterns
- `time-slot-patterns` map: Historical rollback data by hour
- `team-availability` map: Team response capabilities by day
- 4 data variables for global statistics

### Public Functions

#### Confidence Betrayal Contract
- `record-deployment`: Log new deployment with confidence level
- `report-outcome`: Report actual production results
- `record-pattern`: Update historical pattern data

#### Weekend Risk Contract
- `assess-deployment-risk`: Calculate risk score before deployment
- `report-deployment-outcome`: Log actual rollback and hours lost
- `set-team-availability`: Configure team response parameters

### Read-Only Functions

Both contracts provide extensive query capabilities:
- Individual record retrieval
- User statistics lookups
- Global aggregated statistics
- Pattern analysis queries
- Recommendation generation

### Validation & Safety

- Input validation on all public functions
- Authorization checks (deployers can only report their own deployments)
- Bounds checking (confidence 1-10, severity 0-10, day 0-6)
- Protection against duplicate outcome reporting
- Comprehensive error codes (100-106, 200-205)

## Testing Status

✅ Contracts pass `clarinet check` validation
✅ Syntax verified (271 and 450 lines respectively)
✅ No compilation errors
⚠️ 16 warnings about potentially unchecked data (expected for user inputs)

## Use Cases

1. **Pre-Deployment Risk Check**: Developers assess risk before hitting deploy
2. **Post-Mortem Analysis**: Record incidents for learning and pattern recognition
3. **Team Performance Tracking**: Aggregate deployment success metrics
4. **Deployment Time Optimization**: Data-driven decisions on when to deploy
5. **Personal Growth**: Track individual improvement in deployment confidence calibration

## Configuration

The contracts use constants for thresholds that can be adjusted:

```clarity
;; Confidence ranges
MIN_CONFIDENCE u1
MAX_CONFIDENCE u10

;; Risk thresholds
LOW_RISK_THRESHOLD u30
MEDIUM_RISK_THRESHOLD u60
HIGH_RISK_THRESHOLD u80

;; Time windows (in minutes from week start)
FRIDAY_4PM u7200
SATURDAY_START u8640
```

## Example Usage

### Recording a Deployment
```clarity
(contract-call? .worked-on-my-machine-confidence-betrayal 
  record-deployment 
  u10 
  "Fixed typo in README" 
  u1707508500)
```

### Assessing Weekend Risk
```clarity
(contract-call? .weekend-ruined-by-rollback-likelihood
  assess-deployment-risk
  u7200    ;; Friday 4PM
  u247     ;; lines changed
  u12      ;; files modified
  u3)      ;; dependencies affected
```

## Deployment Considerations

- Both contracts are standalone (no cross-contract calls)
- No trait dependencies
- Gas-efficient data structures
- Immutable historical records
- Suitable for testnet and mainnet deployment

## Future Enhancements

Potential additions in future iterations:
- Integration with CI/CD pipelines
- Slack/Discord alerting for high-risk deployments
- Machine learning for improved risk predictions
- Leaderboards for deployment success rates
- Automated rollback triggers based on risk scores

## Notes

This implementation provides a humorous yet functional system for tracking deployment practices. While the concept is playful (the classic "Friday evening deploy" problem), the underlying metrics and patterns are genuinely useful for improving deployment practices and team accountability.

---

**Contracts verified and ready for merge.**
