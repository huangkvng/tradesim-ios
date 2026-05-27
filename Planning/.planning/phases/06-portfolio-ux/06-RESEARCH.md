# Phase 6: Portfolio UX - Research

**Researched:** 2026-03-07
**Domain:** SwiftUI + SwiftData portfolio views, @Observable ViewModel sorting/filtering, WatchlistItem model, HoldingDetailView, per-asset transaction history
**Confidence:** HIGH

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| PRT-01 | User views all holdings with asset name, quantity, current price, total value, and P&L | HoldingRow pattern: computed P&L from MarketPrice dict + Holding stored properties; @Query in View, ViewModel transforms |
| PRT-02 | User views P&L per holding and total portfolio P&L using live prices | Unrealized P&L formula: (currentPrice - purchasePrice) × quantity; dayChangePercent from MarketPrice.dayChangePercent; live via existing MarketDataService |
| PRT-03 | User views total portfolio value (coin balance + all asset values) and summary card with return % | Portfolio summary card: totalValue = coinBalance + Σ(price × qty); return % = gains / totalInvested where totalInvested = Σ(purchasePrice × quantity) |
| PRT-04 | User views transaction history (all executed orders) | @Query(sort: \Transaction.executedAt, order: .reverse) already established in Phase 2; Phase 6 adds per-asset filtering by assetSymbol parameter |
| PRT-05 | User adds assets to watchlist to track price without purchasing | New WatchlistItem @Model (assetSymbol, assetType, addedDate, ownerID); @Query filtered by ownerID; add/remove toggle from asset detail |
</phase_requirements>

---

## Summary

Phase 6 upgrades the basic Phase 2 PortfolioView into a comprehensive portfolio experience. The primary new infrastructure is: (1) a `WatchlistItem` SwiftData model added to the existing ModelContainer schema, (2) sorting and filtering of holdings computed in `PortfolioViewModel` (not in `@Query` — SwiftData predicates cannot evaluate computed properties), and (3) a `HoldingDetailView` showing entry price, current price, P&L, and an embedded per-asset transaction list.

The critical architectural constraint from Phase 2 holds: `@Query` lives only in Views, not ViewModels. All sorting (by P&L gainers/losers) and filtering (by AssetType) must be computed properties on `PortfolioViewModel` that transform the `[Holding]` array it receives from the View. Live prices come from `MarketDataService` (Phase 3) via `PortfolioViewModel.prices: [String: MarketPrice]` — no new network infrastructure is needed.

The watchlist tab is a new SwiftUI `TabView` tab using `@Query(filter: #Predicate<WatchlistItem> { $0.ownerID == ownerID })` in the View, plus a `WatchlistViewModel` that reads `MarketPrice` for each watched symbol and exposes price + 24h change. Adding a new `WatchlistItem` model to the existing ModelContainer requires only appending it to the schema array — no `VersionedSchema` migration is needed unless existing models also changed.

**Primary recommendation:** Keep the existing `PortfolioViewModel` and extend it with sorting/filtering computed properties. Create `WatchlistViewModel` as a separate `@Observable` class. Add `WatchlistItem` to the ModelContainer schema. Build `HoldingDetailView` as a standalone view receiving a `Holding` and the prices dict.

---

## Standard Stack

### Core (no new dependencies — all from Phases 1-3)
| Component | Version | Purpose | Notes |
|-----------|---------|---------|-------|
| SwiftUI | iOS 17+ | All UI views, TabView, NavigationLink, Picker | Established in Phase 1 |
| SwiftData | iOS 17+ | WatchlistItem @Model, @Query for holdings/transactions | Established in Phase 1 |
| @Observable | iOS 17+ | PortfolioViewModel, WatchlistViewModel | Established in Phase 2 |
| MarketDataService | Phase 3 | Live prices dict [String: MarketPrice] | Already wired to PortfolioViewModel |

### No new packages required
Phase 6 is entirely SwiftUI + SwiftData work. Zero new SPM dependencies.

---

## Architecture Patterns

### Recommended File Structure
```
TradeSim/
├── Models/
│   └── WatchlistItem.swift          # NEW: @Model for PRT-05
├── ViewModels/
│   ├── PortfolioViewModel.swift     # EXTEND: add sortedHoldings, filterHoldings, summaryCard computed props
│   └── WatchlistViewModel.swift     # NEW: watchlist price lookup, add/remove
└── Views/
    ├── Portfolio/
    │   ├── PortfolioView.swift       # UPGRADE: summary card, sort/filter controls, NavigationLink
    │   ├── HoldingRow.swift          # EXTEND or keep from Phase 2
    │   ├── HoldingDetailView.swift   # NEW: detail + embedded transaction list
    │   └── PortfolioSummaryCard.swift # NEW: cash, total value, net P&L, return %
    └── Watchlist/
        ├── WatchlistView.swift       # NEW: @Query WatchlistItem, price + 24h change
        └── WatchlistRow.swift        # NEW: single watched asset row
```

### Pattern 1: WatchlistItem @Model (new model in existing schema)

**What:** A new SwiftData `@Model` class stored in the same container as `Holding` and `Transaction`.
**When to use:** Whenever adding a model to an existing SwiftData container mid-project.

```swift
// WatchlistItem.swift
import SwiftData

@Model
class WatchlistItem {
    var assetSymbol: String = ""
    var assetType: String = ""    // matches AssetType raw value
    var addedDate: Date = Date()
    var ownerID: String = ""      // same ownerID pattern as Holding/Transaction

    init(assetSymbol: String, assetType: String, ownerID: String) {
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.addedDate = Date()
        self.ownerID = ownerID
    }
}
```

**Adding to ModelContainer:** In the app's `modelContainer` modifier or `ModelContainer` init, add `WatchlistItem.self` to the schema:

```swift
// In TradeSimApp.swift (or wherever ModelContainer is configured)
.modelContainer(for: [User.self, Holding.self, Transaction.self, SpinRecord.self, WatchlistItem.self])
```

SwiftData will add the new table automatically on first launch — no explicit migration step needed when only adding a new model (not modifying an existing one).

**Critical:** Do NOT add `@Relationship` between `WatchlistItem` and any other model. Use `ownerID: String` matching, consistent with the Phase 2 established pattern.

### Pattern 2: @Query for WatchlistItem filtered by ownerID

**What:** Fetch watchlist items for the current user, sorted by addedDate.
**In which layer:** View only (not ViewModel).

```swift
// WatchlistView.swift
struct WatchlistView: View {
    let ownerID: String
    @Query private var watchlistItems: [WatchlistItem]

    init(ownerID: String) {
        self.ownerID = ownerID
        _watchlistItems = Query(
            filter: #Predicate<WatchlistItem> { item in
                item.ownerID == ownerID
            },
            sort: \WatchlistItem.addedDate,
            order: .reverse
        )
    }

    var body: some View {
        List(watchlistItems) { item in
            WatchlistRow(item: item, price: viewModel.price(for: item.assetSymbol))
        }
    }
}
```

**Note:** The `init(ownerID:)` pattern for dynamic `@Query` predicates is the standard SwiftData approach for non-constant filter values. This is established practice from Phase 2's Holding query pattern.

### Pattern 3: Sorting holdings by P&L in ViewModel (not @Query)

**What:** `@Query` cannot sort by computed properties (P&L = function of live price, not a stored field). Sorting must happen in the ViewModel after receiving the `[Holding]` array from the View.

**Architecture:** View owns `@Query var holdings: [Holding]`. View passes holdings to ViewModel. ViewModel exposes sorted/filtered computed properties.

```swift
// PortfolioViewModel.swift
@Observable
@MainActor
class PortfolioViewModel {
    // Prices from MarketDataService (already wired in Phase 3)
    var prices: [String: MarketPrice] = [:]

    // Injected from View's @Query result
    var holdings: [Holding] = []

    // Sorting state
    enum SortOrder { case gainersFirst, losersFirst, none }
    var sortOrder: SortOrder = .none

    // Filtering state
    var selectedAssetType: AssetType? = nil  // nil = show all

    // Computed: P&L per holding (unrealized)
    func unrealizedPnL(for holding: Holding) -> Double {
        let currentPrice = prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
        return (currentPrice - holding.purchasePrice) * holding.quantity
    }

    // Computed: sorted + filtered holdings
    var displayedHoldings: [Holding] {
        var result = holdings

        // Filter by asset type
        if let type = selectedAssetType {
            result = result.filter { $0.assetType == type.rawValue }
        }

        // Sort by P&L
        switch sortOrder {
        case .gainersFirst:
            result = result.sorted { unrealizedPnL(for: $0) > unrealizedPnL(for: $1) }
        case .losersFirst:
            result = result.sorted { unrealizedPnL(for: $0) < unrealizedPnL(for: $1) }
        case .none:
            break
        }

        return result
    }
}
```

### Pattern 4: Portfolio Summary Card formulas

**What:** Computed values for the summary card (PRT-03).

```swift
// All computed in PortfolioViewModel
// totalInvested = Σ(purchasePrice × quantity) — from stored properties only
var totalInvested: Double {
    holdings.reduce(0.0) { $0 + ($1.purchasePrice * $1.quantity) }
}

// totalAssetsValue = Σ(currentPrice × quantity) — uses live prices
var totalAssetsValue: Double {
    holdings.reduce(0.0) { sum, holding in
        let price = prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
        return sum + (holding.quantity * price)
    }
}

// netPnL = totalAssetsValue - totalInvested
var netPnL: Double {
    totalAssetsValue - totalInvested
}

// portfolioReturnPercent = gains / totalInvested × 100
// Guard against division by zero when user has no holdings
var portfolioReturnPercent: Double {
    guard totalInvested > 0 else { return 0.0 }
    return (netPnL / totalInvested) * 100.0
}

// totalPortfolioValue = coinBalance + totalAssetsValue
// coinBalance comes from User model (passed in from View or ViewModel)
var totalPortfolioValue: Double {
    coinBalance + totalAssetsValue
}
```

**Display formatting:**
- P&L: use `formatted(.currency(code: "USD"))` or custom coin format
- Return %: `String(format: "%.2f%%", portfolioReturnPercent)`
- Color: green if `>= 0`, red if `< 0` — use `.foregroundStyle(netPnL >= 0 ? .green : .red)`

### Pattern 5: HoldingDetailView with NavigationLink

**What:** Tap a holding row → navigate to HoldingDetailView showing full detail + per-asset transaction history.

```swift
// PortfolioView.swift — NavigationLink from row to detail
NavigationLink {
    HoldingDetailView(
        holding: holding,
        currentPrice: prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice,
        ownerID: ownerID
    )
} label: {
    HoldingRow(holding: holding, currentPrice: prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice)
}

// HoldingDetailView.swift
struct HoldingDetailView: View {
    let holding: Holding
    let currentPrice: Double
    let ownerID: String

    // Per-asset transaction history: filter by assetSymbol
    @Query private var transactions: [Transaction]

    init(holding: Holding, currentPrice: Double, ownerID: String) {
        self.holding = holding
        self.currentPrice = currentPrice
        self.ownerID = ownerID
        _transactions = Query(
            filter: #Predicate<Transaction> { tx in
                tx.ownerID == ownerID && tx.assetSymbol == holding.assetSymbol
            },
            sort: \Transaction.executedAt,
            order: .reverse
        )
    }

    var unrealizedPnL: Double {
        (currentPrice - holding.purchasePrice) * holding.quantity
    }

    var body: some View {
        List {
            Section("Position") {
                LabeledContent("Entry Price", value: holding.purchasePrice, format: .number.precision(.fractionLength(2)))
                LabeledContent("Current Price", value: currentPrice, format: .number.precision(.fractionLength(2)))
                LabeledContent("Quantity", value: holding.quantity, format: .number)
                LabeledContent("P&L") {
                    Text(String(format: "%.2f", unrealizedPnL))
                        .foregroundStyle(unrealizedPnL >= 0 ? .green : .red)
                }
            }
            Section("Transaction History") {
                ForEach(transactions) { tx in
                    TransactionRow(transaction: tx)
                }
            }
        }
        .navigationTitle(holding.assetSymbol)
    }
}
```

### Pattern 6: Per-asset @Query predicate with two conditions

**What:** Filter transactions by both `ownerID` AND `assetSymbol` using compound `#Predicate`.

```swift
// Compound predicate — both conditions on stored properties (valid for @Query)
_transactions = Query(
    filter: #Predicate<Transaction> { tx in
        tx.ownerID == ownerID && tx.assetSymbol == holding.assetSymbol
    },
    sort: \Transaction.executedAt,
    order: .reverse
)
```

**Critical:** Both `ownerID` and `assetSymbol` are stored properties on `Transaction` (established in Phase 2) — this predicate is valid. SwiftData predicates cannot reference computed properties or cross-model joins.

### Pattern 7: Asset type filter with Picker (segmented)

**What:** SwiftUI segmented Picker to filter holdings by AssetType.

```swift
// PortfolioView.swift — filter control
Picker("Asset Type", selection: $viewModel.selectedAssetType) {
    Text("All").tag(AssetType?.none)
    ForEach(AssetType.allCases, id: \.self) { type in
        Text(type.rawValue).tag(AssetType?.some(type))
    }
}
.pickerStyle(.segmented)
```

`AssetType` must conform to `CaseIterable` (confirm this was established in Phase 1; if not, add in Phase 6).

### Pattern 8: Sort control with Menu

**What:** Dropdown sort control for gainers/losers.

```swift
Menu {
    Button("Gainers First") { viewModel.sortOrder = .gainersFirst }
    Button("Losers First") { viewModel.sortOrder = .losersFirst }
    Button("Default Order") { viewModel.sortOrder = .none }
} label: {
    Label("Sort", systemImage: "arrow.up.arrow.down")
}
```

### Pattern 9: Watchlist add/remove toggle

**What:** Toggle button on an asset view (or holding detail) to add/remove from watchlist.

```swift
// WatchlistViewModel.swift
@Observable
@MainActor
class WatchlistViewModel {
    private let context: ModelContext
    var prices: [String: MarketPrice] = [:]  // subset from MarketDataService

    func isWatched(symbol: String, ownerID: String, items: [WatchlistItem]) -> Bool {
        items.contains { $0.assetSymbol == symbol && $0.ownerID == ownerID }
    }

    func toggleWatchlist(symbol: String, assetType: String, ownerID: String, items: [WatchlistItem]) {
        if let existing = items.first(where: { $0.assetSymbol == symbol && $0.ownerID == ownerID }) {
            context.delete(existing)
        } else {
            let item = WatchlistItem(assetSymbol: symbol, assetType: assetType, ownerID: ownerID)
            context.insert(item)
        }
        try? context.save()
    }
}
```

### Pattern 10: 24h change display (WatchlistRow)

**What:** Show price and 24h change percent from `MarketPrice.dayChangePercent` (already populated by Phase 3 MarketDataService).

```swift
// WatchlistRow.swift
struct WatchlistRow: View {
    let item: WatchlistItem
    let price: MarketPrice?

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(item.assetSymbol).font(.headline)
                Text(item.assetType).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let price = price {
                VStack(alignment: .trailing) {
                    Text(price.currentPrice, format: .number.precision(.fractionLength(2)))
                        .font(.body)
                    let change = price.dayChangePercent
                    Text(String(format: "%+.2f%%", change))
                        .font(.caption)
                        .foregroundStyle(change >= 0 ? .green : .red)
                }
            } else {
                Text("—").foregroundStyle(.secondary)
            }
        }
    }
}
```

### Anti-Patterns to Avoid

- **@Query sort on computed P&L:** `@Query` cannot sort by `(currentPrice - purchasePrice) * quantity` — this is computed at runtime from live prices, not stored. Sort in ViewModel after receiving the array.
- **@Query predicate on computed properties:** Only stored `@Model` properties work in `#Predicate`. Filtering by P&L threshold must be done in ViewModel.
- **Adding @Relationship for WatchlistItem:** Do not add `@Relationship` between WatchlistItem and User/Holding. Use ownerID string matching — the established project pattern.
- **@Query in ViewModel class:** `@Query` crashes when used outside a SwiftUI `View` struct. Holdings and WatchlistItems must be queried in the View and passed to ViewModel.
- **Forgetting to add WatchlistItem to ModelContainer schema:** If omitted, SwiftData will not create the table and inserts will silently fail or crash.
- **Division by zero in return %:** When `totalInvested == 0` (no holdings), guard before dividing. Return 0.0 or show "—".
- **Mutating @Query result directly:** Never mutate the array returned by `@Query`. Mutations go through `ModelContext` in the ViewModel or service layer.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Sorting a live array | Custom sort + cache invalidation logic | Computed property on @Observable ViewModel | SwiftUI automatically re-evaluates @Observable computed properties when observed state changes; no manual invalidation needed |
| Watching for price changes | Notification center or timer observer in View | @Observable ViewModel property — SwiftUI re-renders when prices dict updates | @Observable tracks property reads; any view reading `prices[symbol]` auto-updates |
| Per-asset transaction query | Manual array filter in ViewModel | @Query with compound #Predicate in HoldingDetailView | @Query is live; ViewModel filter is a snapshot and can stale |
| Watchlist persistence | UserDefaults or custom file | SwiftData WatchlistItem @Model | Consistent with existing persistence layer; automatic persistence, no serialization code |
| Duplicate watchlist guard | Set-based deduplication | Check existing items before insert (pattern above) | SwiftData has no unique constraint enforcement; must guard at write time |

**Key insight:** The entire Phase 6 data flow is already plumbed — live prices are in `PortfolioViewModel.prices`, holdings are in SwiftData via `@Query`. Phase 6 is primarily UI composition work, not new infrastructure.

---

## Common Pitfalls

### Pitfall 1: Dynamic @Query predicate requires init(_:) pattern
**What goes wrong:** If `ownerID` is a `let` property set after `@Query` is declared, the predicate cannot use it. The `@Query` filter is static at declaration time unless you use the `init` pattern with `_query = Query(filter:)`.
**Why it happens:** SwiftData `@Query` with `#Predicate` referencing a variable requires the Query to be initialized in the View's `init` so the predicate captures the value.
**How to avoid:** Always use `init(ownerID:)` pattern for views that need dynamic query predicates (shown in Pattern 2 above).
**Warning signs:** Compile error "cannot use instance member in property initializer" or predicate always evaluates with empty/wrong ownerID.

### Pitfall 2: WatchlistItem not added to ModelContainer schema
**What goes wrong:** App launches, user tries to add to watchlist, SwiftData throws "entity not found" or similar error. Insert silently fails.
**Why it happens:** SwiftData only creates tables for models listed in the schema at container initialization.
**How to avoid:** In `TradeSimApp.swift`, add `WatchlistItem.self` to the `.modelContainer(for:)` list before any other Phase 6 work.
**Warning signs:** `context.insert(item)` throws; `@Query var watchlistItems: [WatchlistItem]` returns empty even after inserts.

### Pitfall 3: AssetType filter breaks if AssetType enum lacks CaseIterable
**What goes wrong:** Picker over `AssetType.allCases` fails to compile if `AssetType` doesn't conform to `CaseIterable`.
**Why it happens:** Phase 1 defined `AssetType` as an enum but may not have added `CaseIterable`.
**How to avoid:** Verify `AssetType` conforms to `CaseIterable` before building the filter Picker. If missing, add conformance in Phase 6 Wave 0.
**Warning signs:** Compile error referencing `.allCases` on `AssetType`.

### Pitfall 4: Duplicate watchlist items
**What goes wrong:** User taps "Add to Watchlist" twice, creating two `WatchlistItem` records for the same symbol+ownerID.
**Why it happens:** SwiftData has no unique constraint. `context.insert()` always creates a new record.
**How to avoid:** In `toggleWatchlist`, always check for an existing item before inserting. The `isWatched` check pattern above prevents duplicates.
**Warning signs:** Watchlist shows duplicate entries; removing one doesn't remove both.

### Pitfall 5: P&L shows stale "0" when prices dict has no entry
**What goes wrong:** If `prices[holding.assetSymbol]` returns nil (price not yet fetched), unrealizedPnL = 0, misleading user.
**Why it happens:** Race condition between MarketDataService loading prices and View rendering holdings.
**How to avoid:** Fall back to `holding.purchasePrice` when no live price exists (P&L = 0, which is correct — no gain/loss yet). Show a loading indicator if `prices.isEmpty`. Do not show "—" for P&L; show "0" with a subtle loading style until prices arrive.

### Pitfall 6: HoldingDetailView NavigationLink passes stale price
**What goes wrong:** Price passed to `HoldingDetailView` at navigation time is frozen at that moment. Detail view shows stale price as prices update in background.
**Why it happens:** `currentPrice: Double` is passed by value at NavigationLink creation.
**How to avoid:** Pass the symbol and ownerID to HoldingDetailView, then look up price from PortfolioViewModel or a shared MarketDataService reference inside the detail view. Do not pass `currentPrice` as a static Double — look it up from the live prices dict inside the detail view.

---

## Code Examples

### PortfolioView upgrade structure (wire summary card + sort/filter + NavigationLink)

```swift
struct PortfolioView: View {
    let ownerID: String
    @State private var viewModel = PortfolioViewModel()
    @Environment(\.modelContext) private var context

    // @Query in View — established Phase 2 pattern
    @Query private var holdings: [Holding]

    init(ownerID: String) {
        self.ownerID = ownerID
        _holdings = Query(
            filter: #Predicate<Holding> { $0.ownerID == ownerID },
            sort: \Holding.purchaseDate,
            order: .reverse
        )
    }

    var body: some View {
        NavigationStack {
            List {
                // Summary card (PRT-03)
                PortfolioSummaryCard(viewModel: viewModel)
                    .listRowInsets(EdgeInsets())

                // Sort + filter controls (PRT-01)
                Section {
                    HStack {
                        Picker("Filter", selection: $viewModel.selectedAssetType) {
                            Text("All").tag(AssetType?.none)
                            ForEach(AssetType.allCases, id: \.self) { type in
                                Text(type.rawValue).tag(AssetType?.some(type))
                            }
                        }
                        .pickerStyle(.segmented)
                        Spacer()
                        Menu {
                            Button("Gainers First") { viewModel.sortOrder = .gainersFirst }
                            Button("Losers First") { viewModel.sortOrder = .losersFirst }
                            Button("Default") { viewModel.sortOrder = .none }
                        } label: {
                            Image(systemName: "arrow.up.arrow.down")
                        }
                    }
                }

                // Holdings list (PRT-01, PRT-02)
                Section("Holdings") {
                    ForEach(viewModel.displayedHoldings) { holding in
                        NavigationLink {
                            HoldingDetailView(
                                holding: holding,
                                ownerID: ownerID,
                                prices: viewModel.prices
                            )
                        } label: {
                            HoldingRow(
                                holding: holding,
                                currentPrice: viewModel.prices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
                            )
                        }
                    }
                }
            }
            .navigationTitle("Portfolio")
            .onChange(of: holdings) { _, newHoldings in
                viewModel.holdings = newHoldings
            }
            .onAppear {
                viewModel.holdings = holdings
            }
        }
    }
}
```

### PortfolioSummaryCard (PRT-03)

```swift
struct PortfolioSummaryCard: View {
    @Bindable var viewModel: PortfolioViewModel  // or observe directly

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Portfolio Summary")
                .font(.headline)
            HStack {
                StatCell(label: "Total Value", value: String(format: "%.0f coins", viewModel.totalPortfolioValue))
                StatCell(label: "Cash", value: String(format: "%.0f coins", viewModel.coinBalance))
            }
            HStack {
                StatCell(label: "Assets Value", value: String(format: "%.2f", viewModel.totalAssetsValue))
                VStack(alignment: .leading) {
                    Text("Return")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(String(format: "%+.2f%%", viewModel.portfolioReturnPercent))
                        .font(.body).bold()
                        .foregroundStyle(viewModel.portfolioReturnPercent >= 0 ? .green : .red)
                }
            }
            Text(String(format: "Net P&L: %+.2f", viewModel.netPnL))
                .font(.subheadline)
                .foregroundStyle(viewModel.netPnL >= 0 ? .green : .red)
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
        .padding()
    }
}
```

### WatchlistView (PRT-05)

```swift
struct WatchlistView: View {
    let ownerID: String
    @State private var watchlistVM: WatchlistViewModel
    @Query private var watchlistItems: [WatchlistItem]
    @Environment(\.modelContext) private var context

    init(ownerID: String, marketDataService: MarketDataService) {
        self.ownerID = ownerID
        _watchlistVM = State(wrappedValue: WatchlistViewModel(marketDataService: marketDataService))
        _watchlistItems = Query(
            filter: #Predicate<WatchlistItem> { $0.ownerID == ownerID },
            sort: \WatchlistItem.addedDate,
            order: .reverse
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                if watchlistItems.isEmpty {
                    ContentUnavailableView(
                        "No Watchlist Items",
                        systemImage: "eye.slash",
                        description: Text("Add assets to track their price without buying.")
                    )
                } else {
                    List(watchlistItems) { item in
                        WatchlistRow(
                            item: item,
                            price: watchlistVM.prices[item.assetSymbol]
                        )
                        .swipeActions {
                            Button(role: .destructive) {
                                context.delete(item)
                                try? context.save()
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Watchlist")
        }
    }
}
```

---

## State of the Art

| Old Approach | Current Approach | Impact |
|--------------|------------------|--------|
| `@Published` + `ObservableObject` for ViewModel | `@Observable` class (iOS 17+) | No `$` prefix needed; fine-grained dependency tracking; less boilerplate |
| `@FetchRequest` (Core Data) | `@Query` with `#Predicate` (SwiftData) | Type-safe predicates; compile-time checked; no NSPredicate string errors |
| Pass data down via `@Binding` chains | Environment objects or direct `.environment()` injection | Cleaner dependency graph; ViewModel injected at root |
| `NavigationView` (deprecated) | `NavigationStack` (iOS 16+) | Stack-based navigation; programmatic path support |
| `List` row tap via `onTapGesture` | `NavigationLink` inside `List` | Native chevron indicator; correct navigation behavior |

**Deprecated/outdated:**
- `@Published var x` in `ObservableObject`: Replaced by `@Observable`. Do not mix the two patterns in Phase 6 new code.
- `@FetchRequest`: SwiftData's `@Query` is the replacement. Do not use Core Data APIs.
- `NavigationView`: Use `NavigationStack`. Already established in Phase 2.

---

## Open Questions

1. **WatchlistViewModel price source**
   - What we know: `MarketDataService` holds `prices: [String: MarketPrice]` dict; WatchlistViewModel needs a subset of this
   - What's unclear: Whether WatchlistViewModel should receive the full prices dict from PortfolioViewModel or hold a reference to MarketDataService
   - Recommendation: Pass the prices dict from the existing PortfolioViewModel into WatchlistViewModel (or use a shared environment object). Do not create a second MarketDataService instance.

2. **Where to put the "Add to Watchlist" button**
   - What we know: Watchlist add/remove should be available from an asset view
   - What's unclear: Phase 6 does not have an AssetDetailView — that's Phase 8. Phase 6 may need a minimal asset search/picker to add watchlist items for assets not yet owned.
   - Recommendation: For Phase 6, expose the "Add to Watchlist" toggle on HoldingDetailView (for owned assets) only. For non-owned assets, defer to Phase 8 when AssetDetailView is built. Document this scope boundary clearly in the plan.

3. **Tab structure: 2 tabs or 1 tab with segmented control**
   - What we know: Success criteria says "watchlist visible in separate tab"
   - What's unclear: Whether to add a 4th tab (Portfolio | Watchlist) or use a segmented control within the existing Portfolio tab
   - Recommendation: Add Watchlist as a sub-tab within the Portfolio tab area using a segmented control at the top (avoids adding a 5th root tab, keeps tab bar clean). Alternatively, embed as a second page in Portfolio's NavigationStack. Treat as implementation discretion; either approach satisfies "separate tab" intent.

4. **AssetType filter Picker width on small screens**
   - What we know: There are 5 asset types (Crypto, Gold, Stocks, Forex, Futures); segmented picker with 5 segments is very narrow on iPhone SE
   - What's unclear: Whether 5-segment Picker fits within standard iOS layout
   - Recommendation: Use a Menu/Picker in `.menu` style for the asset type filter rather than `.segmented`. This avoids overflow on small screens. Alternatively, abbreviate labels (e.g., "Crypto", "Gold", "Stocks", "FX", "Futures").

---

## Sources

### Primary (HIGH confidence)
- Phase 2 Research (02-RESEARCH.md) — `@Query` in View pattern, ownerID string matching, compound #Predicate, PortfolioViewModel structure, P&L formulas — all directly applicable to Phase 6
- Phase 3 Research (03-RESEARCH.md) — MarketPrice struct with `dayChangePercent: Double`, MarketDataService.prices dict, PortfolioViewModel bridging pattern
- Apple Developer Documentation — SwiftData @Query with dynamic predicates (init pattern): https://developer.apple.com/documentation/swiftdata/query
- Apple Developer Documentation — @Observable: https://developer.apple.com/documentation/observation
- Apple Developer Documentation — NavigationStack: https://developer.apple.com/documentation/swiftui/navigationstack

### Secondary (MEDIUM confidence)
- SwiftData schema evolution (adding a new model to existing container): documented behavior — new @Model class in schema array triggers automatic table creation without VersionedSchema; confirmed by multiple community sources consistent with Apple documentation
- Compound #Predicate with `&&`: Standard Swift macro behavior; consistent with Phase 2 single-predicate usage

### Tertiary (LOW confidence)
- Segmented Picker with 5 AssetType items fitting iPhone SE screen: not verified on-device; layout concern flagged as open question
- WatchlistViewModel sharing prices dict from PortfolioViewModel vs MarketDataService reference: architectural choice not validated against implementation; either approach is correct in theory

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all iOS 17 SwiftUI + SwiftData; established across Phases 1-3; no new APIs
- Architecture patterns (ViewModel sorting, @Query in View): HIGH — directly documented in Phase 2 research with the same codebase
- WatchlistItem model + schema evolution: HIGH — adding new @Model to container is standard SwiftData behavior
- Pitfalls: HIGH — all identified from Phase 2 established patterns; no speculative claims
- P&L and return % formulas: HIGH — simple arithmetic; formula defined in additional_context and consistent with Phase 2

**Research date:** 2026-03-07
**Valid until:** 2026-06-07 (90 days — SwiftData/SwiftUI iOS 17 APIs are stable; no new external dependencies)
