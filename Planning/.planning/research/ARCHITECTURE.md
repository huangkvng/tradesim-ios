# Architecture Research: iOS Virtual Trading Game

**Domain:** TradeSim — iOS SwiftUI App
**Researched:** 2026-03-06
**Confidence:** HIGH

## High-Level Architecture

MVVM with service layer. Local-first, guest-mode default.

```
┌──────────────────────────────────────────────────────┐
│              SwiftUI Views (UI Layer)                │
│  HomeView  PortfolioView  SpinWheelView  Leaderboard │
└──────────────────┬───────────────────────────────────┘
                   │ @Published / @ObservedObject
┌──────────────────▼───────────────────────────────────┐
│           ViewModels (State Management)               │
│  HomeVM  PortfolioVM  MarketDataVM  SpinWheelVM      │
└──────┬───────────┬────────────┬────────────┬─────────┘
       │           │            │            │
   Portfolio   MarketData    Spin/Ad     Leaderboard
   Service     Service       Service      Service
       │           │            │            │
┌──────▼───────────▼────────────▼────────────▼─────────┐
│              Data Access Layer                        │
│  SwiftData (iOS 17+)  |  UserDefaults (prefs/cache)  │
└──────────────────────────────────────────────────────┘
```

## Major Components

### Views
| View | Responsibility |
|------|---------------|
| HomeView | Entry point, wallet balance, "Watch Ad" CTA, free spin |
| PortfolioView | Holdings list, total value, P&L per holding |
| AssetDetailView | Price chart, buy/sell UI |
| SpinWheelView | Animated wheel, reward display |
| LeaderboardView | Ranked list, user's rank highlighted |
| OnboardingView | First-launch tutorial, free spin grant |

### ViewModels (MVVM, Combine @Published)
| ViewModel | Key Published State |
|-----------|-------------------|
| HomeViewModel | walletBalance, freeSpinAvailable, isLoadingAd |
| PortfolioViewModel | holdings, totalValue, totalGain, transactions |
| MarketDataViewModel | prices[AssetID: Price], lastUpdated, isStale |
| SpinWheelViewModel | spinResult, wheelSpinning, rewardAmount |
| LeaderboardViewModel | leaderboard[LeaderboardEntry], userRank |

### Service Layer
| Service | Responsibility |
|---------|---------------|
| PortfolioService | Buy/sell logic, P&L calculation, holdings CRUD |
| MarketDataService | Timer-based polling, API fetch, local cache |
| SpinWheelService | Probability engine (weighted random), daily limits |
| AdRewardService | AdMob integration, daily cap (max 10 ads/day) |
| LeaderboardService | Local rank calculation, sort by portfolio value |
| AuthService | Guest UUID creation, (Phase 2: cloud link) |

### Data Models (Swift structs)
```swift
enum AssetType { case crypto, gold, stock, forex, futures }

struct Holding {
    let id: UUID
    let assetSymbol: String
    let assetType: AssetType
    let quantity: Double
    let purchasePrice: Double
    let purchaseDate: Date
}

struct Transaction {
    let id: UUID
    let type: TransactionType  // .buy | .sell
    let assetSymbol: String
    let quantity: Double
    let pricePerUnit: Double
    let executedAt: Date
    let pnl: Double?  // sell only
}

struct MarketPrice {
    let symbol: String
    let currentPrice: Double
    let dayChangePercent: Double
    let timestamp: Date
}
```

## Data Flow

### Core Trading Flow
```
User taps "Buy" →
AssetDetailViewModel.executeBuy(asset, qty) →
  [Validate: balance >= qty × price] →
  PortfolioService.buyAsset() →
    [Create Holding + Transaction] →
    [Deduct wallet balance] →
    SwiftData.save() →
  PortfolioViewModel refreshes →
SwiftUI re-renders portfolio
```

### Ad → Spin → Coins Flow
```
User taps "Watch Ad" →
AdRewardService.requestAd() →
  AdMob shows rewarded ad →
  [Ad completes] →
  AdRewardService.claimReward() →
    [Check daily limit < 10] →
    SpinWheelService.generateResult():
      40% → 100 coins
      35% → 250 coins
      20% → 500 coins
       4% → 1,000 coins
       1% → 5,000 coins (jackpot)
    Wallet.balance += reward →
    SpinWheelView animates →
HomeViewModel.walletBalance updates
```

### Market Price Polling
```
MarketDataService.startPolling() [on app foreground] →
  Timer every 30s →
  URLSession.dataTask(batchRequest: allSymbols) →
  Parse response →
  @Published prices updated →
PortfolioViewModel recomputes P&L →
SwiftUI re-renders
```

## Suggested Build Order

| Phase | Focus | Dependency |
|-------|-------|-----------|
| 1 | Data models, SwiftData, PortfolioService, HomeView (mock data) | None |
| 2 | MarketDataService (live API), PortfolioView, AssetDetailView | Phase 1 |
| 3 | AdMob integration, SpinWheelService, SpinWheelView | Phase 1 |
| 4 | LeaderboardService, LeaderboardView | Phase 1 |
| 5 | Onboarding, polish, App Store prep | All |

Phases 2, 3, and 4 can be parallelized after Phase 1 completes.

## Key Architectural Decisions

| Decision | Rationale |
|----------|-----------|
| MVVM + Combine | SwiftUI-native pattern; reactive, testable |
| SwiftData (iOS 17+) | Modern replacement for Core Data; zero-config CloudKit path |
| Real-time polling (not WebSocket) | Simpler; 30s refresh sufficient; battery-friendly |
| Local-first guest mode | Zero friction onboarding; works offline |
| Probability-weighted spin | Auditable; App Store compliant; easy to tune |
| P&L calculated on-the-fly | Single source of truth; no stale computed values |
| Local leaderboard (Phase 1) | Simpler; cloud sync deferred to Phase 2 |
| Daily ad cap (10/day) | Prevents exploitation; App Store compliant |
