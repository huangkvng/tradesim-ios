# Phase 2 Research: Core Data & Portfolio Engine

**Phase:** 2 — Core Data & Portfolio Engine
**Date:** 2026-03-06
**Confidence:** HIGH

---

## Key Findings

### 1. SwiftData @Query for live holdings

`@Query` in a SwiftUI View automatically observes the ModelContext and refreshes the UI when data changes — no manual publisher needed.

```swift
// In a View (NOT in a ViewModel)
@Query(sort: \Holding.purchaseDate, order: .reverse) var holdings: [Holding]
```

**Critical:** `@Query` only works directly in a View, not inside an `@Observable` ViewModel class. The ViewModel receives the data via a binding or the View passes it in. Recommended pattern for Phase 2: fetch in View, pass array to ViewModel methods.

**Filtering by user:** SwiftData `@Query` with a `#Predicate` filter:
```swift
@Query(filter: #Predicate<Holding> { $0.ownerID == guestID }) var holdings: [Holding]
```
Since Phase 1 deferred relationships, use `ownerID: String` on Holding/Transaction as a foreign-key substitute rather than a SwiftData `@Relationship`. This avoids schema migration risk.

### 2. Adding ownerID (safe schema evolution from Phase 1)

Phase 1 models have no User relationship. Phase 2 adds `ownerID: String` to Holding and Transaction. SwiftData handles this as a new property with a default value automatically — no explicit migration needed IF a default is provided.

```swift
@Model class Holding {
    var ownerID: String = ""   // add with default — SwiftData migrates automatically
    // existing fields...
}
```

**DO NOT** add a SwiftData `@Relationship` in Phase 2 — it requires a migration schema version. Use ownerID string matching instead. `@Relationship` can be added in Phase 6+ when schema versioning is established.

### 3. Trading Engine: Buy Logic (TRD-01, TRD-05)

```
BUY flow:
1. Validate: coinBalance >= (price × quantity)
2. Deduct coins: user.coinBalance -= price × quantity
3. Check if Holding for this symbol+ownerID already exists
   a. If exists: "average down" — update quantity and recalculate purchasePrice
      newQty = old.quantity + quantity
      newAvgPrice = (old.purchasePrice * old.quantity + price * quantity) / newQty
   b. If not exists: create new Holding, insert into context
4. Create Transaction(type: "buy", ...)
5. Save: try context.save()
```

**Averaging down formula** (weighted average):
`newAvgPrice = (existingQty × existingPrice + newQty × newPrice) / (existingQty + newQty)`

### 4. Trading Engine: Sell Logic (TRD-02, TRD-05)

```
SELL flow:
1. Validate: holding exists AND holding.quantity >= quantity to sell
2. Calculate proceeds: proceeds = price × quantity
3. Add coins: user.coinBalance += proceeds
4. Calculate P&L: pnl = (price - holding.purchasePrice) × quantity
5. Update holding quantity:
   a. If holding.quantity - quantity == 0: context.delete(holding)
   b. If holding.quantity - quantity > 0: holding.quantity -= quantity
6. Create Transaction(type: "sell", pnl: pnl, ...)
7. Save: try context.save()
```

### 5. P&L Calculation (PRT-02)

Per holding (unrealized P&L):
```swift
var unrealizedPnL: Double {
    (currentPrice - purchasePrice) * quantity
}
var unrealizedPnLPercent: Double {
    ((currentPrice - purchasePrice) / purchasePrice) * 100
}
```

`currentPrice` comes from a `MarketPrice` struct (passed in from Phase 3 later; Phase 2 uses mock prices keyed by symbol).

### 6. Portfolio Total Value (PRT-03)

```swift
var totalPortfolioValue: Double {
    let assetsValue = holdings.reduce(0.0) { sum, holding in
        let price = marketPrices[holding.assetSymbol]?.currentPrice ?? holding.purchasePrice
        return sum + (holding.quantity * price)
    }
    return coinBalance + assetsValue
}
```

Phase 2: `marketPrices` is a `[String: MarketPrice]` dictionary with mock static values. Phase 3 replaces with live API data.

### 7. TradingService architecture

Create a `TradingService` that accepts a `ModelContext` and executes trades. This keeps business logic out of ViewModels and Views.

```swift
class TradingService {
    private let context: ModelContext

    init(context: ModelContext) { self.context = context }

    func buy(symbol: String, assetType: AssetType, quantity: Double, price: Double, ownerID: String) throws -> Transaction
    func sell(symbol: String, quantity: Double, price: Double, ownerID: String) throws -> Transaction
    func holdings(for ownerID: String) throws -> [Holding]
    func transactions(for ownerID: String) throws -> [Transaction]
    func totalPortfolioValue(holdings: [Holding], coinBalance: Double, prices: [String: Double]) -> Double
}
```

`ModelContext` is injected from the SwiftUI Environment via:
```swift
@Environment(\.modelContext) private var context
```

### 8. PortfolioViewModel

`@Observable class PortfolioViewModel` orchestrates display:
- Holds `[MockMarketPrice]` (Phase 2 mock; Phase 3 upgrades to live)
- Exposes computed `totalValue`, `totalPnL`, `pnlPercent`
- Calls `TradingService` methods for buy/sell
- Error state for insufficient funds, no holding to sell

### 9. TransactionHistory (PRT-04)

`@Query(sort: \Transaction.executedAt, order: .reverse)` in `TransactionHistoryView` gives automatic live list. No manual refresh needed.

### 10. Pitfalls

| # | Pitfall | Mitigation |
|---|---------|-----------|
| 1 | `@Query` inside ViewModel (class) — crashes | Put @Query only in View structs |
| 2 | ModelContext.save() not called — data lost on restart | Always call try context.save() after mutations |
| 3 | Selling more than available quantity | Guard: `holding.quantity >= qty` before sell |
| 4 | Floating point rounding in coin balance | Use `round(x * 100) / 100` or Decimal for display |
| 5 | Adding @Relationship without VersionedSchema | Skip @Relationship in Phase 2; use ownerID string |
| 6 | Deleting Holding without checking partial sell | Compare quantities before delete vs update |
| 7 | @Query predicate on computed property | Only filter on stored @Model properties |

---

## Recommended Plan Structure

| Plan | Content | Wave |
|------|---------|------|
| 02-01 | Schema evolution (add ownerID) + TradingService (buy/sell logic) | 1 |
| 02-02 | PortfolioViewModel + PortfolioView (holdings list, P&L, total value) | 2 |
| 02-03 | TransactionHistoryView + wire buy/sell UI into HomeView | 2 (parallel with 02-02) |
| 02-04 | Human checkpoint: buy/sell flow end-to-end, data persists | 3 |

---

## Open Questions

1. **Mock prices for Phase 2**: Use hardcoded `[String: Double]` dict in TradingService (e.g., BTC=46500, AAPL=182, XAUUSD=1975). Phase 3 replaces with live API.
2. **Partial sell UI**: Phase 2 should support selling any quantity up to held amount. Full sell = delete Holding.
3. **Coin precision**: Display with 0 decimal places (whole coins) for UX clarity; store as Double for precision.

---

## RESEARCH COMPLETE
