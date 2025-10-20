# Fractal Yield 🌀💎

A revolutionary recursive yield farming protocol on the Stacks blockchain that uses fractal mathematics and network effects to create sustainable, ever-increasing yields. The first DeFi protocol where APY literally grows based on user participation patterns and mathematical fractals.

## 🚀 Introduction

Fractal Yield reimagines yield farming by introducing recursive reward mechanisms inspired by fractal geometry. Unlike traditional farming protocols with static or declining yields, Fractal Yield's APY increases through network effects, user engagement, and mathematical patterns that create self-reinforcing growth cycles.

### Why Fractal Yield?

- **Sustainable Yields**: Mathematical model ensures long-term sustainability
- **Growing Returns**: APY increases with network participation
- **Compound Magic**: Auto-compounding vaults maximize returns
- **Social DeFi**: Referral system creates viral growth
- **Fair Distribution**: Tiered system rewards all participant levels

## ✨ Core Features

### 🌀 Fractal Mathematics Engine
- **Recursive Calculations**: Yields compound on themselves creating fractal patterns
- **Dynamic Multipliers**: 1.5x base multiplier that grows with participation
- **Network Bonuses**: +0.1% APY for every 100 active users
- **Fractal Boosting**: Burn rewards to permanently increase your fractal level

### 🏆 Tiered Reward System
| Tier | Minimum Stake | Base Bonus | Fractal Multiplier |
|------|--------------|------------|-------------------|
| Bronze | 10 STX | +2% APY | 1.1x |
| Silver | 100 STX | +4% APY | 1.25x |
| Gold | 1,000 STX | +6% APY | 1.5x |
| Platinum | 10,000 STX | +8% APY | 2.0x |

### 🔄 Auto-Compounding Vaults
- Automatic reward reinvestment every 24 hours
- Gas-efficient batch processing
- Optional manual compounding for bonus rewards
- Compound frequency optimization

### 👥 Network Effect Bonuses
- Referral rewards: 10% bonus to fractal score
- Network growth bonus: APY increases with total users
- Social yield farming through community building
- Viral growth mechanics

## 📋 Prerequisites

```bash
# Required Tools
- Clarinet >= 1.0.0
- Node.js >= 16.0.0
- Stacks CLI
- Git

# Recommended
- Stacks Wallet (Hiro/Xverse)
- VS Code with Clarity plugin
```

## 🛠️ Installation

```bash
# Clone repository
git clone https://github.com/yourusername/fractal-yield.git
cd fractal-yield

# Install dependencies
npm install

# Verify contract
clarinet check

# Run test suite
clarinet test

# Deploy locally
clarinet console
```

## 📖 Smart Contract Interface

### Pool Management

#### `create-pool`
Create a new yield farming pool (Owner only).

```clarity
(create-pool (name (string-ascii 32)) (asset-type (string-ascii 10)) (base-apy uint))
```

**Parameters:**
- `name`: Pool identifier (e.g., "STX-MEGA-YIELD")
- `asset-type`: Asset type ("STX", "sToken", etc.)
- `base-apy`: Base APY percentage (1-100)

**Returns:** `(response uint uint)` - Pool ID

**Example:**
```clarity
;; Create a pool with 8% base APY
(contract-call? .fractalyield create-pool "STX-MEGA-YIELD" "STX" u8)
```

### Staking Functions

#### `stake`
Stake tokens in a yield farming pool.

```clarity
(stake (pool-id uint) (amount uint) (lock-blocks uint) (auto-compound bool))
```

**Parameters:**
- `pool-id`: Target pool ID
- `amount`: Amount to stake (min: 1 STX)
- `lock-blocks`: Lock duration in blocks (0-52560)
- `auto-compound`: Enable auto-compounding

**Returns:** `(response uint uint)` - Position ID

**Example:**
```clarity
;; Stake 100 STX for 30 days with auto-compound
(contract-call? .fractalyield stake u1 u100000000 u4320 true)
```

#### `compound-position`
Manually compound rewards into your position.

```clarity
(compound-position (position-id uint))
```

**Parameters:**
- `position-id`: Position to compound

**Returns:** `(response uint uint)` - Reward amount compounded

#### `withdraw`
Withdraw stake and all accumulated rewards.

```clarity
(withdraw (position-id uint))
```

**Parameters:**
- `position-id`: Position to withdraw

**Returns:** `(response uint uint)` - Total amount withdrawn

#### `emergency-withdraw`
Emergency exit with 15% penalty.

```clarity
(emergency-withdraw (position-id uint))
```

**Parameters:**
- `position-id`: Position to exit

**Returns:** `(response uint uint)` - Amount received (minus penalty)

### Fractal Mechanics

#### `boost-fractal`
Boost your fractal level by burning rewards.

```clarity
(boost-fractal (position-id uint))
```

**Parameters:**
- `position-id`: Position to boost

**Returns:** `(response uint uint)` - New fractal level

**Cost:** 1% of position value in rewards

**Benefit:** +20% permanent fractal multiplier

#### `set-referral`
Set your referrer to earn both of you bonuses.

```clarity
(set-referral (referrer principal))
```

**Parameters:**
- `referrer`: Address of referrer

**Returns:** `(response bool uint)`

### Read-Only Functions

#### `calculate-pending-rewards`
Check pending rewards for any position.

```clarity
(calculate-pending-rewards (position-id uint))
```

**Returns:** `(response uint uint)` - Pending reward amount

#### `estimate-apy`
Calculate estimated APY with all bonuses.

```clarity
(estimate-apy (pool-id uint) (amount uint) (fractal-level uint))
```

**Returns:** `(response uint uint)` - Total APY percentage

#### `get-protocol-stats`
Get protocol-wide statistics.

```clarity
(get-protocol-stats)
```

**Returns:** Protocol metrics tuple

## 💰 Yield Calculation

### Base APY Formula
```
Base Reward = (Staked Amount × Base APY × Blocks) / Blocks_Per_Year
```

### Fractal Bonus Calculation
```
Fractal Multiplier = (Fractal Level × 1.5) / 100
Network Effect = Active Users / 1000
Total Bonus = Base Reward × (Fractal Multiplier + Network Effect)
```

### Compound Interest
```
Compound Periods = Blocks Elapsed / Compound Frequency
Final Amount = Principal × (1 + Rate)^Periods
```

### Example Calculation
```
Stake: 1,000 STX
Base APY: 8%
Tier: Gold (+6%)
Fractal Level: 150 (1.5x)
Active Users: 5,000 (+5%)
-----------------------
Total APY: 8% + 6% + 12% + 5% = 31% APY
Daily Yield: ~0.085% (compounds)
```

## 🎮 Usage Scenarios

### Scenario 1: Passive Investor
```clarity
;; Simple stake and forget strategy
(define-public (passive-strategy)
    ;; Stake 1000 STX for 1 year with auto-compound
    (let ((position-id (unwrap! (stake u1 u1000000000 u52560 true) ERR)))
        ;; Set and forget - auto-compounds daily
        (ok position-id)
    )
)
```

### Scenario 2: Active Yield Farmer
```clarity
;; Active management for maximum yields
(define-public (active-farming)
    ;; Create multiple positions
    (let (
        (pos1 (unwrap! (stake u1 u500000000 u7200 false) ERR))
        (pos2 (unwrap! (stake u2 u500000000 u14400 false) ERR))
    )
        ;; Manually compound for optimization
        (compound-position pos1)
        (compound-position pos2)
        ;; Boost fractal levels
        (boost-fractal pos1)
        (ok true)
    )
)
```

### Scenario 3: Referral Network Builder
```clarity
;; Build referral network for bonus yields
(define-public (network-strategy)
    ;; Set your referrer
    (set-referral 'ST2REFERRER...)
    ;; Stake with network bonuses
    (stake u1 u100000000 u4320 true)
)
```

## 📊 Analytics & Monitoring

### Key Metrics to Track
- **TVL (Total Value Locked)**: Protocol security indicator
- **Global Fractal Index**: Network growth rate
- **Active Users**: Network effect multiplier
- **Average APY**: Protocol sustainability
- **Compound Frequency**: Optimization opportunity

### Monitoring Tools
```javascript
// Get your positions
const positions = await contract.readOnly('get-user-positions', [userAddress]);

// Check pending rewards
for (let id of positions) {
    const rewards = await contract.readOnly('calculate-pending-rewards', [id]);
    console.log(`Position ${id}: ${rewards} pending`);
}

// Monitor APY
const apy = await contract.readOnly('estimate-apy', [poolId, amount, fractalLevel]);
console.log(`Estimated APY: ${apy}%`);
```

## 🔒 Security Features

### Multi-Layer Protection
1. **Overflow Protection**: Safe math on all calculations
2. **Reentrancy Guards**: State changes before transfers
3. **Time Locks**: Optional lock periods for bonus APY
4. **Access Controls**: Owner-only admin functions
5. **Emergency Systems**: 15% penalty emergency withdrawals

### Audit Status
- [ ] Internal Review (Complete)
- [ ] Community Audit (In Progress)
- [ ] Professional Audit (Scheduled Q2 2025)
- [ ] Bug Bounty Program (Live - up to 100,000 STX)

## 🎯 Roadmap

### Phase 1 - Genesis (Q1 2025) ✅
- [x] Core staking mechanism
- [x] Fractal mathematics engine
- [x] Auto-compounding vaults
- [x] Tiered reward system

### Phase 2 - Growth (Q2 2025)
- [ ] Multi-asset pools
- [ ] LP token staking
- [ ] Governance token (FRACTAL)
- [ ] Cross-pool strategies

### Phase 3 - Expansion (Q3 2025)
- [ ] Partner integrations
- [ ] Yield aggregation
- [ ] Insurance fund
- [ ] Mobile app

### Phase 4 - Evolution (Q4 2025)
- [ ] Cross-chain bridges
- [ ] Synthetic assets
- [ ] Prediction markets
- [ ] DAO governance

## 💎 Tokenomics

### Protocol Revenue Sources
- 2% protocol fee on rewards
- 15% emergency withdrawal penalties
- Compound bounty system
- Future: FRACTAL token

### Revenue Distribution
- 40% - Reward pools
- 30% - Protocol development
- 20% - Insurance fund
- 10% - Community incentives

## 🤝 Community

### Join Our Ecosystem
- Discord: [discord.gg/fractalyield](https://discord.gg/fractalyield)
- Twitter: [@FractalYield](https://twitter.com/fractalyield)
- Telegram: [t.me/fractalyield](https://t.me/fractalyield)
- Forum: [forum.fractalyield.io](https://forum.fractalyield.io)
- Docs: [docs.fractalyield.io](https://docs.fractalyield.io)

### Contributing
We welcome contributions! See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### Bug Bounty Program
Find critical bugs and earn up to 100,000 STX:
- Critical: 50,000 - 100,000 STX
- High: 10,000 - 50,000 STX
- Medium: 2,000 - 10,000 STX
- Low: 500 - 2,000 STX

## ⚠️ Risk Disclaimer

**IMPORTANT**: DeFi protocols carry inherent risks including but not limited to:
- Smart contract vulnerabilities
- Market volatility
- Impermanent loss
- Protocol insolvency
- Regulatory changes

Always DYOR (Do Your Own Research) and never invest more than you can afford to lose. This protocol is experimental and unaudited on mainnet.

## 📜 License

MIT License - see [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Stacks Foundation for ecosystem support
- Clarity community for language development
- Fractal mathematics researchers
- Early adopters and beta testers
- DeFi innovators who paved the way

---

**Built with 🌀 Fractal Mathematics for Infinite Yields**

*Where Math Meets DeFi - Recursive Rewards That Grow Forever*

**Fractal Yield - The Future of Sustainable Yield Farming on Stacks**
