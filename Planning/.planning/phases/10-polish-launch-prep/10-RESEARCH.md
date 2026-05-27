# Phase 10: Polish & Launch Prep - Research

**Researched:** 2026-03-07
**Domain:** SwiftUI performance optimization, iOS accessibility, App Store submission, edge case hardening
**Confidence:** MEDIUM-HIGH

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| CMP-03 | App handles API errors gracefully: displays cached data + badge "Using cached prices from [time]", does not crash | Final audit pass of all error paths established in Phase 3; NWPathMonitor for offline detection; URLSession waitsForConnectivity pattern |
| ONB-02 | User completes interactive tutorial (guides first order placement in < 3 minutes) | Tutorial completion tracking via @AppStorage; UserDefaults-backed completion flag; completion rate measurement approach documented |

</phase_requirements>

---

## Summary

Phase 10 is the final pre-launch hardening pass for TradeSim. It is not a feature phase — it is a quality audit across five dimensions: (1) performance profiling and optimization, (2) edge case and offline error handling (final CMP-03 audit), (3) UI polish for accessibility and dark mode, (4) tutorial testing and completion-rate measurement (ONB-02 audit), and (5) App Store asset production. All five dimensions have well-established iOS tooling and patterns available.

The most critical performance targets are: cold launch < 2 seconds, portfolio view render with 100+ holdings < 500ms, leaderboard load < 1 second. Instruments (App Launch template + SwiftUI instrument + Time Profiler) is the standard profiling tool for all three. SwiftData performance with large datasets degrades sharply above 100K objects but TradeSim's expected dataset (holdings, transactions, leaderboard entries) is well within safe range with proper predicate filtering.

App Store asset production for 2025 requires a 1024×1024 px app icon (single file with Xcode's asset catalog), and screenshots for at minimum 6.9" iPhone (1320×2868 px portrait) — the largest iPhone display as of 2025. Screenshots can be taken programmatically via `xcrun simctl io booted screenshot` without leaving Xcode. The planner should treat App Store metadata (description ≤ 4000 chars, subtitle ≤ 30 chars, keywords ≤ 100 chars) as a distinct task with fixed character limits.

**Primary recommendation:** Profile with Instruments before optimizing — measure first, fix what Instruments shows, not what seems slow by intuition.

---

## Standard Stack

### Core (No New Dependencies for This Phase)

This phase uses no new libraries. All tools are built into Xcode and iOS SDK.

| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| Instruments (App Launch template) | Xcode 16 | Cold launch profiling | Official Apple tool; measures pre-main + post-main time |
| Instruments (SwiftUI instrument) | Xcode 16 | View render time, body evaluation count | SwiftUI-specific; shows unnecessary body re-evaluations |
| Instruments (Time Profiler) | Xcode 16 | CPU hotspot identification | Standard call tree profiler for any slow code path |
| XCTest / XCTApplicationLaunchMetric | iOS 17 SDK | Automated launch time benchmarking | Regression detection in CI |
| xcrun simctl | Xcode 16 CLI | Programmatic simulator screenshots | No third-party tools needed |
| NWPathMonitor | Network.framework | Online/offline status monitoring | Apple-official; replaces deprecated Reachability |

### Supporting

| Tool | Purpose | When to Use |
|------|---------|-------------|
| Xcode Organizer | App archive + upload to App Store Connect | Final submission step |
| App Store Connect (web) | Metadata entry, screenshot upload | After build upload |
| Icon Composer (Xcode 16) | App icon creation and preview | New Xcode 16 tool for icon design |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| xcrun simctl screenshots | Third-party screenshot tools | simctl is free, built-in, scriptable; no third-party needed |
| NWPathMonitor | SCNetworkReachability | SCNetworkReachability is deprecated; NWPathMonitor is the current API |
| Instruments profiling | SwiftUI performance hints from print statements | Instruments gives objective data; guessing wastes time |

---

## Architecture Patterns

### Pattern 1: Empty State with ContentUnavailableView (iOS 17+)

**What:** Native iOS 17 view for displaying when a list or search has no results. Automatically adapts to light/dark mode and platform conventions. Localizable by default.

**When to use:** Portfolio tab (no holdings yet), Transaction History (no trades), Watchlist (empty), Leaderboard (no entries seeded), Market search (no results).

**Example:**
```swift
// Source: Apple Developer Documentation + verified by multiple sources
// Portfolio with no holdings
if holdings.isEmpty {
    ContentUnavailableView {
        Label("No Holdings Yet", systemImage: "chart.pie")
    } description: {
        Text("Buy your first asset to start trading.")
    } actions: {
        Button("Browse Markets") {
            selectedTab = .markets
        }
        .buttonStyle(.borderedProminent)
    }
}

// Search with no results (built-in static variant)
ContentUnavailableView.search  // localized, automatic
```

**Anti-pattern:** Custom empty state views with hardcoded text and images — ContentUnavailableView handles dark mode, Dynamic Type, and localization automatically.

### Pattern 2: Network Error Graceful Degradation

**What:** When API fails, show cached prices with a badge, not a blocking error. The decision was established in Phase 3 (CMP-03): show stale data, not a blank screen.

**When to use:** Final audit in Phase 10 ensures every data-fetching screen has this behavior.

**Example:**
```swift
// Source: Phase 3 architecture (MarketDataService with isUsingCachedData flag)
// PriceStatusBadge already built in Phase 3 — audit that it appears on ALL screens

// Offline detection with NWPathMonitor (Network.framework)
let monitor = NWPathMonitor()
monitor.pathUpdateHandler = { path in
    DispatchQueue.main.async {
        isOffline = path.status != .satisfied
    }
}
monitor.start(queue: DispatchQueue(label: "NetworkMonitor"))

// URLSession: waitsForConnectivity prevents immediate failure
let config = URLSessionConfiguration.default
config.waitsForConnectivity = true  // waits up to 7 days by default
```

### Pattern 3: Accessibility — 44pt Minimum Tap Targets

**What:** Apple's Human Interface Guidelines require all interactive elements to be at least 44×44 points. SwiftUI does not enforce this automatically for custom views.

**When to use:** All Button, Toggle, and custom tappable views throughout the app.

**Example:**
```swift
// Source: Apple HIG + verified WWDC24 accessibility session
Button("Buy") { performBuy() }
    .frame(minWidth: 44, minHeight: 44)  // explicit minimum
    .contentShape(Rectangle())           // expands hit area without changing visuals

// VoiceOver label for icon-only buttons
Button(action: toggleWatchlist) {
    Image(systemName: isFavorited ? "star.fill" : "star")
}
.accessibilityLabel(isFavorited ? "Remove from Watchlist" : "Add to Watchlist")
```

### Pattern 4: Dark Mode — System Colors Only

**What:** Use semantic SwiftUI colors (`.primary`, `.secondary`, `.background`, `.label`) and asset catalog color sets instead of hardcoded hex values. System colors automatically adapt.

**When to use:** Every view that sets a foreground or background color.

**Example:**
```swift
// WRONG — breaks dark mode
Text("Profit")
    .foregroundColor(Color(hex: "#00C853"))  // hardcoded green

// CORRECT — semantic or asset catalog color
Text("Profit")
    .foregroundColor(.green)  // adapts automatically
    // OR define in asset catalog with light/dark variants
    .foregroundColor(Color("ProfitGreen"))  // asset catalog set
```

### Pattern 5: App Launch Performance

**What:** Defer all non-essential initialization out of `@main` app struct and into lazy loading or background threads.

**When to use:** Whenever services are initialized at app launch.

**Example:**
```swift
// WRONG — blocks launch
@main
struct TradeSimApp: App {
    let marketDataService = MarketDataService()  // starts 30s timer immediately
    let leaderboardService = LeaderboardService()  // loads 200 seeded entries
    // ...
}

// CORRECT — lazy initialization
@main
struct TradeSimApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    // Defer heavy work until after first render
                    await appState.initializeServices()
                }
        }
    }
}
```

### Pattern 6: Tutorial Completion Rate Tracking (ONB-02 Audit)

**What:** Track tutorial step progression with @AppStorage so completion rate can be computed and the tutorial can be restarted from Settings.

**When to use:** Phase 10 audits that the TutorialViewModel (built in Phase 5) correctly persists state and the completion flag is readable for analytics.

**Example:**
```swift
// Source: verified pattern from multiple SwiftUI onboarding resources
// Already in TutorialViewModel from Phase 5 — audit these keys exist:
@AppStorage("tutorial_completed") var tutorialCompleted: Bool = false
@AppStorage("tutorial_last_step") var tutorialLastStep: Int = 0

// Completion rate measurement (manual, 3+ user tests)
// Steps reached / total steps × 100 = completion rate per user
// Target: > 80% reach step 5 (first trade placed)
```

### Anti-Patterns to Avoid

- **Profiling in Debug build:** Debug builds are unoptimized; always use `Product > Profile` (Release build) for performance measurements.
- **Hardcoded screenshot dimensions:** App Store requirements change (6.7" was required in 2024; 6.9" is required for 2025). Verify with App Store Connect at submission time.
- **Empty states that block trading:** CMP-03 mandates that API errors show cached data, not a blocking error screen that prevents user interaction.
- **Blocking main thread on SwiftData queries:** Always use `@MainActor` appropriately; heavy queries on background ModelContext.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Empty state views | Custom EmptyStateView struct | `ContentUnavailableView` | Apple-native, localizable, dark mode, accessibility automatic |
| Network reachability | Custom Reachability wrapper | `NWPathMonitor` (Network.framework) | Official replacement for SCNetworkReachability; thread-safe |
| Launch time benchmarks | Manual timing with Date() | `XCTApplicationLaunchMetric` | Regression-detectable, official, runs in CI |
| App icon resizing | Manual Photoshop exports | Xcode asset catalog (single 1024×1024) | Xcode 14+ auto-scales from one image |
| Simulator screenshots | Screen recording | `xcrun simctl io booted screenshot` | Scriptable, free, produces PNG |

**Key insight:** This phase is about auditing and using Apple's built-in tooling, not adding custom infrastructure.

---

## Common Pitfalls

### Pitfall 1: Profiling in Simulator Instead of Device

**What goes wrong:** Simulator results are meaningless for performance benchmarks — Simulator shares Mac CPU/RAM, not iPhone hardware.
**Why it happens:** Simulator is convenient; developers forget the constraint.
**How to avoid:** Always profile on a physical device via Instruments. Use a lower-spec device (iPhone SE or equivalent) to find worst-case performance.
**Warning signs:** Launch time of < 0.5s in Simulator but > 2s on device.

### Pitfall 2: SwiftUI Body Called More Than Necessary

**What goes wrong:** A view's `body` property is computed every time state changes anywhere in the view hierarchy, causing visible jank in lists with many rows.
**Why it happens:** `@ObservedObject` or `@EnvironmentObject` changes trigger full subtree re-evaluation if not bounded properly.
**How to avoid:** Use Instruments SwiftUI instrument to count body evaluation calls. Extract subviews to limit re-evaluation scope. Use `equatable()` modifier for views with stable inputs.
**Warning signs:** Instruments shows "body" called 50+ times per second on static content.

### Pitfall 3: SwiftData Query Performance Degrading Under Load

**What goes wrong:** Portfolio view with 100+ Holdings takes > 500ms if the query loads all objects without filtering.
**Why it happens:** SwiftData loads all properties of all matching objects; without `fetchLimit` or tight predicates, it loads everything.
**How to avoid:** Use tight predicates scoped to the current user (`ownerID == guestUserID`). Apply `fetchLimit` for leaderboard view. Use `fetchCount()` instead of `array.count`.
**Warning signs:** Portfolio tab hangs noticeably when transaction history exceeds 200 entries.

### Pitfall 4: App Store Screenshot Requirements Changed

**What goes wrong:** Screenshots uploaded at 6.7" (1284×2778) may be rejected if Apple has moved to requiring 6.9" (1320×2868) as the mandatory primary size.
**Why it happens:** Apple changed mandatory screenshot size with iPhone 16 Pro Max launch.
**How to avoid:** Always check App Store Connect's current requirements at submission time; do not assume sizes from documentation older than 6 months. The 6.9" (1320×2868 px portrait) is currently the primary required size as of 2025.
**Warning signs:** App Store Connect upload UI shows a warning on the screenshot size slot.

### Pitfall 5: Hardcoded Colors Breaking Dark Mode

**What goes wrong:** P&L values display in hardcoded green/red that are invisible or unreadable in dark mode.
**Why it happens:** Developers write `Color(hex: "#00C853")` during light mode development and never test dark mode.
**How to avoid:** Run Simulator in dark mode (`Device > Appearance > Dark`) immediately after each screen implementation. Use asset catalog Color Sets with explicit light/dark variants for brand colors. Use semantic colors (`.green`, `.red`) for dynamic P&L indicators.
**Warning signs:** Text appears invisible (white on white, or dark on dark) in dark mode.

### Pitfall 6: Tutorial Completion Rate Below Target

**What goes wrong:** Tutorial step 3 ("choose asset") has high drop-off because market data is loading when the tutorial starts and the price list is empty.
**Why it happens:** Tutorial was designed assuming prices are available immediately; MarketDataService takes 1-3 seconds on cold start.
**How to avoid:** Add a loading state in the tutorial that shows "Loading market prices..." with a spinner before advancing to the "choose asset" step. Do not advance automatically — wait for at least one successful price fetch.
**Warning signs:** In testing, users get stuck on the asset-selection tutorial step with an empty list.

---

## Code Examples

### Instruments App Launch Profiling Setup

```
// Source: Apple Developer Documentation + WWDC content
// 1. Connect real device
// 2. Product > Profile (Cmd+I) — builds in Release mode
// 3. Choose "App Launch" template
// 4. Press Record — app launches automatically
// 5. Inspect "Time Profiler" lane for pre-main and post-main duration
// 6. Look for: dylib loading, static initializers, heavy @main body work
// Target: total cold launch < 2000ms
```

### Benchmark Launch Time in Tests

```swift
// Source: hackingwithswift.com — XCTApplicationLaunchMetric
func testLaunchTime() {
    measure(metrics: [XCTApplicationLaunchMetric()]) {
        XCUIApplication().launch()
    }
}
// Fails automatically if launch time regresses past baseline
```

### Take Simulator Screenshots

```bash
# Source: xcrun simctl official docs
# Boot the target simulator first (or use "booted" for active one)
xcrun simctl io booted screenshot --type=png Screenshots/6_9inch_home.png

# For specific device by name:
xcrun simctl io "iPhone 16 Pro Max" screenshot Screenshots/6_9inch_home.png

# Script for all required sizes:
for DEVICE in "iPhone 16 Pro Max" "iPhone SE (3rd generation)"; do
    xcrun simctl boot "$DEVICE" 2>/dev/null
    xcrun simctl io "$DEVICE" screenshot "Screenshots/${DEVICE// /_}.png"
done
```

### NWPathMonitor Offline Detection

```swift
// Source: Apple Network.framework documentation
import Network

class NetworkMonitor: ObservableObject {
    private let monitor = NWPathMonitor()
    @Published var isConnected = true

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isConnected = path.status == .satisfied
            }
        }
        monitor.start(queue: DispatchQueue(label: "NetworkMonitor"))
    }
}

// In view:
// if !networkMonitor.isConnected { show offline banner }
// MarketDataService already handles this via isUsingCachedData flag (Phase 3)
```

### ContentUnavailableView for Empty States

```swift
// Source: Apple Developer Documentation (iOS 17+)
// Portfolio with no holdings
var body: some View {
    Group {
        if viewModel.holdings.isEmpty {
            ContentUnavailableView(
                "No Holdings",
                systemImage: "chart.pie.fill",
                description: Text("Buy an asset to see your portfolio here.")
            )
        } else {
            HoldingsList(holdings: viewModel.holdings)
        }
    }
}

// Leaderboard before data is seeded
ContentUnavailableView(
    "Leaderboard Loading",
    systemImage: "trophy.fill",
    description: Text("Rankings update every 5 minutes.")
)
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Custom empty state views | `ContentUnavailableView` | iOS 17 (WWDC 2023) | Built-in dark mode, Dynamic Type, localization |
| SCNetworkReachability | `NWPathMonitor` (Network.framework) | iOS 12 | Thread-safe, officially supported |
| Multiple icon sizes in asset catalog | Single 1024×1024 (Xcode 14+) | Xcode 14 (2022) | One image, Xcode auto-scales |
| 6.7" screenshots required | 6.9" screenshots required | iPhone 16 launch (2024) | New mandatory primary size for App Store |
| Manual launch time measurement | `XCTApplicationLaunchMetric` | Xcode 12 | Regression-detectable automated test |
| Ad-hoc performance guessing | Instruments SwiftUI instrument | Xcode 14 | Count exact body re-evaluations |

**Deprecated/outdated:**
- `SCNetworkReachability`: replaced by `NWPathMonitor`; do not use in new code
- Multiple icon size slots in asset catalog: Xcode 14+ uses single-size by default
- 6.5" as primary screenshot size: replaced by 6.9" as of 2025 App Store requirements

---

## Open Questions

1. **Tutorial completion rate measurement approach**
   - What we know: Completion flag tracked via `@AppStorage("tutorial_completed")`. Step progression tracked via `@AppStorage("tutorial_last_step")`.
   - What's unclear: How do we get completion rate data without analytics SDK? Currently guest-mode only, no backend.
   - Recommendation: Measure with 3+ manual user tests (sit-down testing). Record which step each tester stops at. Do not add analytics SDK for v1 — it adds GDPR complexity Phase 9 already minimized.

2. **CMP-03 Final Audit Scope**
   - What we know: Phase 3 built `MarketDataService` with `isUsingCachedData` flag and `PriceStatusBadge`. Phase 10 audits completeness.
   - What's unclear: Which screens still lack the cached-data badge? Which error paths still crash instead of degrading gracefully?
   - Recommendation: Create an explicit checklist of every screen that displays prices (Portfolio, Asset Detail, Trading confirmation, Leaderboard) and verify each shows the badge when `isUsingCachedData == true`. Test by disabling network in Simulator.

3. **Screenshot device selection**
   - What we know: 6.9" (1320×2868) is required as primary. 6.5" (1284×2778) serves as fallback if 6.9" is not provided.
   - What's unclear: Whether the 5.5" (1242×2208) size is still required or can be omitted when 6.9" is provided.
   - Recommendation: Provide 6.9" as primary. Verify in App Store Connect what the current mandatory slots are at submission time — sizes change with new hardware releases.

---

## App Store Asset Checklist

This section gives the planner concrete deliverables for the App Store submission task.

### App Icon
- **Required:** Single 1024×1024 px PNG, no transparency, no rounded corners (Xcode applies mask)
- **Xcode:** Drop into `Assets.xcassets > AppIcon` — single slot (Xcode 14+ default)
- **Optional:** Use Xcode 16's Icon Composer for preview across device sizes

### Screenshots (iPhone — Required)
| Size | Dimensions (Portrait) | Required? |
|------|----------------------|-----------|
| 6.9" | 1320 × 2868 px | YES — primary mandatory |
| 6.5" | 1284 × 2778 px | Only if 6.9" not provided |
| 5.5" | 1242 × 2208 px | Optional (verify in App Store Connect) |

### Screenshots (iPad — Required if iPad-compatible)
- TradeSim targets iPhone only (iOS 17+, SwiftUI). Verify in target settings whether iPad is included. If iPhone-only, iPad screenshots are not required.

### Metadata
| Field | Limit | Notes |
|-------|-------|-------|
| App Name | 30 characters | "TradeSim - Virtual Trading" (example) |
| Subtitle | 30 characters | "Trade Stocks & Crypto Risk-Free" |
| Description | 4000 characters | First 252 shown without "more" — lead with value prop |
| Promotional Text | 170 characters | Updateable without new app version |
| Keywords | 100 characters | Comma-separated, no spaces between terms |
| Support URL | URL | Must be live and accessible |
| Privacy Policy URL | URL | Required (app has ads + data collection) |
| Age Rating | 12+ | Set in App Store Connect; "Simulated Gambling" category enabled |

---

## Sources

### Primary (HIGH confidence)
- Apple Developer Documentation — ContentUnavailableView (iOS 17+): https://developer.apple.com/documentation/swiftui/contentunavailableview
- Apple Developer Documentation — Understanding and improving SwiftUI performance: https://developer.apple.com/documentation/Xcode/understanding-and-improving-swiftui-performance
- App Store Connect Screenshot Specifications (fetched 2026-03-07): https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/
- Apple Developer Documentation — Configuring app icon using asset catalog: https://developer.apple.com/documentation/xcode/configuring-your-app-icon
- HackingWithSwift — SwiftData performance optimization: https://www.hackingwithswift.com/quick-start/swiftdata/how-to-optimize-the-performance-of-your-swiftdata-apps

### Secondary (MEDIUM confidence)
- SwiftLee — App Launch Time Optimization (verified against Apple docs): https://www.avanderlee.com/optimization/launch-time-performance-optimization/
- SwiftLee — ContentUnavailableView: https://www.avanderlee.com/swiftui/contentunavailableview-handling-empty-states/
- App Store Connect product page metadata guide: https://developer.apple.com/app-store/product-page/
- SplitMetrics — App Store Screenshot Sizes 2025: https://splitmetrics.com/blog/app-store-screenshots-aso-guide/
- WWDC24 — Catch up on accessibility in SwiftUI: https://developer.apple.com/videos/play/wwdc2024/10073/
- HackingWithSwift — XCTApplicationLaunchMetric: https://www.hackingwithswift.com/example-code/testing/how-to-benchmark-app-launch-time-using-xctossignpostmetricapplicationlaunch

### Tertiary (LOW confidence)
- Emerge Tools — SwiftData vs Realm performance comparison (context for SwiftData limits): https://www.emergetools.com/blog/posts/swiftdata-vs-realm-performance-comparison
- Multiple Medium articles on SwiftUI dark mode pitfalls (corroborated by each other but not Apple docs)

---

## Metadata

**Confidence breakdown:**
- Performance profiling (Instruments): HIGH — Apple official tooling, stable API
- ContentUnavailableView: HIGH — iOS 17 official API, verified by Apple docs
- App Store icon requirements: HIGH — single 1024×1024 confirmed in Xcode 14+ official docs
- App Store screenshot sizes: MEDIUM — 6.9" requirement verified via App Store Connect docs fetched live; verify again at submission time as sizes change with new hardware
- SwiftData performance patterns: MEDIUM — verified by HackingWithSwift + Apple forums; known issues with iOS 18 .externalStorage regression (flag as LOW for that specific feature)
- Tutorial completion tracking: MEDIUM — @AppStorage pattern is standard but completion rate measurement without analytics is manual

**Research date:** 2026-03-07
**Valid until:** 2026-06-07 (90 days — App Store screenshot requirements may change with new iPhone hardware; re-verify before submission)
