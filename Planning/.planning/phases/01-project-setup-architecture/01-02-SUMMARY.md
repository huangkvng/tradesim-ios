---
phase: 01-project-setup-architecture
plan: 02
subsystem: ui
tags: [swift, swiftui, observable, mvvm, homeview, disclaimer, cmp-01]

# Dependency graph
requires:
  - 01-01 (AppConstants.disclaimerText, AppConstants.startingCoinBalance, GuestUserService)
provides:
  - HomeViewModel (@Observable): coinBalance, mockHoldings (3 items), isGuestMode, guestID
  - MockHolding struct (Phase 1 only): symbol, assetType, quantity, purchasePrice, currentPrice, pnl, pnlPercent
  - HomeView: NavigationStack root with DisclaimerBanner + List of mock holdings + coin toolbar
  - DisclaimerBanner: reusable CMP-01 compliance component using AppConstants.disclaimerText
  - Complete MVVM folder structure: App/, Models/, ViewModels/, Views/, Views/Components/, Services/
affects: [02-core-data-portfolio-engine, 03-market-data-integration, 05-onboarding-tutorial, 08-trading-experience]

# Tech tracking
tech-stack:
  added: [Observation framework (@Observable)]
  patterns: [MVVM with @Observable + @State ownership, Option A above-fold banner (VStack outside List), pure presentational components with no state]

key-files:
  created:
    - TradeSim/ViewModels/HomeViewModel.swift
    - TradeSim/Views/Components/DisclaimerBanner.swift
  modified:
    - TradeSim/Views/HomeView.swift (replaced placeholder with full MVVM implementation)
    - TradeSim.xcodeproj/project.pbxproj (added ViewModels group, Components group, 2 new file refs + build files)

key-decisions:
  - "DisclaimerBanner uses Option A layout (VStack outside List) — simpler than safeAreaInset, guaranteed above-fold without scrolling"
  - "MockHolding struct kept in HomeViewModel.swift with Phase 1 comment — avoids separate file for temporary type"
  - "@State private var viewModel = HomeViewModel() — correct ownership for @Observable, not @StateObject"

patterns-established:
  - "DisclaimerBanner is a zero-state presentational component — no @Binding, no @State, reads only AppConstants"
  - "Option A layout: VStack(spacing:0) { DisclaimerBanner(); List(...) } — banner always on-screen regardless of scroll position"
  - "@Observable ViewModel owned by View via @State — no ObservableObject, no @Published, no @StateObject anywhere"

requirements-completed: [CMP-01]

# Metrics
duration: 2min
completed: 2026-03-08
---

# Phase 1 Plan 02: HomeViewModel + HomeView + DisclaimerBanner Summary

**@Observable HomeViewModel with 3 mock holdings wired to NavigationStack HomeView; DisclaimerBanner pinned above-fold via VStack-outside-List pattern satisfying CMP-01 compliance requirement**

## Performance

- **Duration:** 2 min
- **Started:** 2026-03-08T04:19:24Z
- **Completed:** 2026-03-08T04:21:00Z
- **Tasks:** 2
- **Files modified:** 4 (2 new Swift files, 1 replaced Swift file, 1 updated project file)

## Accomplishments

- Created `HomeViewModel.swift` with `@Observable` class (iOS 17+ pattern), `MockHolding` struct, and 3 mock holdings (BTC/AAPL/XAUUSD) populated in `init()`
- Replaced placeholder `HomeView.swift` with full MVVM implementation: NavigationStack, DisclaimerBanner above-fold, List of holdings with P&L coloring, coin balance toolbar item
- Created `DisclaimerBanner.swift` — pure presentational component, zero state, displays `AppConstants.disclaimerText` verbatim (CMP-01 satisfied)
- Updated `project.pbxproj` with ViewModels group, Views/Components group, two new file references, two new build file entries
- MVVM folder structure now complete: `App/`, `Models/`, `ViewModels/`, `Views/`, `Views/Components/`, `Services/`

## Task Commits

Each task was committed atomically:

1. **Task 1: Create HomeViewModel with @Observable and mock data** - `be67dd4` (feat)
2. **Task 2: Build HomeView with DisclaimerBanner pinned above fold (CMP-01)** - `6154744` (feat)

## MVVM Folder Structure (Complete)

```
TradeSim/
├── App/
│   ├── TradeSimApp.swift         — @main entry, ModelContainer
│   └── AppConstants.swift        — constants namespace
├── Models/
│   ├── AssetType.swift           — String+Codable enum
│   ├── User.swift                — @Model
│   ├── Holding.swift             — @Model
│   ├── Transaction.swift         — @Model
│   ├── SpinRecord.swift          — @Model
│   └── MarketPrice.swift         — plain struct (transient)
├── ViewModels/
│   └── HomeViewModel.swift       — @Observable, MockHolding struct (Phase 1 only)
├── Views/
│   ├── HomeView.swift            — NavigationStack root
│   └── Components/
│       └── DisclaimerBanner.swift — CMP-01 compliance banner
└── Services/
    └── GuestUserService.swift    — UserDefaults guest UUID
```

## HomeView Layout Description

The app opens to a NavigationStack with title "TradeSim". Immediately below the navigation bar is a gray banner strip (Color.systemGray6) displaying the disclaimer text in caption size, centered, spanning the full width. Below the banner, a List renders three rows (BTC, AAPL, XAUUSD) each showing the asset symbol (headline), asset type (caption/secondary), quantity to 4 decimal places, and P&L in green (positive) or red (negative). The navigation bar trailing area shows a coin icon with the coin balance (1000 coins).

## DisclaimerBanner Implementation Approach

**Option A selected** (VStack outside List):

```swift
VStack(spacing: 0) {
    DisclaimerBanner()     // always on-screen, above-fold
    List(viewModel.mockHoldings) { ... }
}
```

Option A was chosen over Option B (safeAreaInset) because it is simpler, has predictable layout behavior, and is guaranteed to keep the banner visible regardless of scroll position. The banner is NOT inside the List, ScrollView, or at the bottom of any stack.

## @Observable Wiring Notes

No issues encountered. The `@Observable` macro (from the `Observation` framework, iOS 17+) automatically makes all stored properties trackable without any `@Published` annotations. `HomeView` owns the ViewModel with `@State private var viewModel = HomeViewModel()` — this is the correct iOS 17 pattern; `@StateObject` is for `ObservableObject` only and is not used anywhere in this project.

## Files That Phase 2 Must Modify

- **`TradeSim/ViewModels/HomeViewModel.swift`**: Remove `MockHolding` struct and `mockHoldings` property. Replace with `@Query var holdings: [Holding]` from SwiftData. The `// TODO: Phase 2` comment marks the exact line.
- **`TradeSim/Views/HomeView.swift`**: Update `List(viewModel.mockHoldings)` to use real `Holding` objects from SwiftData `@Query`. Add portfolio summary (total value, total P&L).

## Decisions Made

- **Option A layout for DisclaimerBanner:** `VStack(spacing:0)` with DisclaimerBanner before List. Simpler than `safeAreaInset(edge:.top)`, guaranteed above-fold, no layout ambiguity.
- **MockHolding in HomeViewModel.swift (not its own file):** The struct is temporary (Phase 1 only). Keeping it in the same file avoids creating a file that will be deleted in Phase 2 and keeps the "Phase 1 only" context co-located with the ViewModel that uses it.
- **`@State private var viewModel = HomeViewModel()`:** Correct iOS 17 ownership pattern. HomeView owns and creates the ViewModel. @StateObject is not used because HomeViewModel uses @Observable, not ObservableObject.

## Deviations from Plan

None — plan executed exactly as written. All files created with the exact patterns specified. No bugs, no missing functionality, no blocking issues requiring deviation.

---
*Phase: 01-project-setup-architecture*
*Completed: 2026-03-08*
