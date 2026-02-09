# Prod-Bug-Friday-Evening-Incident-Simulator

> *Deploys to production at 4:55 PM Friday. What could go wrong? Everything. Everything could go wrong.*

## Overview

The **Prod-Bug-Friday-Evening-Incident-Simulator** is a Clarity smart contract system that tracks and measures the chaos that ensues when deployments happen at the worst possible time - Friday evening, right before the weekend. This project serves as both a humorous commentary on production deployment practices and a functional system for measuring deployment confidence and incident likelihood.

## Concept

We've all been there: it's 4:55 PM on a Friday, the code worked perfectly on your local machine, and you decide to push to production. The Prod-Bug-Friday-Evening-Incident-Simulator quantifies the gap between your confidence and reality through two specialized smart contracts.

## Smart Contracts

### 1. worked-on-my-machine-confidence-betrayal.clar

This contract measures the gap between local development success and production catastrophe. It tracks:

- **Developer Confidence Levels**: Self-reported confidence before deployment
- **Actual Production Outcomes**: What really happened in production
- **Betrayal Metrics**: The delta between expectation and reality
- **Historical Patterns**: Track repeat offenders and learn from past mistakes

**Key Features:**
- Record deployment confidence ratings (1-10 scale)
- Log production incident severity
- Calculate betrayal scores
- Generate confidence adjustment recommendations
- Track user deployment history

### 2. weekend-ruined-by-rollback-likelihood.clar

This contract predicts the probability of spending Saturday debugging instead of touching grass. It analyzes:

- **Deployment Timing**: Time of deployment relative to weekend
- **Code Complexity Indicators**: Lines changed, files modified, dependencies affected
- **Historical Incident Data**: Past rollback patterns
- **Team Availability Factors**: On-call schedules and response times

**Key Features:**
- Risk scoring algorithm for weekend disruption
- Rollback probability calculations
- Weekend hours lost projections
- Alert mechanisms for high-risk deployments
- Recovery time estimations

## Use Cases

1. **Pre-Deployment Risk Assessment**: Check your weekend-ruining likelihood before hitting deploy
2. **Post-Mortem Analysis**: Record and analyze incidents for future learning
3. **Team Accountability**: Track patterns and identify areas for process improvement
4. **Educational Tool**: Teach junior developers about deployment best practices
5. **Gamification**: Compete for the lowest betrayal scores and highest deployment success rates

## Technical Stack

- **Language**: Clarity (Stacks blockchain)
- **Development Environment**: Clarinet
- **Testing Framework**: Vitest
- **Blockchain**: Stacks

## Project Structure

```
Prod-Bug-Friday-Evening-Incident-Simulator/
├── contracts/
│   ├── worked-on-my-machine-confidence-betrayal.clar
│   └── weekend-ruined-by-rollback-likelihood.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone https://github.com/abukangi447-eng/Prod-Bug-Friday-Evening-Incident-Simulator.git
cd Prod-Bug-Friday-Evening-Incident-Simulator
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development environment
clarinet integrate
```

## Contract Interactions

### Recording a Deployment

```clarity
;; Log your confidence before deploying
(contract-call? .worked-on-my-machine-confidence-betrayal 
  record-deployment 
  u10 ;; confidence: 10/10 (it works on my machine!)
  "Fixed minor CSS issue")
```

### Checking Weekend Risk

```clarity
;; Assess risk before Friday evening deployment
(contract-call? .weekend-ruined-by-rollback-likelihood
  calculate-risk
  u1655 ;; timestamp: Friday 4:55 PM
  u247 ;; lines changed
  u12) ;; files modified
```

## Safety Features

- **Input Validation**: All contract calls validate parameters
- **Access Controls**: Deployment records are tied to principals
- **Immutable History**: Past incidents cannot be altered
- **Gas Optimization**: Efficient data structures minimize transaction costs

## Contributing

Found a new way things can go wrong? Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Submit a pull request

## Deployment Best Practices

This project exists to remind developers:

- ✅ Deploy early in the week
- ✅ Test in staging environments that mirror production
- ✅ Have rollback plans ready
- ✅ Monitor deployments closely
- ❌ Don't deploy on Friday evenings
- ❌ Don't assume "it works on my machine" means it works everywhere
- ❌ Don't ignore warning signs

## License

MIT License - Deploy at your own risk

## Acknowledgments

Dedicated to every developer who's ever said "just a small change" on a Friday afternoon and lived to regret it.

---

**Remember**: The best time to deploy to production is Tuesday at 10 AM. The worst time is Friday at 4:55 PM. This smart contract system won't stop you from making bad decisions, but at least it'll quantify them.
