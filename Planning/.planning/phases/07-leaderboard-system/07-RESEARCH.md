# Phase 7: Leaderboard System - Research

**Researched:** 2026-03-07
**Domain:** SwiftData local leaderboard, simulated competitors, division tiers, monthly reset, SwiftUI ranking UI
**Confidence:** HIGH

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| LDB-01 | User views leaderboard ranked by total portfolio value (cash + asset values); top 100 shown | LeaderboardEntry @Model with portfolioValue field; sort descending; recompute every 5 min using TradingService.totalPortfolioValue |
| LDB-02 | User's own rank is prominently shown on leaderboard | Identify real user row by isRealUser flag; pin at bottom of ScrollView if rank > visible range |
| LDB-03 | Leaderboard resets monthly on the 1st; all-time top 10 preserved in separate Hall of Fame board | UserDefaults date tracking for last reset; HallOfFameEntry @Model for persistent all-time records |
| LDB-04 | Division tiers: Rookie (<10 trades), Pro (10-50 trades), Expert (50+); filterable by tier | Division computed from tradeCount on LeaderboardEntry; Picker filter in LeaderboardView |
</phase_requirements>

---

## Summary

Phase 7 builds a local-only leaderboard for v1. Because there is only one real user on the device, the board must be seeded with simulated competitor entries stored as SwiftData `@Model` records — these are generated once at first launch and stored permanently. The real user's `LeaderboardEntry` is updated every 5 minutes by recomputing total portfolio value from live `MarketDataService` prices. Ranking is a simple in-memory sort of all `LeaderboardEntry` records by `portfolioValue` descending.

Division tier (Rookie/Pro/Expert) is computed from `tradeCount` stored directly on each `LeaderboardEntry`. The real user's `tradeCount` is derived from their `Transaction` records via SwiftData fetch. The monthly reset zeroes out `portfolioValue` and `tradeCount` for all entries (or replaces with new seeded values for simulated players), but first snapshots the top 10 into `HallOfFameEntry` records that are never deleted. Reset timing is tracked via a single `UserDefaults` key holding the last-reset date.

The critical architectural constraint for Phase 7 is that `@Query` cannot be used inside `@Observable` ViewModels — only in SwiftUI View structs. The `LeaderboardViewModel` therefore receives the `[LeaderboardEntry]` array passed in from the View's `@Query`, sorts/filters it in memory, and orchestrates the 5-minute refresh `Timer`.

**Primary recommendation:** Generate 99 simulated competitors once at app first-launch, store as `LeaderboardEntry` with `isRealUser = false`. Real user is entry 100. Sort all 100 in memory on every refresh. Display top 100 in list, pin user's row at bottom regardless of rank.

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftData | iOS 17+ | Persist LeaderboardEntry and HallOfFameEntry | Already established in Phases 1-3; @Model macro; no migration needed for new models |
| SwiftUI | iOS 17+ | LeaderboardView, podium display, division Picker | Established project UI framework |
| Foundation (Timer) | Built-in | 5-minute refresh interval | Simple, no dependencies; invalidated on view disappear |
| UserDefaults | Built-in | Store last-reset date for monthly reset logic | Established pattern; single key, lightweight |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Combine | iOS 13+ (bundled) | Observe Timer publisher in ViewModel | Already in project; Timer.publish is clean for periodic refresh |
| Foundation (Calendar) | Built-in | Compute month boundaries for reset check | Required for "reset on 1st of month" logic |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Timer.publish (Combine) | Task + Task.sleep loop | Task.sleep requires async context threading; Timer.publish integrates naturally with @Observable and .onReceive; use Timer |
| SwiftData for HallOfFameEntry | UserDefaults JSON | SwiftData is already set up; typed @Model is safer than manual JSON encode/decode; use SwiftData |
| Simulated players in SwiftData | Hardcoded array in ViewModel | SwiftData persists between launches (no regeneration); allows future editing; use SwiftData |

**Installation:** No new SPM packages. All tools are in-project.

---

## Architecture Patterns

### Recommended Project Structure

```
TradeSim/
├── Models/
│   ├── LeaderboardEntry.swift     # @Model: all players (real + simulated)
│   └── HallOfFameEntry.swift      # @Model: all-time top 10, never deleted
├── Services/
│   └── LeaderboardService.swift   # Seeding, reset, rank computation
├── ViewModels/
│   └── LeaderboardViewModel.swift # Sort, filter, timer, refresh
└── Views/
    ├── LeaderboardView.swift       # Main leaderboard screen
    └── Components/
        ├── LeaderboardPodiumView.swift  # Top 3 display
        ├── LeaderboardRowView.swift     # Single rank row
        └── UserProfileCardView.swift   # Rank, division, stats card
```

---

### Pattern 1: LeaderboardEntry @Model

**What:** Single SwiftData model representing every player — both the one real user and all simulated competitors. The `isRealUser` flag distinguishes them.

**When to use:** One model for all entries simplifies sorting and filtering (one @Query, one sort pass).

```swift
// Source: SwiftData @Model pattern — established in Phase 1/2
@Model
class LeaderboardEntry {
    var playerName: String
    var portfolioValue: Double      // cash + asset values at last refresh
    var tradeCount: Int             // total trades executed
    var isRealUser: Bool            // true for exactly one entry
    var lastUpdated: Date
    // Division is computed, not stored — derived from tradeCount
    var division: Division {
        if tradeCount < 10 { return .rookie }
        if tradeCount <= 50 { return .pro }
        return .expert
    }

    init(playerName: String, portfolioValue: Double, tradeCount: Int, isRealUser: Bool) {
        self.playerName = playerName
        self.portfolioValue = portfolioValue
        self.tradeCount = tradeCount
        self.isRealUser = isRealUser
        self.lastUpdated = Date()
    }
}

enum Division: String, CaseIterable {
    case rookie = "Rookie"
    case pro = "Pro"
    case expert = "Expert"
}
```

---

### Pattern 2: HallOfFameEntry @Model

**What:** Separate model for all-time top 10 snapshots. Created during monthly reset, never deleted.

```swift
@Model
class HallOfFameEntry {
    var playerName: String
    var portfolioValue: Double
    var tradeCount: Int
    var month: String               // "2026-03" — display label
    var rank: Int                   // 1-10 at time of reset
    var capturedAt: Date

    init(from entry: LeaderboardEntry, rank: Int, month: String) {
        self.playerName = entry.playerName
        self.portfolioValue = entry.portfolioValue
        self.tradeCount = entry.tradeCount
        self.rank = rank
        self.month = month
        self.capturedAt = Date()
    }
}
```

---

### Pattern 3: LeaderboardService — Seeding & Reset

**What:** Service class that seeds simulated players on first launch and handles monthly reset logic.

```swift
class LeaderboardService {
    private let context: ModelContext

    init(context: ModelContext) { self.context = context }

    // Call at app launch — idempotent (checks isSeeded flag in UserDefaults)
    func seedIfNeeded(guestID: String) {
        guard !UserDefaults.standard.bool(forKey: "leaderboard_seeded") else { return }

        // Generate 99 simulated competitors
        let names = generateSimulatedNames()          // array of 99 unique names
        let portfolioValues = generateRealisticValues() // spread: 800...150_000

        for i in 0..<99 {
            let entry = LeaderboardEntry(
                playerName: names[i],
                portfolioValue: portfolioValues[i],
                tradeCount: Int.random(in: 0...120),
                isRealUser: false
            )
            context.insert(entry)
        }
        // Real user entry
        let userEntry = LeaderboardEntry(
            playerName: "You",
            portfolioValue: 10_000,    // starting coin balance
            tradeCount: 0,
            isRealUser: true
        )
        context.insert(userEntry)
        try? context.save()
        UserDefaults.standard.set(true, forKey: "leaderboard_seeded")
    }

    // Check and execute monthly reset — call at app launch and on leaderboard open
    func resetIfNeeded(entries: [LeaderboardEntry]) {
        let key = "leaderboard_last_reset"
        let lastReset = UserDefaults.standard.object(forKey: key) as? Date ?? .distantPast
        let calendar = Calendar.current

        guard !calendar.isDate(lastReset, equalTo: Date(), toGranularity: .month) else { return }

        // 1. Snapshot top 10 into HallOfFame
        let monthString = monthLabel(for: lastReset)
        let top10 = entries.sorted { $0.portfolioValue > $1.portfolioValue }.prefix(10)
        for (index, entry) in top10.enumerated() {
            let fame = HallOfFameEntry(from: entry, rank: index + 1, month: monthString)
            context.insert(fame)
        }

        // 2. Reset all entries
        for entry in entries {
            if entry.isRealUser {
                // Real user keeps their actual coin balance (fetched fresh); reset tradeCount
                // portfolioValue will be recomputed on next refresh
                entry.tradeCount = 0
            } else {
                // Re-randomize simulated competitor values for new month
                entry.portfolioValue = Double.random(in: 800...150_000)
                entry.tradeCount = Int.random(in: 0...120)
            }
        }

        try? context.save()
        UserDefaults.standard.set(Date(), forKey: key)
    }

    private func generateRealisticValues() -> [Double] {
        // Spread across a realistic distribution:
        // 30% below starting value (800-9999), 50% mid-range (10K-50K), 20% high (50K-150K)
        var values: [Double] = []
        for _ in 0..<30 { values.append(Double.random(in: 800...9_999)) }
        for _ in 0..<50 { values.append(Double.random(in: 10_000...50_000)) }
        for _ in 0..<19 { values.append(Double.random(in: 50_000...150_000)) }
        return values.shuffled()
    }
}
```

---

### Pattern 4: LeaderboardViewModel — Sort, Filter, Timer

**What:** `@Observable` ViewModel that receives `[LeaderboardEntry]` from the View's `@Query`, sorts/filters in memory, manages the 5-minute refresh timer, and updates the real user's entry.

```swift
@Observable
class LeaderboardViewModel {
    var selectedDivision: Division? = nil   // nil = all divisions
    var filteredEntries: [LeaderboardEntry] = []
    var userEntry: LeaderboardEntry? = nil
    var userRank: Int = 0
    private var timer: Timer?

    func configure(entries: [LeaderboardEntry], service: LeaderboardService) {
        updateRankings(entries: entries, service: service)
        startTimer(entries: entries, service: service)
    }

    func updateRankings(entries: [LeaderboardEntry], service: LeaderboardService) {
        // 1. Check monthly reset
        service.resetIfNeeded(entries: entries)

        // 2. Update real user's portfolioValue from live prices
        // (TradingService.totalPortfolioValue called here with current prices)

        // 3. Sort all entries by portfolioValue descending
        let sorted = entries.sorted { $0.portfolioValue > $1.portfolioValue }

        // 4. Find user rank (1-based)
        userEntry = sorted.first { $0.isRealUser }
        userRank = (sorted.firstIndex { $0.isRealUser } ?? 0) + 1

        // 5. Apply division filter, take top 100
        let top100 = Array(sorted.prefix(100))
        if let div = selectedDivision {
            filteredEntries = top100.filter { $0.division == div }
        } else {
            filteredEntries = top100
        }
    }

    private func startTimer(entries: [LeaderboardEntry], service: LeaderboardService) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            self?.updateRankings(entries: entries, service: service)
        }
    }

    func stopTimer() { timer?.invalidate(); timer = nil }
}
```

---

### Pattern 5: Real User Portfolio Value Update

**What:** When refreshing, the real user's `LeaderboardEntry.portfolioValue` must be recomputed from their actual SwiftData holdings and current market prices — reusing the existing `TradingService.totalPortfolioValue` method.

```swift
// In LeaderboardViewModel.updateRankings (or LeaderboardService):
func updateRealUserValue(
    userEntry: LeaderboardEntry,
    holdings: [Holding],
    coinBalance: Double,
    prices: [String: Double]
) {
    // Reuse Phase 2/3 TradingService method
    userEntry.portfolioValue = TradingService.totalPortfolioValue(
        holdings: holdings,
        coinBalance: coinBalance,
        prices: prices
    )
    userEntry.tradeCount = holdings.flatMap { /* count transactions */ }.count
    userEntry.lastUpdated = Date()
}
```

---

### Pattern 6: Best/Worst Performing Asset

**What:** Profile card requires best and worst asset by unrealized P&L percent. Computed from `[Holding]` array with live prices — no separate storage needed.

```swift
func bestAsset(holdings: [Holding], prices: [String: Double]) -> Holding? {
    holdings.max { a, b in
        let pnlA = (prices[a.assetSymbol] ?? a.purchasePrice - a.purchasePrice) / a.purchasePrice
        let pnlB = (prices[b.assetSymbol] ?? b.purchasePrice - b.purchasePrice) / b.purchasePrice
        return pnlA < pnlB
    }
}

func worstAsset(holdings: [Holding], prices: [String: Double]) -> Holding? {
    holdings.min { a, b in
        let pnlA = (prices[a.assetSymbol] ?? a.purchasePrice - a.purchasePrice) / a.purchasePrice
        let pnlB = (prices[b.assetSymbol] ?? b.purchasePrice - b.purchasePrice) / b.purchasePrice
        return pnlA < pnlB
    }
}
```

---

### Pattern 7: LeaderboardView Structure

**What:** SwiftUI view with @Query for entries, passes to ViewModel, shows podium + list + pinned user row.

```swift
struct LeaderboardView: View {
    @Environment(\.modelContext) private var context
    @Query var entries: [LeaderboardEntry]
    @State private var viewModel = LeaderboardViewModel()

    var body: some View {
        VStack {
            // Division filter Picker
            Picker("Division", selection: $viewModel.selectedDivision) {
                Text("All").tag(Optional<Division>.none)
                ForEach(Division.allCases, id: \.self) { div in
                    Text(div.rawValue).tag(Optional(div))
                }
            }
            .pickerStyle(.segmented)

            ScrollView {
                // Top 3 podium (if not filtered to tiny list)
                LeaderboardPodiumView(top3: Array(viewModel.filteredEntries.prefix(3)))

                // Ranked list (4th onward)
                ForEach(Array(viewModel.filteredEntries.dropFirst(3).enumerated()), id: \.element.id) { index, entry in
                    LeaderboardRowView(entry: entry, rank: index + 4)
                }
            }

            // Pinned user row at bottom
            if let user = viewModel.userEntry {
                Divider()
                LeaderboardRowView(entry: user, rank: viewModel.userRank)
                    .background(Color.accentColor.opacity(0.1))
            }
        }
        .onAppear {
            viewModel.configure(entries: entries, service: LeaderboardService(context: context))
        }
        .onDisappear { viewModel.stopTimer() }
        .refreshable {
            viewModel.updateRankings(entries: entries, service: LeaderboardService(context: context))
        }
    }
}
```

---

### Anti-Patterns to Avoid

- **@Query inside @Observable ViewModel:** Crashes at runtime. @Query only works in View structs. Always fetch in View, pass array to ViewModel.
- **Storing division as a persisted field:** Division changes as tradeCount changes. Compute it as a `var division: Division { ... }` on the model, not a stored field. Stored field becomes stale.
- **Blocking monthly reset check on main thread with heavy DB work:** The Hall of Fame snapshot loop is O(10) inserts. Safe on main thread. But if entry count grows (v2), move to background context.
- **Timer not invalidated on view disappear:** Leaks memory and fires unnecessary refreshes. Always call `timer?.invalidate()` in `.onDisappear`.
- **Seeding simulated players every launch:** Check `UserDefaults` `leaderboard_seeded` flag. Seed is idempotent — guard at top.
- **Re-randomizing simulated values on every reset without preserving the real user's reset tradeCount:** Real user trade count must reset to 0 monthly; simulated players get re-randomized values.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Periodic 5-min refresh | Custom async loop with Task.sleep | `Timer.scheduledTimer` | Timer integrates cleanly with RunLoop; Task.sleep needs careful cancellation and actor isolation |
| Month boundary detection | Custom date math | `Calendar.isDate(_:equalTo:toGranularity:)` | Calendar handles DST, locale, leap years correctly |
| Rank computation | SQL/FetchRequest ORDER BY | In-memory sort on [LeaderboardEntry] | Only 100 entries; in-memory sort is O(n log n) = negligible; simpler than SwiftData sort descriptor |
| Player name generation | External library | Local array of 99 hardcoded names | No network dependency; names only need to look realistic, not be unique globally |

**Key insight:** With 100 entries max, every operation is in-memory. No need for database-side sorting, pagination, or complex fetch predicates beyond the initial @Query.

---

## Common Pitfalls

### Pitfall 1: @Query Inside ViewModel
**What goes wrong:** App crashes at runtime with "SwiftData @Query cannot be used outside of a View."
**Why it happens:** @Query is a SwiftUI property wrapper that requires a SwiftUI view's lifecycle.
**How to avoid:** Fetch with `@Query var entries: [LeaderboardEntry]` in the View struct. Pass the array to `viewModel.updateRankings(entries: entries, ...)` in `.onAppear` and `.onChange(of: entries)`.
**Warning signs:** Compiler may not catch this; it's a runtime crash.

### Pitfall 2: Real User's Trade Count Becomes Stale
**What goes wrong:** `LeaderboardEntry.tradeCount` for the real user shows wrong division because it was set at seed time and never updated.
**Why it happens:** tradeCount is stored on LeaderboardEntry but the source of truth is the `Transaction` table.
**How to avoid:** On every 5-min refresh, fetch real user's transaction count from SwiftData and write it back to `userEntry.tradeCount` before computing division.

### Pitfall 3: Monthly Reset Fires Multiple Times
**What goes wrong:** Hall of Fame gets 10 duplicate entries for the same month.
**Why it happens:** `resetIfNeeded` called on app launch AND on leaderboard open, both in the same session before `UserDefaults` key is updated.
**How to avoid:** Write the new date to `UserDefaults` as the FIRST operation in the reset function (before the Hall of Fame loop), so the guard check passes on re-entry.

### Pitfall 4: Simulated Players Re-Seeded on Each Install
**What goes wrong:** Player sees the same 99 names with different values every time they delete/reinstall the app, making the leaderboard feel fake.
**Why it happens:** `leaderboard_seeded` flag is stored in `UserDefaults` which is wiped on uninstall.
**How to avoid:** In v1 this is acceptable behavior (noted in Open Questions). For v2, use CloudKit to persist leaderboard state.

### Pitfall 5: Timer Fires After View Deallocation
**What goes wrong:** `[weak self]` capture in Timer block dereferences nil ViewModel after view is dismissed.
**Why it happens:** Timer is scheduled on RunLoop but not invalidated on view disappear.
**How to avoid:** `timer?.invalidate(); timer = nil` in `.onDisappear` modifier on the View, and always use `[weak self]` in the timer block.

### Pitfall 6: Division Filter Shows Empty List
**What goes wrong:** User selects "Expert" division but all simulated players in that tier have been filtered out because they were seeded with tradeCount < 50.
**Why it happens:** Seeding generates random tradeCount values without guaranteeing representation in each tier.
**How to avoid:** Seed with guaranteed distribution: 33 Rookie (0-9 trades), 33 Pro (10-50), 33 Expert (51-120). Ensures every division always has entries.

---

## Code Examples

### Monthly Reset Check
```swift
// Source: Foundation Calendar API — standard pattern
func shouldReset(lastReset: Date) -> Bool {
    let calendar = Calendar.current
    return !calendar.isDate(lastReset, equalTo: Date(), toGranularity: .month)
}

func monthLabel(for date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM"
    return formatter.string(from: date)
}
```

### Passing @Query results to ViewModel via onChange
```swift
// Source: SwiftUI .onChange pattern for @Query reactivity
.onAppear {
    viewModel.updateRankings(entries: entries, ...)
}
.onChange(of: entries) { _, newEntries in
    viewModel.updateRankings(entries: newEntries, ...)
}
```

### Seeded Name Generation (static list approach)
```swift
// 99 names — mix of realistic trading-game usernames
private let simulatedNames: [String] = [
    "TradingTiger", "CryptoKing", "BullRunner", "GoldSeeker",
    "MarketWolf", "CoinMaster", "ForexFox", "StockSurfer",
    // ... 91 more unique names
]
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| CoreData NSFetchRequest with NSSortDescriptor | SwiftData @Query with SortDescriptor | iOS 17 (2023) | Type-safe sort; no string-based key paths |
| ObservableObject + @Published for ViewModel | @Observable macro | iOS 17 (2023) | Property-level observation; fewer redraws |
| Timer in ViewModel only | Timer.publish Combine publisher | iOS 13+ | Cancellable; integrates with Combine pipelines |

---

## Open Questions

1. **Real user's tradeCount reset on monthly reset**
   - What we know: Monthly reset should zero the real user's tradeCount to restart their division journey.
   - What's unclear: Does the user expect to keep their Expert status if they earned it? Resetting to Rookie every month may feel punishing.
   - Recommendation: Reset tradeCount to 0 for monthly competition purposes (as spec says). Division shown in leaderboard is monthly-only. Profile card can show "all-time trades" separately.

2. **Simulated player portfolio drift over time**
   - What we know: Simulated players are seeded once and then re-randomized only on monthly reset.
   - What's unclear: Between resets, simulated portfolioValues stay frozen while the real user's updates every 5 min. The gap can feel unrealistic.
   - Recommendation: On each 5-min refresh, add a small random drift (+/- 0.5%) to each simulated player's portfolioValue. This makes the leaderboard feel alive without heavy computation.

3. **How many simulated players to generate**
   - What we know: Spec says "top 100 players." One is the real user.
   - What's unclear: Should there be exactly 99 competitors, or more (so filtering by division still shows 100)?
   - Recommendation: Seed 200 simulated players distributed across tiers. Top 100 by portfolioValue shown in default view. Division filter then naturally shows ~66 per tier from the 200-player pool.

4. **User profile card: best/worst asset when holdings are empty**
   - What we know: New users have no holdings; best/worst asset fields would be nil.
   - What's unclear: What to display in that case.
   - Recommendation: Show "—" placeholder text in profile card for best/worst asset when `holdings.isEmpty`.

---

## Sources

### Primary (HIGH confidence)
- SwiftData @Model documentation (established pattern from Phase 1/2 research) — LeaderboardEntry and HallOfFameEntry model design
- Foundation Calendar.isDate(_:equalTo:toGranularity:) — standard API for month boundary detection
- Phase 1 RESEARCH.md — confirmed SwiftData @Query constraint (View-only, not ViewModel)
- Phase 2 RESEARCH.md — confirmed TradingService.totalPortfolioValue signature and @Query filtering patterns

### Secondary (MEDIUM confidence)
- SwiftUI .onChange(of:) pattern for reacting to @Query result changes — consistent with SwiftUI documentation patterns
- Timer.scheduledTimer with [weak self] — standard Foundation Timer pattern

### Tertiary (LOW confidence)
- Simulated competitor drift (+/-0.5% per refresh) — design recommendation without user-testing validation; may need tuning

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — no new libraries; all tools established in Phases 1-3
- Architecture: HIGH — LeaderboardEntry @Model and in-memory sort are straightforward SwiftData patterns; confirmed @Query View-only constraint
- Pitfalls: HIGH — @Query in ViewModel crash is confirmed behavior; Timer leak is standard iOS pitfall; monthly reset double-fire is logical deduction from the code flow

**Research date:** 2026-03-07
**Valid until:** 2026-06-07 (SwiftData APIs are stable; no fast-moving dependencies)
