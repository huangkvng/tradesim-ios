# Stack Research: iOS Virtual Trading Game

**Domain:** iOS Virtual Trading Game (TradeSim)
**Researched:** 2026-03-06
**Confidence:** HIGH

## Recommended Stack

### Core Framework
- **SwiftUI** (iOS 17+ target, minimum iOS 16) — Apple's modern UI framework, MVVM-native
- **Swift 5.9+** with Xcode 15+ — latest stable toolchain
- **Combine** — reactive state management, native to SwiftUI

### Market Data
- **Primary: Alpha Vantage** — free tier: 25 calls/day, sufficient for MVP; stocks, forex, crypto
- **Crypto fallback: CoinGecko** — unlimited free tier, crypto-only
- **Scale path: Polygon.io** — 10K+ requests/month free, professional-grade, low latency
- **Why NOT Yahoo Finance unofficial API:** ToS gray area, unreliable, can be revoked

### Ads / Monetization
- **Google Mobile Ads SDK v10+** (AdMob) — industry standard, App Store compliant
- Rewarded interstitials for spin wheel unlocks
- Daily frequency cap built into AdMob (prevents spam)

### Data Persistence
- **SwiftData** (iOS 17+) — type-safe, declarative, built-in CloudKit sync path
- **Core Data** as fallback for iOS 16 compatibility
- **UserDefaults** — lightweight: daily spin flag, last price timestamp, user prefs

### Animation (Spin Wheel)
- **SwiftUI native** `.animation()` + Canvas API — 60fps, no external dependency
- **Why NOT Lottie:** 2MB+ overhead for a simple wheel; overkill

### Networking
- **URLSession + async/await** — built-in, clean concurrency, no third-party deps
- **Codable** for JSON parsing — type-safe, no Alamofire needed

### Cloud Sync / Auth (Phase 2, not v1)
- **CloudKit** — seamless iCloud sync, free, App Store preferred
- **Supabase** — if cross-platform leaderboard needed (PostgreSQL backend)
- v1: local-only, guest UUID stored in UserDefaults

### Analytics
- **Firebase Analytics (free)** — or Apple's own analytics via App Store Connect
- Event tracking: trade executed, spin completed, ad watched, session length

## What NOT to Use
| Library | Reason |
|---------|--------|
| UIKit | Deprecated direction; SwiftUI is Apple's future |
| Firebase Realtime DB | Poor for relational queries; Supabase is better |
| Yahoo Finance unofficial | ToS violations risk |
| Lottie | Overkill for spin wheel; native SwiftUI sufficient |
| Realm Sync | Expensive licensing for indie |
| RxSwift | Redundant with Combine in SwiftUI projects |

## Confidence Levels
| Component | Confidence | Notes |
|-----------|-----------|-------|
| SwiftUI + Combine | HIGH | Mature, Apple's direction |
| AdMob rewarded ads | HIGH | Industry standard |
| Alpha Vantage / CoinGecko | HIGH | Stable free tiers |
| SwiftData | MEDIUM-HIGH | iOS 17+ ecosystem maturing fast |
| Cloud sync architecture | MEDIUM | Multiple viable paths, defer to Phase 2 |
