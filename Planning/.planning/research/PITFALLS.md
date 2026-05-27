# Pitfalls Research: iOS Virtual Trading Game

**Domain:** TradeSim — iOS Virtual Trading / Rewarded Ads / Gacha
**Researched:** 2026-03-06

## App Store / Legal Pitfalls

### Pitfall 1: Gambling Classification → App Store Rejection
**What goes wrong:** Lucky spin wheel + real-money-adjacent mechanics triggers gambling review. App rejected.

**Prevention:**
- Virtual currency only (no real money in/out)
- Display spin odds explicitly in UI and App Store description
- Label app as "Entertainment" not "Finance"
- Age rating: 12+ (not 17+)
- No ability to convert virtual coins to real money
- Test submission with Apple's review guidelines in mind before full build

**Phase to address:** Phase 1 (design mechanics with compliance in mind before coding)

---

### Pitfall 2: Market Data API Cost Explosion
**What goes wrong:** App scales to 10K DAU × 100 API calls/day = 1M calls/day → $15K-$50K/month surprise bill.

**Prevention:**
- Cost model before choosing API: (DAU × calls/session × days) × price/call
- Start with free tier (Alpha Vantage 25 calls/day, CoinGecko unlimited)
- Cache aggressively: one server-side price fetch → distribute to all users
- Implement exponential backoff on failures
- Budget alert at $100/month before scaling

**Phase to address:** Phase 1 (architecture) + Phase 2 (market data implementation)

---

### Pitfall 3: Single API Dependency (Outage = Broken App)
**What goes wrong:** Primary API goes down → app shows "Loading prices..." forever → users uninstall.

**Prevention:**
- Integrate 2 providers: primary (Alpha Vantage/Polygon) + fallback (CoinGecko for crypto)
- Cache last known prices locally with timestamp
- Show stale-data badge: "Prices from [time] — live data temporarily unavailable"
- Block leaderboard submissions during outages (prevents unfair advantage)

**Phase to address:** Phase 2 (market data)

---

### Pitfall 4: Financial Advice Liability
**What goes wrong:** Users make real financial decisions based on app. Legal liability.

**Prevention:**
- Prominent disclaimer: "This is a simulation game. Not financial advice. Virtual currency only."
- No "buy recommendations" or signals in UI
- App Store description: "For entertainment purposes only"

**Phase to address:** Phase 1 (design) + App Store submission prep

---

## API / Market Data Pitfalls

### Pitfall 5: Rate Limit Unfairness on Leaderboard
**What goes wrong:** User A gets fresh prices, User B sees 5-minute-old prices. Leaderboard unfair.

**Prevention:**
- Use a server-side price aggregator (even a simple Supabase edge function)
- All users receive the same price snapshot at the same time
- Timestamp-match all leaderboard entries

**Phase to address:** Phase 2 (market data architecture)

---

### Pitfall 6: Crypto Volatility Precision Errors
**What goes wrong:** BTC at $95,432.2817 → rounding to 2 decimals → significant P&L errors.

**Prevention:**
- Store all prices as Decimal (not Double) — avoid floating-point drift
- Display: crypto 6+ decimal places, stocks 2 places, forex 4 places
- P&L calculation: use full precision, round only at display layer

**Phase to address:** Phase 1 (data model design)

---

## Monetization Pitfalls

### Pitfall 7: Currency Barrier Killing Day-7 Retention
**What goes wrong:** Users run out of coins by day 7 → can't trade → stop opening app.

**Prevention:**
- Daily free spin (no ad required) gives minimum viable coins
- Ads are accelerators, not mandatory gates
- "Emergency coins" mechanic: watch 1 ad to unlock 100 coins (never zero)
- Never block core gameplay entirely behind ads

**Phase to address:** Phase 1 (economy design)

---

### Pitfall 8: Ad Network Instability Breaks Core Loop
**What goes wrong:** AdMob outage → "Watch Ad" button broken → spin wheel inaccessible → users leave.

**Prevention:**
- Daily free spin exists independent of ads (fallback)
- If ad load fails: show "Try again in 5 min" (not error crash)
- Coins accumulate from trading profits (not only from ads)

**Phase to address:** Phase 3 (ad integration)

---

### Pitfall 9: Gacha Odds Disclosure (EU/Asia Regulations)
**What goes wrong:** EU or South Korea requires full probability disclosure for gacha mechanics. Rejection.

**Prevention:**
- Show odds table in UI (tap "?" next to spin wheel)
- Include odds in App Store description
- Example: "Common (40%): 100 coins | Rare (4%): 1,000 coins | Jackpot (1%): 5,000 coins"

**Phase to address:** Phase 1 (design) + Phase 3 (spin wheel implementation)

---

## Architecture Pitfalls

### Pitfall 10: Local-First Sync Data Corruption
**What goes wrong:** User trades on two devices while offline. Both sync → conflicting trades → corrupted portfolio.

**Prevention (v1 — local only):**
- v1 is single-device, no cloud sync → no conflict
- When adding cloud sync (v2): use append-only event log (never mutate past trades)
- Server-assigned timestamps for all transactions

**Phase to address:** Phase 2 (architecture decision — defer cloud to v2)

---

### Pitfall 11: Device Storage Bloat
**What goes wrong:** Full price history stored indefinitely → app reaches 500MB+ → old iPhones crash or delete app.

**Prevention:**
- Price cache: keep last 30 days only; prune older
- Transaction history: keep last 100 in detail, archive rest as summary
- Max cache size: 50MB (hard limit in UserDefaults/SwiftData)

**Phase to address:** Phase 2 (data layer implementation)

---

### Pitfall 12: Offline Capability Gaps
**What goes wrong:** User opens app on subway → "Loading prices..." → nothing works → uninstall.

**Prevention:**
- Cache last 30 price points per asset at app close
- Portfolio P&L shows from cached prices (with "offline" badge)
- Buy/sell queue trades locally → sync when online
- App is always functional, even with stale data

**Phase to address:** Phase 1 (data layer) + Phase 2 (market data)

---

## UX / Retention Pitfalls

### Pitfall 13: Loss Aversion Feedback Loop
**What goes wrong:** User portfolio goes -20% → loss aversion (losses feel 2× worse) → user stops opening app.

**Prevention:**
- Default portfolio view: show gainers first
- Celebrate wins with animations/sound (buy goes green → confetti)
- Reframe losses: "Position at -5%" not big red banner
- Daily reset option: "Start fresh" (keeps leaderboard history but resets portfolio)
- Leaderboard: rank by "best single trade" (skill) not pure P&L (luck)

**Phase to address:** Phase 4 (UI polish) — test with users

---

### Pitfall 14: Broken Onboarding (50%+ Churn Before First Trade)
**What goes wrong:** User opens app, sees empty portfolio, doesn't know what to do → uninstalls in 2 minutes.

**Prevention:**
- Interactive tutorial: step-by-step guided first trade
- Onboarding free spin delivers coins immediately (delight before work)
- Tutorial completes in < 3 minutes
- Milestone rewards: "First Trade!" achievement with bonus coins
- If user idles 30s: highlight next action button

**Phase to address:** Phase 1 (design) + Phase 5 (polish) — test with 5 real users

---

### Pitfall 15: Leaderboard Bot Accounts / Whale Dominance
**What goes wrong:** Top leaderboard shows impossible 1000%+ returns → new users see rigged competition → stop competing.

**Prevention:**
- Minimum 5 trades to appear on leaderboard
- Accounts < 48 hours old excluded from leaderboard
- Outlier detection: flag portfolios with >500% daily return for review
- Separate leagues: Rookie (<10 trades), Pro (10-50), Expert (50+)
- Show "You beat X% of players" framing (motivating even if not #1)

**Phase to address:** Phase 4 (leaderboard) before launch

---

### Pitfall 16: Leaderboard Reset Demotivation
**What goes wrong:** Weekly reset → user reaches #5 → resets to #1000 → stops trying.

**Prevention:**
- Monthly resets (not weekly) — more time to climb
- All-time leaderboard never resets (permanent achievement)
- Announce resets 3 days in advance with excitement framing
- Give top players "Season Champion" badge before reset
- Soft reset: top players start next season with small advantage (not zero)

**Phase to address:** Phase 4 (leaderboard design)

---

## Phase-Specific Warning Summary

| Phase | Critical Risk | Mitigation |
|-------|--------------|-----------|
| 1 (Foundation) | Gambling rejection | Odds transparency, virtual-only, 12+ rating |
| 1 (Foundation) | Empty state churn | Interactive tutorial, free onboarding spin |
| 1 (Foundation) | Economy imbalance | Daily free spin fallback, never zero coins |
| 2 (Market Data) | API cost explosion | Free tiers first, aggressive caching |
| 2 (Market Data) | Single API outage | Fallback provider + cached prices |
| 3 (Ads) | Ad failure breaks loop | Daily spin exists without ads |
| 3 (Ads) | Gacha disclosure | Show odds table in UI + App Store |
| 4 (Leaderboard) | Bot domination | Minimum trade requirement, outlier detection |
| 4 (Leaderboard) | Weekly reset churn | Monthly cadence, all-time board |
| 5 (Polish) | Loss aversion churn | Gains-first UI, celebrate wins, reframe losses |
