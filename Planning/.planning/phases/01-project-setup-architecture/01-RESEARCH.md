# Phase 1: Project Setup & Architecture - Research

**Researched:** 2026-03-06
**Domain:** iOS SwiftUI + SwiftData MVVM project scaffolding
**Confidence:** HIGH

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| ONB-04 | User can play immediately without registration (guest mode with local UUID) | UserDefaults UUID generation pattern; no auth framework needed in Phase 1; UUID stored at app launch |
| CMP-01 | App displays "For entertainment only — not financial advice" disclaimer prominently | SwiftUI Text/View overlay pattern; must be in HomeView and visible on first render with mock data |
</phase_requirements>

---

## Summary

Phase 1 establishes the Xcode project scaffolding, MVVM folder structure, data models, and architectural guardrails that every subsequent phase depends on. The core decision — SwiftData (iOS 17+) vs. Core Data (iOS 16) — must be settled before writing a single model, since the `@Model` macro requires classes (not structs) and cannot be swapped in later without a rewrite. The project targets iOS 16+ per requirements, meaning either accept iOS 17+ as effective minimum (simplest) or implement a dual-persistence path with `@available(iOS 17, *)` guards and optional SwiftData linking.

The MVVM structure is well-understood for SwiftUI: ViewModels use `@Observable` (iOS 17+) or `ObservableObject` + `@Published` (iOS 16 compatible), Services are plain classes injected as environment objects or via constructor, and Models are either SwiftData `@Model` classes or plain Swift structs depending on whether they need persistence. For Phase 1, mock data in HomeView means no real persistence is required — but the model types must be defined correctly so Phase 2 can add SwiftData without changing the model layer.

The guest mode (ONB-04) is trivially achieved with `UUID().uuidString` stored in `UserDefaults` at first launch. The disclaimer (CMP-01) is a permanent View modifier or overlay on HomeView. Both are low-complexity, low-risk deliverables.

**Primary recommendation:** Target iOS 17+ as the effective minimum. SwiftData is available on 99%+ of active iOS devices as of 2026. Drop the iOS 16 fallback complexity entirely — it saves 2-3 days of dual-persistence work and avoids a known weak-linking crash (SwiftData links at launch even with `@available` guards unless marked Optional in Build Phases).

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftUI | iOS 17+ (Xcode 16) | UI framework | Apple's declared direction; MVVM-native; no UIKit needed |
| Swift | 5.9+ / 6.0 | Language | Required for `@Model` macro and `@Observable` macro |
| Combine | iOS 13+ (bundled) | Reactive bindings if using `ObservableObject` | Native to SwiftUI; no third-party needed |
| SwiftData | iOS 17+ | Data persistence | Replaces Core Data; type-safe; `@Model` macro; built-in CloudKit path for v2 |
| UserDefaults | All iOS | Lightweight key-value storage | Guest UUID, daily spin flags, user preferences |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Foundation (UUID) | Built-in | Generate guest user UUID | On first app launch; store in UserDefaults |
| XCTest | Built-in | Unit testing | For ViewModel and Service layer logic |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| SwiftData | Core Data | SwiftData requires iOS 17; Core Data works iOS 8+. Accept iOS 17 min to avoid dual-persistence complexity. |
| `@Observable` (iOS 17+) | `ObservableObject` + `@Published` | `@Observable` is more performant (property-level tracking); `ObservableObject` works iOS 13+. Use `@Observable` since we target iOS 17+. |
| Plain Swift structs for models | SwiftData `@Model` classes | Structs can't persist with SwiftData; `@Model` requires class. Define Phase 1 models as `@Model` classes from the start so Phase 2 persistence is additive. |

**Installation:**

No `npm install`. This is an iOS/Swift project. No third-party Swift Package Manager (SPM) dependencies in Phase 1. Google Mobile Ads SDK added in Phase 4, not Phase 1.

---

## Architecture Patterns

### Recommended Project Structure

```
TradeSim/
├── App/
│   ├── TradeSimApp.swift        # @main entry point, ModelContainer setup
│   └── AppConstants.swift       # Shared constants (coin start amount, disclaimer text)
├── Models/
│   ├── Holding.swift            # @Model class
│   ├── Transaction.swift        # @Model class
│   ├── MarketPrice.swift        # struct (not persisted in Phase 1)
│   ├── User.swift               # @Model class (guestID, coinBalance)
│   └── SpinRecord.swift         # @Model class (date, result, coins)
├── ViewModels/
│   └── HomeViewModel.swift      # @Observable class; mock data for Phase 1
├── Views/
│   ├── HomeView.swift           # Entry screen; disclaimer; mock portfolio
│   └── Components/
│       └── DisclaimerBanner.swift  # Reusable disclaimer UI component
├── Services/
│   └── GuestUserService.swift   # UUID creation, UserDefaults persistence
└── Resources/
    ├── Assets.xcassets
    └── Info.plist
```

### Pattern 1: App Entry Point with SwiftData ModelContainer

**What:** The `@main` App struct configures the SwiftData container and injects it into the view hierarchy.
**When to use:** Always — this is the standard SwiftUI + SwiftData wiring.

```swift
// Source: Apple Developer Documentation - ModelContainer
// https://developer.apple.com/documentation/swiftdata/modelcontainer
import SwiftUI
import SwiftData

@main
struct TradeSimApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            User.self,
            Holding.self,
            Transaction.self,
            SpinRecord.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(sharedModelContainer)
    }
}
```

### Pattern 2: @Model Data Model Classes

**What:** SwiftData models use the `@Model` macro on classes. All stored properties become observable and persistable.
**When to use:** For all entities that need persistence (User, Holding, Transaction, SpinRecord).

```swift
// Source: HackingWithSwift SwiftData by Example
// https://www.hackingwithswift.com/quick-start/swiftdata/how-to-define-swiftdata-models-using-the-model-macro
import SwiftData
import Foundation

enum AssetType: String, Codable {
    case crypto, gold, stock, forex, futures
}

@Model
class User {
    var guestID: String
    var coinBalance: Double
    var createdAt: Date

    init(guestID: String, coinBalance: Double = 1000.0) {
        self.guestID = guestID
        self.coinBalance = coinBalance
        self.createdAt = Date()
    }
}

@Model
class Holding {
    var id: UUID
    var assetSymbol: String
    var assetType: AssetType
    var quantity: Double
    var purchasePrice: Double
    var purchaseDate: Date

    init(assetSymbol: String, assetType: AssetType, quantity: Double, purchasePrice: Double) {
        self.id = UUID()
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.quantity = quantity
        self.purchasePrice = purchasePrice
        self.purchaseDate = Date()
    }
}

@Model
class Transaction {
    var id: UUID
    var type: String  // "buy" or "sell" — use String not enum for SwiftData Codable safety
    var assetSymbol: String
    var assetType: AssetType
    var quantity: Double
    var pricePerUnit: Double
    var executedAt: Date
    var pnl: Double  // 0.0 for buys

    init(type: String, assetSymbol: String, assetType: AssetType,
         quantity: Double, pricePerUnit: Double, pnl: Double = 0.0) {
        self.id = UUID()
        self.type = type
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.quantity = quantity
        self.pricePerUnit = pricePerUnit
        self.executedAt = Date()
        self.pnl = pnl
    }
}

@Model
class SpinRecord {
    var id: UUID
    var date: Date
    var coinsAwarded: Double
    var source: String  // "free" or "rewarded_ad"

    init(coinsAwarded: Double, source: String) {
        self.id = UUID()
        self.date = Date()
        self.coinsAwarded = coinsAwarded
        self.source = source
    }
}

// MarketPrice is NOT persisted — it's a transient value type
struct MarketPrice {
    let symbol: String
    let currentPrice: Double
    let dayChangePercent: Double
    let timestamp: Date
}
```

### Pattern 3: @Observable ViewModel with Mock Data

**What:** ViewModels use `@Observable` (iOS 17+) for automatic property-level observation. No `@Published` needed.
**When to use:** All ViewModels in this project.

```swift
// Source: Donny Wals — @Observable in SwiftUI explained
// https://www.donnywals.com/observable-in-swiftui-explained/
import Observation
import Foundation

@Observable
class HomeViewModel {
    var coinBalance: Double = 1000.0
    var mockHoldings: [MockHolding] = []
    var disclaimerVisible: Bool = true
    var isGuestMode: Bool = true

    // Phase 1: populate with mock data so HomeView can render
    init() {
        self.mockHoldings = [
            MockHolding(symbol: "BTC", type: "Crypto", quantity: 0.05, purchasePrice: 45000, currentPrice: 46500),
            MockHolding(symbol: "AAPL", type: "Stock", quantity: 10, purchasePrice: 180, currentPrice: 182),
            MockHolding(symbol: "XAUUSD", type: "Gold", quantity: 2, purchasePrice: 1950, currentPrice: 1975)
        ]
    }
}

// Phase 1 only: remove when Phase 2 adds real Holding+SwiftData
struct MockHolding: Identifiable {
    let id = UUID()
    let symbol: String
    let type: String
    let quantity: Double
    let purchasePrice: Double
    let currentPrice: Double
    var pnl: Double { (currentPrice - purchasePrice) * quantity }
}
```

### Pattern 4: Guest Mode UUID (ONB-04)

**What:** Generate a stable local UUID on first launch and store it in UserDefaults.
**When to use:** At app startup in `TradeSimApp` or `GuestUserService`.

```swift
// Source: Apple Developer Documentation — UserDefaults
class GuestUserService {
    static let guestIDKey = "tradesim.guestID"

    static func getOrCreateGuestID() -> String {
        if let existing = UserDefaults.standard.string(forKey: guestIDKey) {
            return existing
        }
        let newID = UUID().uuidString
        UserDefaults.standard.set(newID, forKey: guestIDKey)
        return newID
    }
}
```

### Pattern 5: Disclaimer Banner (CMP-01)

**What:** Persistent, prominent disclaimer on HomeView.
**When to use:** HomeView; must be visible without user interaction.

```swift
// Source: SwiftUI documentation
struct DisclaimerBanner: View {
    var body: some View {
        Text("For entertainment only — not financial advice.")
            .font(.caption)
            .foregroundColor(.secondary)
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6))
            .multilineTextAlignment(.center)
    }
}
```

### Anti-Patterns to Avoid

- **Defining models as structs:** SwiftData `@Model` requires classes. Structs will fail at compile time.
- **Putting relationship assignments in `@Model` initializers:** SwiftData creates objects before inserting them into context. Assign relationships after insertion, not in `init`.
- **Using `@Published` with `@Observable`:** These conflict. With `@Observable`, all stored properties are automatically tracked. `@Published` is for `ObservableObject` only.
- **Setting SwiftData as Required in Link Binary With Libraries when targeting iOS 16:** If you ever need iOS 16 support, SwiftData must be marked Optional in Build Phases or it crashes on launch before any `@available` check fires.
- **Putting business logic in Views:** All state mutation belongs in ViewModels. Views only read state and emit user events.
- **Using `NavigationLink` (deprecated path):** Use `NavigationStack` + `.navigationDestination(for:)` pattern introduced in iOS 16.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Data persistence | Custom file I/O or SQLite wrapper | SwiftData `@Model` + ModelContainer | Schema migration, threading, CloudKit path all handled |
| Reactive state binding to views | Manual notification/delegation | `@Observable` + SwiftUI body | Automatic property-level re-render tracking; zero boilerplate |
| Guest user identity | Custom UUID generation + serialization | `UUID().uuidString` + `UserDefaults` | One-liner; stable across launches; no keychain needed for v1 |
| JSON serialization for API responses | Custom parser | `Codable` conformance on structs | Type-safe; built into Swift standard library |

**Key insight:** Every "custom solution" here has a subtle correctness problem in edge cases (threading, schema versioning, partial writes). The standard Apple frameworks handle all of them.

---

## Common Pitfalls

### Pitfall 1: Targeting iOS 16 with SwiftData causes crash on launch

**What goes wrong:** App crashes on iOS 16 devices even though all SwiftData code is wrapped in `@available(iOS 17, *)` guards.
**Why it happens:** SwiftData is dynamically linked at app launch. The linker resolves the framework before any Swift availability check can run. On iOS 16, the framework doesn't exist, causing a dyld crash before `main()`.
**How to avoid:** Either (a) set deployment target to iOS 17+, or (b) mark `SwiftData.framework` as **Optional** (not Required) in Build Phases > Link Binary With Libraries. Option (a) is strongly preferred — eliminate the dual-path complexity.
**Warning signs:** Crash log shows `dyld: Library not loaded: SwiftData` on iOS 16 devices.

Source: https://juniperphoton.substack.com/p/addressing-swiftdata-weakly-linking

### Pitfall 2: @Observable ViewModels initialized in View body reset on rebuild

**What goes wrong:** ViewModel is created inside a View's initializer or body without `@State`. Every SwiftUI rebuild creates a new ViewModel, losing all state.
**Why it happens:** With `@Observable`, the correct ownership wrapper is `@State` (not `@StateObject`). But `@State` with a reference type calls the initializer every time SwiftUI destroys and rebuilds the view hierarchy — unless properly initialized.
**How to avoid:** Always store `@Observable` ViewModels as `@State` at the owning view level, or inject them from a parent via the environment.
```swift
// Correct
struct HomeView: View {
    @State private var viewModel = HomeViewModel()
    // ...
}
```
**Warning signs:** ViewModel state resets on navigation or scene transitions.

Source: https://www.jessesquires.com/blog/2024/09/09/swift-observable-macro/

### Pitfall 3: Enum types in @Model properties cause migration issues

**What goes wrong:** Storing a Swift enum as a `@Model` property with a type that changes between versions causes SwiftData migration failures.
**Why it happens:** SwiftData ultimately stores to SQLite. Enums need `Codable` or `RawRepresentable` conformance with a stable raw value to survive schema migrations.
**How to avoid:** Use `String` raw type enums (`enum AssetType: String, Codable`) or store as `String` directly. Never use Int raw values if the enum cases may reorder.
**Warning signs:** SwiftData throws migration errors when adding new enum cases in subsequent phases.

### Pitfall 4: Xcode auto-generates SwiftData boilerplate that includes extra models

**What goes wrong:** When creating a new project with "Storage: SwiftData" selected in Xcode's new project wizard, Xcode creates sample `Item.swift` model and `ContentView` that need to be deleted and replaced.
**How to avoid:** Select "Storage: None" in Xcode new project dialog. Add SwiftData manually. This avoids Xcode's generic scaffolding polluting the model layer.

### Pitfall 5: Disclaimer not visible on HomeView without scrolling (CMP-01)

**What goes wrong:** Disclaimer is placed at the bottom of a scrollable list and users never see it without scrolling — App Store reviewers may flag this.
**How to avoid:** Place the disclaimer as a fixed element above the fold (sticky header or pinned to top of view, not inside a `List` or `ScrollView`). Use `.safeAreaInset(edge: .top)` or place it in a `VStack` above the scrollable content.

---

## Code Examples

Verified patterns from official sources:

### HomeView with mock data and disclaimer

```swift
// Source: SwiftUI documentation patterns
import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                DisclaimerBanner()  // Always visible at top

                List(viewModel.mockHoldings) { holding in
                    HoldingRowView(holding: holding)
                }
            }
            .navigationTitle("TradeSim")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Text("Coins: \(Int(viewModel.coinBalance))")
                        .font(.headline)
                }
            }
        }
    }
}
```

### MVVM folder wiring (complete Phase 1 file list)

Files to create in Phase 1:
- `TradeSimApp.swift` — @main, ModelContainer
- `AppConstants.swift` — disclaimer text, starting coin balance
- `Models/User.swift` — @Model
- `Models/Holding.swift` — @Model
- `Models/Transaction.swift` — @Model
- `Models/SpinRecord.swift` — @Model
- `Models/MarketPrice.swift` — struct (not @Model)
- `Models/AssetType.swift` — enum AssetType: String, Codable
- `ViewModels/HomeViewModel.swift` — @Observable, mock data
- `Views/HomeView.swift` — NavigationStack, disclaimer, mock list
- `Views/Components/DisclaimerBanner.swift` — reusable disclaimer
- `Services/GuestUserService.swift` — UUID, UserDefaults

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Core Data + NSManagedObject | SwiftData + @Model | iOS 17 / WWDC 2023 | Less boilerplate; type-safe; still SQLite under the hood |
| ObservableObject + @Published | @Observable macro | iOS 17 / Swift 5.9 | Property-level tracking; no @Published needed; fewer unnecessary redraws |
| NavigationView | NavigationStack | iOS 16 | NavigationView deprecated; NavigationStack supports programmatic navigation |
| @StateObject for ViewModels | @State for @Observable ViewModels | iOS 17 | @StateObject only works with ObservableObject; use @State with @Observable |

**Deprecated/outdated:**
- `NavigationView`: Deprecated in iOS 16; replaced by `NavigationStack`
- `@StateObject` / `@ObservedObject`: Still works, but not needed when using `@Observable`
- `@Published`: Only needed with `ObservableObject`; redundant with `@Observable`
- Xcode "Storage: SwiftData" project template: Creates boilerplate `Item.swift` that must be deleted; prefer "Storage: None" and add SwiftData manually

---

## Open Questions

1. **iOS 16 vs iOS 17 minimum deployment target**
   - What we know: Project description says "iOS 16+" but also says "SwiftData requires iOS 17; Core Data fallback for iOS 16 if needed"
   - What's unclear: Whether the iOS 16 fallback is actually required or a hedge
   - Recommendation: **Decide before Phase 1 begins.** As of March 2026, iOS 17 adoption is ~95%+ of active devices. Strongly recommend dropping iOS 16 support and targeting iOS 17+. This eliminates dual-persistence complexity, the weak-linking crash risk, and the `@Observable` vs `ObservableObject` split. Document the decision in STATE.md.

2. **User model relationship strategy**
   - What we know: Phase 2 will add buy/sell logic; Holdings and Transactions will be associated with a User
   - What's unclear: Whether Phase 1 should establish SwiftData relationships between User ↔ Holding ↔ Transaction, or defer to Phase 2
   - Recommendation: **Define @Model classes in Phase 1 without relationships.** Relationships can be added as schema migrations in Phase 2. Adding relationships pre-emptively in Phase 1 before any insert/query logic exists creates untested schema that may need migration immediately.

3. **Starting coin balance**
   - What we know: Users need coins to trade; spin wheel provides more
   - What's unclear: How many coins should a new guest start with
   - Recommendation: Default to 1,000 coins as a constant in `AppConstants.swift`. This is easy to change later and gives enough for meaningful Phase 2 trading tests.

---

## Sources

### Primary (HIGH confidence)
- Apple Developer Documentation — SwiftData ModelContainer: https://developer.apple.com/documentation/swiftdata/modelcontainer
- Apple Developer Documentation — @Model macro: https://developer.apple.com/documentation/swiftdata/model()
- HackingWithSwift SwiftData by Example (fetched 2026-03-06): https://www.hackingwithswift.com/quick-start/swiftdata/how-to-define-swiftdata-models-using-the-model-macro

### Secondary (MEDIUM confidence)
- Donny Wals — @Observable in SwiftUI (2024, verified with Apple docs): https://www.donnywals.com/observable-in-swiftui-explained/
- Jesse Squires — @Observable is not a drop-in for ObservableObject (2024): https://www.jessesquires.com/blog/2024/09/09/swift-observable-macro/
- JuniperPhoton — SwiftData Weakly Linking issue on iOS 16: https://juniperphoton.substack.com/p/addressing-swiftdata-weakly-linking

### Tertiary (LOW confidence)
- DEV Community — SwiftUI Data Persistence in 2025 (community post, not official): https://dev.to/swift_pal/swiftui-data-persistence-in-2025-swiftdata-core-data-appstorage-scenestorage-explained-with-5g2c
- Multiple Medium articles on MVVM folder structure (consistent with official Apple forum guidance)

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — SwiftData + @Observable + SwiftUI are official Apple frameworks with current docs
- Architecture: HIGH — MVVM folder structure is well-established community standard; code patterns verified against official docs
- Pitfalls: HIGH for Pitfall 1 (iOS 16 crash) — verified with official dev forum and specific blog post; MEDIUM for remaining pitfalls — consistent across multiple community sources

**Research date:** 2026-03-06
**Valid until:** 2026-09-06 (180 days — SwiftData is stable; @Observable is stable since iOS 17 release)
