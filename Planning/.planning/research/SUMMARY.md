# Research Summary: TradeSim

## Executive Summary

TradeSim is a casual iOS virtual trading game that removes financial friction while preserving market authenticity. Players earn virtual coins through rewarded ads and a probability-tiered lucky spin, then use coins to buy/sell real assets (crypto, stocks, gold, forex, futures) at real-time market prices. The core retention loop is simple: daily free spin → watch ads for bonus coins → trade → check leaderboard rank → return tomorrow. Unlike traditional trading games, TradeSim emphasizes the gamification-first experience with a spin wheel and immediate rewards, while keeping all mechanics transparent and App Store-compliant. The recommended stack is SwiftUI + Combine (MVVM), local SwiftData persistence, free API tiers (Alpha Vantage + CoinGecko), and Google Mobile Ads.

Key risk areas center on App Store compliance (gambling/financial classification), API cost scaling, and retention cliff at day-7 when free coins run out. The research recommends a five-phase build approach starting with core trading mechanics and data models, parallelizing market data, ads, and leaderboard work, and treating cloud sync as explicitly v2-only to avoid sync complexity in v1.

## Recommended Stack

- **SwiftUI + Combine (MVVM)** — Apple's modern UI framework with reactive state management; iOS 17+ target, iOS 16 fallback via Core Data
- **SwiftData (iOS 17+) / Core Data fallback** — Type-safe, declarative data persistence; CloudKit path built-in for Phase 2
- **Alpha Vantage (primary) + CoinGecko (crypto fallback)** — Free tiers sufficient for MVP; Polygon.io as scale path
- **Google Mobile Ads SDK (AdMob)** — Industry standard, App Store compliant, daily frequency caps built-in
- **URLSession + async/await** — Native networking, no third-party dependencies; Codable for JSON parsing

## Table Stakes Features

| Feature | Why Required |
|---------|--------------|
| Real-time market prices | Core appeal; trades must feel like actual market trading |
| Buy/sell orders | Fundamental interaction; low complexity |
| Portfolio tracking (holdings + P&L) | Core feedback loop; required for player motivation |
| Virtual currency (coins) | Zero-friction onboarding; starting capital |
| Asset diversity (crypto, stocks, gold, forex) | Player choice and trading variety |
| Leaderboard | Social comparison and competitive retention |
| Daily return incentive (free spin or bonus coins) | Drive daily active users |
| Rewarded ad system | Primary monetization mechanic; tied to gameplay |
| Guest / offline play | Reduce onboarding friction; works on any device |
| Persistent state across sessions | Player expectation; progression retention |

## Key Differentiators

- **Lucky spin wheel (post-ad)** — Gamified reward mechanism with probability-tiered jackpot (40%→100 coins, 1%→5,000 coins). Creates excitement and FOMO beyond simple coin rewards.
- **Onboarding free spin** — Immediate delight before work; players earn reward in first 30 seconds.
- **Probability-transparent odds** — Gacha mechanics explicitly displayed in UI and App Store (EU/Asia compliance).
- **Local-first guest mode** — Zero account friction; trades start in seconds; account link deferred to v2.

## Architecture Pattern

MVVM + service layer with local-first persistence. ViewModels manage reactive state (@Published) via Combine, service layer handles trading logic and external API calls, SwiftData/UserDefaults manage persistence. Real-time market prices polled every 30s via URLSession (not WebSocket for battery efficiency). Portfolio P&L calculated on-the-fly from current prices and transaction history. Local leaderboard in Phase 1 (cloud sync deferred to Phase 2). Daily ad cap (10/day) enforced at service layer to prevent exploitation.

## Build Order

1. **Phase 1: Foundation** — Data models (Holding, Transaction, MarketPrice), SwiftData schema, PortfolioService (buy/sell logic, P&L), HomeView with mock data. Establish guardrails: odds transparency, virtual-only, 12+ age rating. [~2 weeks]

2. **Phase 2: Market Data** — MarketDataService (Alpha Vantage + CoinGecko, fallback handling), PortfolioView, AssetDetailView, 30s polling loop, price caching. Add stale-data badges and offline fallback. [~2 weeks, parallel OK]

3. **Phase 3: Monetization Loop** — AdMob integration, SpinWheelService (probability engine), SpinWheelView (animated wheel), daily spin tracking, daily free spin mechanic. Daily limit 10 ads/day. [~2 weeks, parallel OK]

4. **Phase 4: Engagement** — LeaderboardService (local ranking), LeaderboardView, minimum-trade filters, outlier detection, monthly reset cadence. Test with users to prevent whale dominance. [~1.5 weeks, parallel OK]

5. **Phase 5: Polish & Launch** — Onboarding tutorial (interactive, <3 min), achievements/badges, watchlist, App Store metadata, compliance review, loss-aversion UX fixes (gainers-first, celebrate wins). [~2 weeks]

Phases 2, 3, 4 can be parallelized after Phase 1; Phase 5 is a sequential polish pass. Estimated total: 6-8 weeks to launch.

## Top 5 Pitfalls to Avoid

1. **App Store Gambling Classification** — Lucky spin wheel + real-money-adjacent mechanics triggers rejection. Mitigation: Show odds explicitly in UI and description, label as "Entertainment," virtual-only (no conversion), age 12+, test compliance early (Phase 1).

2. **API Cost Explosion** — 10K DAU × 100 calls/day = $15K-$50K/month surprise bill. Mitigation: Free tiers first (Alpha Vantage 25/day, CoinGecko unlimited), aggressive caching, exponential backoff, budget alert at $100/month (Phase 2).

3. **Day-7 Retention Cliff** — Users run out of coins, can't trade, stop opening app. Mitigation: Daily free spin (no ad required), ads as accelerators not gates, "emergency coins" fallback (watch 1 ad → 100 coins), coins accumulate from trading profit (Phase 1 economy design).

4. **Single API Dependency / Outage** — Primary API down → app shows "Loading..." forever → uninstall. Mitigation: Integrate 2 providers (primary + fallback), cache last known prices with timestamp, stale-data badge, block leaderboard during outages (Phase 2).

5. **Onboarding / Empty State Churn** — 50%+ users quit before first trade. Mitigation: Interactive tutorial (step-by-step), free spin delivers coins immediately, completes <3 min, milestone rewards, auto-highlight next action if idle 30s (Phase 1 + Phase 5).

## Open Questions

- **Cloud sync strategy** — Defer entirely to Phase 2? Use CloudKit or Supabase? Decide before Phase 1 data model (no need to build cloud-sync-safe code in v1).
- **Leaderboard scope** — Local only in Phase 1 or cloud-backed? If local, can we migrate without resetting ranks? Document decision before building.
- **Market data API failure mode** — Block all trading during outage (strict fairness) or show stale prices (permissive)? Choose policy in Phase 2.
- **Win/loss framing** — Test with real users in Phase 5; current plan is gains-first UI + celebrate wins + "reset portfolio" option. May need iteration based on retention data.
- **Asset class priority** — All 5 types (crypto, stock, gold, forex, futures) in v1? Research limits API cost; may defer futures to v1.1 if cost is high.
- **Onboarding flow detail** — How many steps in tutorial? Which assets to recommend for first trade? Need UX research / early testing in Phase 5.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| **Stack** | HIGH | SwiftUI + Combine well-established; AdMob proven; Alpha Vantage + CoinGecko reliable free tiers tested at scale |
| **Features** | HIGH | Table stakes and differentiators align with research; feature dependencies clear |
| **Architecture** | HIGH | MVVM + service layer is standard iOS pattern; local-first approach reduces complexity; Phase 1-5 build order validated by architecture constraints |
| **Pitfalls** | MEDIUM-HIGH | Gambling/App Store risk well-understood; API cost / retention risks known from similar games; leaderboard bot prevention needs testing before launch |

**Gaps requiring validation:**
- User research on loss-aversion UX (Phase 5 testing will clarify)
- Exact free spin coin reward amount (balance between motivation and ad economics)
- Market data API cost at 10K DAU scale (needs modeling before Phase 2 scaling)
- Leaderboard gaming prevention (Phase 4 detection rules need real-world testing)

## Sources

- **STACK.md** — Technology research; SwiftUI/Combine/SwiftData/AdMob/Alpha Vantage/CoinGecko recommendations with rationale
- **FEATURES.md** — Feature taxonomy; table stakes vs. differentiators; tier 1-4 dependency tree
- **ARCHITECTURE.md** — MVVM component breakdown; data flow; Phase 1-5 build order; key decisions (polling not WebSocket, local-first, probability-weighted spin)
- **PITFALLS.md** — 16 pitfalls across App Store, API, monetization, architecture, UX/retention; phase-specific mitigation and warnings
- **PROJECT.md** — Product definition; core value; monetization model; constraints

---

*Synthesized: 2026-03-06*
