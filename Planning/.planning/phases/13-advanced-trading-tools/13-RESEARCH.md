# Phase 13: Advanced Trading Tools - Research

**Researched:** 2026-03-18
**Domain:** SwiftData order/alert persistence, UNUserNotificationCenter local notifications, Swift Charts Canvas overlay drawing tools, background order execution
**Confidence:** HIGH (SwiftData patterns, notification API, drawing architecture), MEDIUM (SwiftData migration with new models, order execution timing guarantees)

---

## Summary

Phase 13 adds four distinct capability areas on top of the Phase 12 candlestick chart foundation: (1) persistent limit orders and stop-loss orders that auto-execute when price crosses a threshold, (2) local push notifications when a user-defined price alert triggers, (3) chart drawing tools (trendlines, horizontal S/R lines, Fibonacci retracement) rendered as a Canvas overlay on top of the existing Swift Charts view, and (4) an "Orders & Alerts" panel listing all active pending orders and alerts per asset.

The project uses iOS 17 SwiftData throughout. Adding two new `@Model` classes — `PendingOrder` and `PriceAlert` — is a lightweight migration operation. However, the existing `TradeSimApp.swift` schema array must be updated to include both new models, and this counts as a schema change. Since the project currently has no `VersionedSchema`, the safest approach is to register the new models in the `Schema([...])` array without introducing a migration plan (SwiftData performs implicit lightweight migration when only adding new model classes to an unversioned schema). If a `VersionedSchema` plan is added, there is a documented pitfall where explicit `.lightweight` stage plans can break migration of new string-property models — so no migration plan should be introduced at this phase.

The order-check loop can piggyback on the existing 30-second `MarketDataService` polling loop by adding a `checkPendingOrders(prices:context:)` method to a new `OrderService` that is called from the same `.active` scenePhase handler in `TradeSimApp`. No `BGTaskScheduler` or separate background task is required — the app is a foreground trading game and the polling loop already covers the background trigger window. For drawing tools, Swift Charts does not expose mutable canvas access, so drawing must be implemented as a SwiftUI `Canvas` view in a `ZStack` overlay on top of `CandlestickChartView`, with `DragGesture` converted from screen coordinates to chart coordinates via `GeometryReader`.

**Primary recommendation:** Add `PendingOrder` and `PriceAlert` as new `@Model` classes registered in `TradeSimApp`'s schema array; create `OrderService` to check orders against live prices; use `UNUserNotificationCenter` for local price alerts; implement drawing tools as a `Canvas`/`DragGesture` overlay in a new `ChartDrawingOverlayView`; and build `OrdersAlertsView` as a sheet accessed from `AssetDetailView`.

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| TRD-01 | User uses coins to buy financial assets (crypto, gold, stocks, forex, futures) | Extended: limit buy orders allow placing a deferred buy at a target price; executes via the existing `TradingService.buy()` when price crosses threshold |
| TRD-02 | User sells assets to receive coins back (profit or loss at real market price) | Extended: limit sell and stop-loss orders allow deferred sell execution; `TradingService.sell()` called by `OrderService` when price triggers |
| TRD-05 | Trades execute at current market price at the time of confirmation | Phase 13 clarification: limit orders execute at the stored target price (not live market price at execution time) — this is standard limit order semantics; stop-loss executes at live price when threshold is breached |
</phase_requirements>

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftData (`@Model`) | iOS 17+ built-in | `PendingOrder` and `PriceAlert` persistence | Already used for all 7 existing model classes; no new dependency |
| UserNotifications (`UNUserNotificationCenter`) | iOS 17+ built-in | Local push notifications for price alerts | No server needed for paper trading; `UNCalendarNotificationTrigger` and `UNTimeIntervalNotificationTrigger` cover use case |
| SwiftUI `Canvas` | iOS 15+ built-in | Drawing trendlines, S/R lines, and Fibonacci retracements over the chart | Swift Charts does not expose mutable drawing; Canvas provides `GraphicsContext` for path drawing; already in iOS 17 target |
| Swift Charts (`chartOverlay`) | iOS 17+ built-in | Coordinate conversion from screen space to chart value space for drawing tool placement | `chartOverlay` + `GeometryProxy.plotAreaFrame` converts tap/drag coordinates to data values |
| `DragGesture` + `TapGesture` | SwiftUI built-in | Capture drawing input (two-point drag for trendlines, single tap for S/R) | Standard SwiftUI gesture recognizers; composable with `.simultaneousGesture` to avoid blocking chart scrolling |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `NotificationCenter` (Foundation) | Built-in | Broadcast `ordersDidChange` notification from `OrderService` so `OrdersAlertsView` refreshes | Decouples `OrderService` from view layer; same pattern as `firstTradeCompleted` in Phase 5 |
| `GuestUserService` | Project-defined | `ownerID` for filtering orders/alerts per user | All existing models use `ownerID: String` — PendingOrder and PriceAlert must match |
| `TradingService` | Project-defined (Phase 2) | Executing limit orders when triggered | `OrderService` calls `tradingService.buy()` / `tradingService.sell()` on order execution |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Canvas overlay for drawing | Third-party charting library | No suitable SwiftUI-native charting library with built-in drawing tools exists for iOS 17; adding a third-party dependency contradicts the project's no-third-party-library pattern |
| UNUserNotificationCenter local notifications | Remote APNs push | Remote push requires a server, APNs entitlements, and user authentication — none of which exist in v1 guest-mode architecture |
| Piggybacking on MarketDataService 30s loop | BGTaskScheduler background task | BGTaskScheduler requires Info.plist entitlement, `UIBackgroundModes` key, and system scheduling (iOS can delay by minutes); for a foreground game, the 30s polling loop is sufficient and already running |

**No new Swift packages required.** All capabilities use built-in iOS 17 frameworks.

---

## Architecture Patterns

### Recommended Project Structure
```
Models/
├── PendingOrder.swift         # @Model: limit/stop orders with status (pending/executed/cancelled)
├── PriceAlert.swift           # @Model: price alert with direction (above/below) and triggered flag

Services/
├── OrderService.swift         # Checks pending orders + price alerts against live prices each poll cycle
├── NotificationService.swift  # Wraps UNUserNotificationCenter: request permission, schedule, cancel

ViewModels/
├── OrdersAlertsViewModel.swift  # @Observable: loads orders + alerts for one asset, groups by status

Views/
├── AssetDetailView.swift        # Add "Orders & Alerts" toolbar button; add drawing mode toggle
Views/Components/
├── ChartDrawingOverlayView.swift  # Canvas + DragGesture overlay on top of CandlestickChartView
├── DrawingAnnotation.swift        # Value type representing one drawn annotation (type + points)
├── OrdersAlertsView.swift         # Sheet: lists active orders/alerts per asset with cancel buttons
├── PlaceOrderView.swift           # Sheet: form for limit buy/sell and stop-loss entry
├── PriceAlertFormView.swift       # Sheet: form for setting a price alert level
```

### Pattern 1: PendingOrder @Model with String-backed enum status

SwiftData has a documented pitfall where enum properties with String raw values may not persist correctly in all versions. The established project pattern (from `Transaction.type: String` in Phase 2) is to store discriminator strings as `String` properties and expose them as computed enum properties.

**What:** Store `orderType` and `status` as `String`; expose `orderTypeEnum` and `statusEnum` as computed vars.
**When to use:** Any time a new @Model needs an enum property.

```swift
// Source: Project pattern from Transaction.swift Phase 2 + Apple Developer Forums thread/731538
@Model
final class PendingOrder {
    var id: UUID
    var assetSymbol: String
    var assetType: AssetType          // AssetType is already Codable — safe to use directly
    var orderType: String             // "limitBuy" | "limitSell" | "stopLoss"
    var status: String                // "pending" | "executed" | "cancelled"
    var quantity: Double
    var targetPrice: Double           // Limit price or stop price
    var executionPrice: Double?       // Set when executed
    var createdAt: Date
    var executedAt: Date?
    var ownerID: String

    // Computed enum accessor — NOT stored by SwiftData
    enum OrderType: String { case limitBuy, limitSell, stopLoss }
    enum Status: String { case pending, executed, cancelled }

    var orderTypeEnum: OrderType { OrderType(rawValue: orderType) ?? .limitBuy }
    var statusEnum: Status { Status(rawValue: status) ?? .pending }
}
```

### Pattern 2: OrderService checks on every MarketDataService poll cycle

**What:** `OrderService` is a class (not actor — it must call `TradingService` which takes a `ModelContext`) that exposes a `checkOrders(prices:context:)` method. This method is called from `TradeSimApp`'s polling callback.
**When to use:** Any time you need to trigger side effects (trade execution, notifications) on price updates.

```swift
// Source: Project pattern — MarketDataService polling loop in TradeSimApp.swift
// Call site in TradeSimApp:
.task {
    for await _ in marketDataService.priceStream {  // or: call after startPolling()
        let prices = await marketDataService.prices
        orderService.checkOrders(prices: prices, context: sharedModelContainer.mainContext)
    }
}

// Alternatively, add a callback in MarketDataService.fetchAllPolling() or call
// from the .active scenePhase after Task { await marketDataService.startPolling() }
```

**Important:** Since `MarketDataService` is an `actor` and `TradingService` is a class requiring a `ModelContext`, `OrderService` must be `@MainActor` to safely access the SwiftData main context. The check method should be:

```swift
@MainActor
class OrderService {
    func checkOrders(prices: [String: MarketPrice], context: ModelContext) {
        // Fetch all pending PendingOrders for ownerID
        // For each order: check if price.currentPrice crosses targetPrice
        // If triggered: call TradingService.buy/sell, update order.status = "executed"
        // Also check PriceAlerts: if triggered, schedule local notification
    }
}
```

### Pattern 3: Canvas drawing overlay with coordinate conversion

**What:** A `ZStack` containing `CandlestickChartView` below and `ChartDrawingOverlayView` above. The overlay uses a `Canvas` for rendering drawn annotations and a `DragGesture` for capturing drawing input. The key challenge is converting screen-space gesture coordinates to chart data coordinates (date + price).

**When to use:** Any feature that draws on top of Swift Charts without modifying the chart's own rendering.

```swift
// Source: Apple Developer Documentation — chartOverlay(alignment:content:)
// https://developer.apple.com/documentation/swiftui/view/chartoverlay(alignment:content:)

// Coordinate conversion via chartOverlay proxy:
CandlestickChartView(viewModel: chartViewModel)
    .chartOverlay { proxy in
        GeometryReader { geo in
            // Convert drag location to chart value:
            let plotFrame = geo[proxy.plotAreaFrame]
            let chartX = gesture.location.x - plotFrame.origin.x
            if let date: Date = proxy.value(atX: chartX),
               let price: Double = proxy.value(atY: gesture.location.y - plotFrame.origin.y) {
                // date and price are now in data space
            }
        }
        .gesture(DragGesture()...)
    }
```

**Critical note:** `chartOverlay` provides coordinate conversion but blocks the chart's own gesture recognizers (the crosshair `chartXSelection`). Drawing mode and inspection mode must be mutually exclusive states in `ChartViewModel` — when drawing mode is active, the crosshair is disabled and vice versa.

### Pattern 4: Local notification scheduling for price alerts

**What:** When `OrderService` detects a `PriceAlert` has triggered, call `NotificationService.scheduleImmediate(_:)` to fire a local notification. Notification permission must be requested once at app launch (or when user sets their first alert).

```swift
// Source: Apple Developer Documentation — UNUserNotificationCenter
// https://developer.apple.com/documentation/usernotifications/unusernotificationcenter

// Request permission (call once at first alert creation):
UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
    // Store granted status in UserDefaults
}

// Schedule immediate notification (fire now):
let content = UNMutableNotificationContent()
content.title = "Price Alert: \(symbol)"
content.body = "\(symbol) crossed \(targetPrice.formatted(.currency(code: "USD")))"
content.sound = .default
let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
let request = UNNotificationRequest(identifier: alert.id.uuidString, content: content, trigger: trigger)
UNUserNotificationCenter.current().add(request)
```

### Pattern 5: Fibonacci retracement computation

**What:** Given a user-selected high and low price, compute the 6 standard Fibonacci levels and render them as horizontal lines on the canvas.
**When to use:** When user completes a two-point selection gesture for Fibonacci tool.

```swift
// Standard Fibonacci ratios:
let ratios: [Double] = [0.0, 0.236, 0.382, 0.5, 0.618, 0.786, 1.0]
// For an uptrend (high > low):
// level = high - (high - low) * ratio
// For a downtrend (low > high):
// level = low + (high - low) * ratio
```

### Anti-Patterns to Avoid

- **Storing drawing annotations in SwiftData:** Drawing overlays are session-transient. Persisting them adds SwiftData schema complexity with minimal user value. Store in `@State` or in `ChartViewModel` (`var drawingAnnotations: [DrawingAnnotation]`).
- **Creating a separate polling loop for order checking:** Never add a second `Task { while true { sleep(30) } }`. Piggyback on the existing `MarketDataService` polling.
- **Calling `BGTaskScheduler` for order execution:** iOS system scheduling is unreliable for frequent tasks (minimum 15-minute intervals in practice). The foreground 30-second loop is sufficient for paper trading.
- **Using `chartXSelection` and `DragGesture` simultaneously for drawing:** They conflict. Use a `drawingMode: Bool` toggle in `ChartViewModel` to switch between inspection (crosshair) and drawing (canvas overlay captures all gestures).
- **Requesting notification permission before user creates first alert:** Only request permission when the user explicitly creates a price alert. Do not request at app launch — Apple guidelines discourage upfront permission requests.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Local notifications | Custom in-app alert system | `UNUserNotificationCenter` | System notifications work when app is backgrounded; custom in-app alerts don't |
| Order persistence | UserDefaults/JSON file | SwiftData `@Model` | Already used for all other persistent data; provides automatic query, filtering, and migration |
| Fibonacci level math | Custom algorithm | Standard ratio array `[0, 0.236, 0.382, 0.5, 0.618, 0.786, 1.0]` with simple formula | Industry-standard ratios; no library needed |
| Chart drawing rendering | Core Graphics / CALayer | SwiftUI `Canvas` with `GraphicsContext` | Canvas is declarative, SwiftUI-integrated, and supports `Path`, `addLine`, `addEllipse` natively |

**Key insight:** All required capabilities exist in built-in iOS 17 frameworks. No new dependencies are needed, consistent with the project's established no-third-party pattern.

---

## Common Pitfalls

### Pitfall 1: SwiftData enum String raw value persistence failure
**What goes wrong:** A `@Model` property declared as `enum Status: String` may silently store nil or refuse to decode on subsequent launches.
**Why it happens:** SwiftData does not guarantee round-trip fidelity for enum properties whose raw value type is `String` in all iOS 17 minor versions.
**How to avoid:** Follow the established project pattern from `Transaction.type: String` — store the raw string value in a `String` property and expose the enum via a computed var. **Never store an enum directly as a `@Model` stored property.**
**Warning signs:** Build succeeds but fetched orders always show default status; or app crashes on launch with schema mismatch.

### Pitfall 2: SwiftData schema change — forgetting to update TradeSimApp schema array
**What goes wrong:** New `@Model` classes compile fine but are never persisted; `@Query` returns empty arrays.
**Why it happens:** SwiftData requires all `@Model` types to be registered in `Schema([...])` in `TradeSimApp.sharedModelContainer`.
**How to avoid:** Add `PendingOrder.self` and `PriceAlert.self` to the `Schema([...])` array in `TradeSimApp.swift`. Build and run — SwiftData will automatically migrate the store.
**Warning signs:** `@Query var orders: [PendingOrder]` always returns `[]`; no crash, just silent empty results.

### Pitfall 3: chartOverlay DragGesture blocking chartXSelection crosshair
**What goes wrong:** When a `DragGesture` is placed in a `chartOverlay`, it intercepts all touch events and the existing OHLCV crosshair (driven by `chartXSelection`) stops working.
**Why it happens:** Both `chartXSelection` and a manual `DragGesture` listen to the same touch stream; the overlay gesture wins.
**How to avoid:** Add `var isDrawingMode: Bool = false` to `ChartViewModel`. When `isDrawingMode == true`, show `ChartDrawingOverlayView` with the `DragGesture`; when `false`, remove the overlay and re-enable `chartXSelection`. A toolbar toggle button switches modes.
**Warning signs:** Users can't see the OHLCV tooltip while drawing mode is active — this is expected and correct; the warning is if both modes appear simultaneously.

### Pitfall 4: Order execution race condition — double execution
**What goes wrong:** A limit order triggers on one poll cycle but the SwiftData `save()` hasn't committed before the next poll at 30s, causing the order to execute twice.
**Why it happens:** The order status check reads `status == "pending"` but the context save is async and may not have flushed.
**How to avoid:** Immediately mutate `order.status = "executed"` in memory before calling `TradingService.buy/sell`, and call `try context.save()` synchronously within the same `@MainActor` method. Since `OrderService.checkOrders` is `@MainActor`, the save completes before the method returns.
**Warning signs:** User's coin balance decremented twice for one limit order; duplicate Transaction records in history.

### Pitfall 5: UNUserNotificationCenter permission not requested before scheduling
**What goes wrong:** `UNUserNotificationCenter.current().add(request)` silently drops the notification if authorization has not been granted.
**Why it happens:** The notification system requires explicit user permission before any notification can be delivered.
**How to avoid:** In `NotificationService`, check `UNUserNotificationCenter.current().notificationSettings()` before scheduling. If `authorizationStatus == .notDetermined`, call `requestAuthorization` first. Only schedule if `authorizationStatus == .authorized`.
**Warning signs:** No notifications delivered; no error thrown (the API silently drops them when not authorized).

### Pitfall 6: Stop-loss executing at targetPrice vs. live price
**What goes wrong:** Stop-loss order is meant to execute at live market price when the price drops below the threshold. If the order stores `targetPrice` and the executor always fills at `targetPrice`, the user gets a "better" fill than reality on gapping markets.
**Why it happens:** Confusion between limit price (execute AT target) and stop price (execute at MARKET when price crosses threshold).
**How to avoid:** Implement stop-loss with `TradingService.sell(price: livePrice)` where `livePrice` is the current `MarketDataService` price at execution time, not `targetPrice`. Limit orders use `price: order.targetPrice`.
**Warning signs:** Stop-loss Transaction records show `pricePerUnit == targetPrice` even when market gapped down.

---

## Code Examples

### PendingOrder @Model (safe enum pattern)

```swift
// Source: Project pattern — Transaction.swift (Phase 2) + Apple Developer Forums thread/731538
import Foundation
import SwiftData

@Model
final class PendingOrder {
    var id: UUID
    var assetSymbol: String
    var assetType: AssetType        // Codable enum — safe for SwiftData
    var orderType: String           // "limitBuy" | "limitSell" | "stopLoss"
    var status: String              // "pending" | "executed" | "cancelled"
    var quantity: Double
    var targetPrice: Double
    var executionPrice: Double?
    var createdAt: Date
    var executedAt: Date?
    var ownerID: String

    init(assetSymbol: String, assetType: AssetType, orderType: String,
         quantity: Double, targetPrice: Double, ownerID: String) {
        self.id = UUID()
        self.assetSymbol = assetSymbol
        self.assetType = assetType
        self.orderType = orderType
        self.status = "pending"
        self.quantity = quantity
        self.targetPrice = targetPrice
        self.executionPrice = nil
        self.createdAt = Date()
        self.executedAt = nil
        self.ownerID = ownerID
    }
}
```

### PriceAlert @Model

```swift
// Source: Project pattern — Holding.swift (Phase 2)
import Foundation
import SwiftData

@Model
final class PriceAlert {
    var id: UUID
    var assetSymbol: String
    var direction: String           // "above" | "below"
    var targetPrice: Double
    var isTriggered: Bool
    var createdAt: Date
    var triggeredAt: Date?
    var ownerID: String

    init(assetSymbol: String, direction: String, targetPrice: Double, ownerID: String) {
        self.id = UUID()
        self.assetSymbol = assetSymbol
        self.direction = direction
        self.targetPrice = targetPrice
        self.isTriggered = false
        self.createdAt = Date()
        self.triggeredAt = nil
        self.ownerID = ownerID
    }
}
```

### OrderService — core check logic

```swift
// Source: Project pattern — TradingService.swift (Phase 2), MarketDataService.swift (Phase 3)
@MainActor
class OrderService {
    private let tradingService: TradingService
    private let notificationService: NotificationService

    init(tradingService: TradingService, notificationService: NotificationService) {
        self.tradingService = tradingService
        self.notificationService = notificationService
    }

    func checkOrders(prices: [String: MarketPrice], context: ModelContext, ownerID: String) {
        // Check PendingOrders
        let orderDescriptor = FetchDescriptor<PendingOrder>(
            predicate: #Predicate { $0.status == "pending" && $0.ownerID == ownerID }
        )
        guard let orders = try? context.fetch(orderDescriptor) else { return }

        for order in orders {
            guard let marketPrice = prices[order.assetSymbol] else { continue }
            let live = marketPrice.currentPrice

            let shouldExecute: Bool
            switch order.orderType {
            case "limitBuy":  shouldExecute = live <= order.targetPrice
            case "limitSell": shouldExecute = live >= order.targetPrice
            case "stopLoss":  shouldExecute = live <= order.targetPrice
            default:          shouldExecute = false
            }

            if shouldExecute {
                order.status = "executed"   // Mutate immediately to prevent double-fire
                order.executedAt = Date()
                let fillPrice = order.orderType == "stopLoss" ? live : order.targetPrice
                order.executionPrice = fillPrice
                try? tradingService.execute(order: order, atPrice: fillPrice, context: context)
                try? context.save()
                NotificationCenter.default.post(name: .ordersDidChange, object: nil)
            }
        }

        // Check PriceAlerts
        let alertDescriptor = FetchDescriptor<PriceAlert>(
            predicate: #Predicate { $0.isTriggered == false && $0.ownerID == ownerID }
        )
        guard let alerts = try? context.fetch(alertDescriptor) else { return }

        for alert in alerts {
            guard let marketPrice = prices[alert.assetSymbol] else { continue }
            let live = marketPrice.currentPrice
            let triggered = alert.direction == "above" ? live >= alert.targetPrice
                                                       : live <= alert.targetPrice
            if triggered {
                alert.isTriggered = true
                alert.triggeredAt = Date()
                try? context.save()
                notificationService.scheduleImmediate(for: alert)
            }
        }
    }
}
```

### TradeSimApp.swift — schema update

```swift
// Source: TradeSimApp.swift — existing schema array pattern
let schema = Schema([
    User.self,
    Holding.self,
    Transaction.self,
    SpinRecord.self,
    WatchlistItem.self,
    LeaderboardEntry.self,
    HallOfFameEntry.self,
    PendingOrder.self,    // NEW — Phase 13
    PriceAlert.self,      // NEW — Phase 13
])
// No VersionedSchema or SchemaMigrationPlan needed — adding new model classes
// is an implicit lightweight migration (Apple WWDC23 "Migrate to SwiftData").
```

### ChartDrawingOverlayView — Canvas + DragGesture pattern

```swift
// Source: Apple Developer Documentation — Canvas, chartOverlay
// https://developer.apple.com/documentation/swiftui/canvas
// https://developer.apple.com/documentation/swiftui/view/chartoverlay(alignment:content:)
struct ChartDrawingOverlayView: View {
    @Binding var annotations: [DrawingAnnotation]
    var activeTool: DrawingTool
    @State private var inProgressPoints: [CGPoint] = []

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                // Render all committed annotations
                for annotation in annotations {
                    annotation.draw(in: context, size: size)
                }
                // Render in-progress annotation
                if inProgressPoints.count >= 1 {
                    var path = Path()
                    path.move(to: inProgressPoints[0])
                    if inProgressPoints.count > 1 {
                        path.addLine(to: inProgressPoints[1])
                    }
                    context.stroke(path, with: .color(.yellow), lineWidth: 1.5)
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if inProgressPoints.isEmpty {
                            inProgressPoints = [value.startLocation]
                        }
                        if activeTool == .trendline || activeTool == .fibonacci {
                            if inProgressPoints.count == 1 {
                                inProgressPoints.append(value.location)
                            } else {
                                inProgressPoints[1] = value.location
                            }
                        }
                    }
                    .onEnded { value in
                        commitAnnotation(from: inProgressPoints, in: geo.size)
                        inProgressPoints = []
                    }
            )
        }
    }
}
```

### Fibonacci level computation

```swift
// Source: Standard trading mathematics — verified across multiple sources
// https://www.zeiierman.com/blog/fibonacci-retracement-levels
struct FibonacciLevels {
    static let ratios: [Double] = [0.0, 0.236, 0.382, 0.5, 0.618, 0.786, 1.0]

    static func levels(from highPrice: Double, to lowPrice: Double) -> [(ratio: Double, price: Double)] {
        let range = highPrice - lowPrice
        return ratios.map { ratio in
            (ratio: ratio, price: highPrice - range * ratio)
        }
    }
}
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `chartOverlay` + manual `DragGesture` for crosshair | `chartXSelection(value:)` modifier | iOS 17 / WWDC23 | Simpler crosshair; but means drawing overlay must use separate Canvas |
| CoreData `NSPersistentContainer` for order persistence | SwiftData `@Model` with `ModelContext` | iOS 17 / WWDC23 | 70% less boilerplate; already used by entire project |
| `BGTaskScheduler` for background order checking | Piggyback on foreground 30s polling loop | Project architectural decision | Simpler; sufficient for paper trading use case |
| APNs remote push for price alerts | `UNUserNotificationCenter` local notifications | N/A — local always available | No server needed; works entirely on-device |

**Deprecated/outdated for this phase:**
- `UNCalendarNotificationTrigger` with a future date: Not needed — price alerts fire "now" when the poll loop detects a crossing, so `UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)` is the correct trigger.
- `chartOverlay` DragGesture for crosshair: The project already uses `chartXSelection`; do not revert to manual DragGesture for the crosshair.

---

## Open Questions

1. **How should drawing annotations survive app restarts?**
   - What we know: Drawing annotations stored in `@State` or `ChartViewModel` are session-transient.
   - What's unclear: Is persistence of drawing annotations a v1 requirement or can they reset on app restart?
   - Recommendation: Treat as session-transient (not persisted) for Phase 13. If persistence is desired later, a new `DrawingAnnotation @Model` can be added in a future phase. This avoids SwiftData schema complexity now.

2. **Stop-loss execution price on a market gap**
   - What we know: The 30-second poll interval means prices can gap significantly between checks.
   - What's unclear: Should the stop-loss fill at `targetPrice` or at the live price at execution time?
   - Recommendation: Fill at live price (`marketPrice.currentPrice`) for realism. Document this in the PlaceOrderView UI with "Executes at market price when threshold is crossed."

3. **Notification delivery when app is terminated**
   - What we know: `UNTimeIntervalNotificationTrigger` fires regardless of app state for scheduled future notifications; but if the trigger fires "now" (1-second delay), the notification is only delivered if the app was alive to schedule it.
   - What's unclear: If the app is fully killed, the 30s polling loop doesn't run, so no trigger is detected and no notification is scheduled.
   - Recommendation: Document this limitation in `PriceAlertFormView` with "Alerts fire when app is open or in background." This is standard for paper trading apps and acceptable for v1.

---

## Sources

### Primary (HIGH confidence)
- Apple Developer Documentation: `UNUserNotificationCenter` — https://developer.apple.com/documentation/usernotifications/unusernotificationcenter
- Apple Developer Documentation: `Canvas` — https://developer.apple.com/documentation/swiftui/canvas
- Apple Developer Documentation: `chartOverlay(alignment:content:)` — https://developer.apple.com/documentation/swiftui/view/chartoverlay(alignment:content:)
- Apple Developer Forums thread/731538 — SwiftData enum String rawValue persistence issue
- Project source: `Transaction.swift` — established String-backed enum pattern
- Project source: `TradeSimApp.swift` — schema array, ModelContainer setup, scenePhase polling pattern
- Project source: `TradingService.swift` — buy/sell method signatures for order execution
- Project source: `MarketDataService.swift` — 30s polling loop structure

### Secondary (MEDIUM confidence)
- HackingWithSwift: "Lightweight vs complex migrations" — https://www.hackingwithswift.com/quick-start/swiftdata/lightweight-vs-complex-migrations (verified: adding new @Model is lightweight)
- Apple WWDC23 "Migrate to SwiftData" — https://developer.apple.com/videos/play/wwdc2023/10189/ (adding models is implicit lightweight migration)
- Apple Developer Documentation: `SchemaMigrationPlan` — https://developer.apple.com/documentation/swiftdata/schemamigrationplan
- SwiftWithMajid: "Mastering charts in SwiftUI. Selection." — https://swiftwithmajid.com/2023/07/18/mastering-charts-in-swiftui-selection/ (chartXSelection pattern)

### Tertiary (LOW confidence — needs validation)
- Medium: "An Unauthorized Guide to SwiftData Migrations" / Atomic Robot — documented explicit `.lightweight` stage bug with new string properties; flag for validation if migration plan is ever introduced
- General Fibonacci trading documentation — ratio values 0/0.236/0.382/0.5/0.618/0.786/1.0 are consistent across all financial sources

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all components are built-in iOS 17 frameworks already used or clearly documented
- Architecture: HIGH — follows established project patterns (TradingService, MarketDataService, @Model classes)
- Pitfalls: HIGH — enum persistence pitfall verified by Apple Developer Forums; other pitfalls derived from direct code analysis of the project
- Drawing overlay: MEDIUM — Canvas + DragGesture coordinate conversion is well-documented but coordinate alignment with Swift Charts plot area requires careful `plotAreaFrame` offset math

**Research date:** 2026-03-18
**Valid until:** 2026-04-18 (stable iOS 17 APIs; SwiftData minor version pitfalls possible but stable for 30 days)
