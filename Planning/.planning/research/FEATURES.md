# Features Research: iOS Virtual Trading Game

**Domain:** Virtual Trading Simulation / Mobile Game
**Researched:** 2026-03-06

## Table Stakes
*(Must have or users leave)*

| Feature | Why Expected | Complexity |
|---------|--------------|------------|
| Real-time market prices | Core appeal: must feel like actual trading | Medium |
| Buy/sell orders | Fundamental interaction | Low |
| Portfolio tracking (holdings + P&L) | Core feedback loop | Low |
| Virtual currency / starting capital | Zero-friction onboarding | Low |
| Asset diversity (crypto, stocks, gold, forex) | Players want choice | Medium |
| Leaderboard | Retention / social comparison | Low |
| Daily return incentive (bonus coins / free spin) | Drive daily active users | Low |
| Rewarded ad system | Monetization mechanic tied to gameplay | Medium |
| Guest / offline play | Reduce onboarding friction | Low |
| Persistent state across sessions | Basic user expectation | Medium |
| Asset search & discovery | Users need to find what to trade | Low |

## Differentiators
*(Competitive advantage — TradeSim's unique loop)*

| Feature | Value Proposition | Complexity |
|---------|-------------------|------------|
| **Lucky spin wheel (post-ad)** | Gamification + reward excitement; retention hook | Medium |
| **Probability-tiered jackpot** | FOMO + excitement (rare wins) | Low |
| **Onboarding free spin** | Immediate delight; no cold start | Low |
| Watchlist feature | Personalized tracking without capital | Low |
| Historical portfolio chart | Deeper engagement with performance | Medium |
| Trading badges / achievements | Gamification beyond leaderboard | Low |
| Market open/close indicators | Educational, increases realism | Low |
| Asset categories (Crystal = Crypto, etc.) | Branded theming for casual players | Low |

## Anti-Features (Don't Build in v1)
*(Deliberately exclude)*

| Anti-Feature | Why Avoid |
|--------------|-----------|
| Margin trading / leverage | Regulatory risk; bad habits; complex |
| Short selling | Adds complexity; regulatory scrutiny |
| Options / derivatives | Far too complex for casual players |
| Copy-trading / social trading | Trust infrastructure, moderation overhead |
| Real money conversion | App Store rejection; regulatory nightmare |
| Live global chat | Toxicity, moderation, support burden |
| In-app news feed | Requires content team, legal review |
| IPO trading | Special API access; limited casual value |
| Tax reporting | Regulatory gray area; out of game scope |

## Feature Dependencies

```
TIER 1: CORE LOOP (build first)
  Real-time prices → Buy/Sell orders → Portfolio tracking → P&L
  Guest mode + virtual wallet (enables first trades)

TIER 2: RETENTION LOOP (build after core works)
  Rewarded ads → Lucky spin wheel → Coin reward
  Daily bonus / free spin → Daily return
  Leaderboard → Competitive motivation

TIER 3: POLISH (after retention validated)
  Watchlist, Achievements/badges, Trading history
  Tutorial / onboarding flow improvement

TIER 4: ENGAGEMENT (if D30 retention > target)
  Market notifications, Historical charts
  Multiplayer challenges (v2)
```

## MVP Recommendation

**v1 must-haves (ordered by dependency):**
1. Guest mode + virtual wallet
2. Real-time prices (Alpha Vantage + CoinGecko)
3. Buy/sell orders
4. Portfolio tracking + P&L
5. Rewarded ads → Lucky spin → Coins
6. Onboarding free spin
7. Leaderboard
8. Daily free spin / bonus

**Defer to v1.1:**
- Watchlist
- Achievements
- Push notifications
- Historical portfolio charts
