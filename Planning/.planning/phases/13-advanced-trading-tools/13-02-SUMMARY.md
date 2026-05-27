---
phase: 13-advanced-trading-tools
plan: 02
subsystem: services
tags: [swift, ios, notifications, order-execution, background-processing, usernotifications, swiftdata]

# Dependency graph
requires:
  - phase: 13-advanced-trading-tools
    plan: 01
    provides: PendingOrder and PriceAlert @Model classes with SwiftData schema

provides:
  - NotificationService: @MainActor @Observable UNUserNotificationCenter wrapper (requestAuthorization + scheduleImmediate)
  - OrderService: @MainActor class checking limitBuy/limitSell/stopLoss orders and PriceAlerts against live prices
  - ordersDidChange Notification.Name for UI refresh signaling
  - TradeSimApp wired with orderService initialized on launch, checkOrders called on foreground activation

affects: [13-advanced-trading-tools/13-03, 13-advanced-trading-tools/13-04]

# Tech tracking
tech-stack:
  added:
    - UserNotifications framework (UNUserNotificationCenter, UNMutableNotificationContent, UNTimeIntervalNotificationTrigger)
  patterns:
    - Status-before-trade pattern: mutate order.status = "executed" before calling TradingService to prevent double-fire on next poll
    - Rollback pattern: revert order.status = "pending" if TradingService throws (e.g. insufficient holdings)
    - @Observable on service class for SwiftUI .environment() injection compatibility
    - fillPrice differentiation: limitBuy/limitSell fill at targetPrice; stopLoss fills at live market price

key-files:
  created:
    - TradeSim/Services/NotificationService.swift
    - TradeSim/Services/OrderService.swift
  modified:
    - TradeSim/App/TradeSimApp.swift
    - TradeSim/ViewModels/TutorialViewModel.swift
    - TradeSim.xcodeproj/project.pbxproj

key-decisions:
  - "@Observable added to NotificationService — required for SwiftUI .environment() injection (cannot inject non-Observable types via environment modifier)"
  - "ordersDidChange Notification.Name added to existing extension in TutorialViewModel.swift to avoid duplicate extension definition"
  - "checkOrders called in .active scenePhase handler (not AsyncStream) — MarketDataService is an actor with internal polling loop and no public stream/callback; foreground activation is the practical check point"
  - "OrderService initialized lazily on first onAppear (not at property init time) to ensure sharedModelContainer.mainContext is ready"

patterns-established:
  - "Mutation-before-execution: set status='executed' before calling TradingService, then revert on error"
  - "fillPrice semantics: limit orders fill at targetPrice (guaranteed price), stop-loss fills at live price (market execution realism)"

requirements-completed: [TRD-01, TRD-02, TRD-05]

# Metrics
duration: 25min
completed: 2026-03-19
---

# Phase 13 Plan 02: Order Execution Engine and Notifications Summary

**OrderService auto-executes limit buy/sell and stop-loss orders against live prices; NotificationService delivers local UNUserNotificationCenter alerts when PriceAlerts trigger — both wired into TradeSimApp with @Observable environment injection**

## Performance

- **Duration:** 25 min
- **Started:** 2026-03-19T16:50:00Z
- **Completed:** 2026-03-19T17:13:00Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- NotificationService.swift: @MainActor @Observable class with requestAuthorization() (permission gating) and scheduleImmediate(for:) (1-second local notification delivery)
- OrderService.swift: @MainActor class with checkOrders() dispatching to checkPendingOrders() and checkPriceAlerts(); limitBuy/limitSell/stopLoss logic with correct fill price semantics; status-mutation-before-trade + rollback pattern
- ordersDidChange Notification.Name added to existing extension in TutorialViewModel.swift (no duplicate definition)
- TradeSimApp.swift: notificationService and orderService @State properties; lazy OrderService init in onAppear; checkOrders called in .active scenePhase handler; notificationService injected into environment
- Xcode project.pbxproj: both new files registered (PBXBuildFile + PBXFileReference + Services group children + Sources build phase)
- BUILD SUCCEEDED verified with iPhone 17 Pro simulator

## Task Commits

1. **Task 1: NotificationService and OrderService** - `3f6ae95` (feat)
2. **Task 2: Wire OrderService into TradeSimApp polling loop** - `adb6a80` (feat)

## Files Created/Modified

- `TradeSim/Services/NotificationService.swift` - UNUserNotificationCenter wrapper with permission and scheduling
- `TradeSim/Services/OrderService.swift` - Order execution engine checking PendingOrders and PriceAlerts
- `TradeSim/App/TradeSimApp.swift` - OrderService init, notificationService environment injection, checkOrders on activation
- `TradeSim/ViewModels/TutorialViewModel.swift` - Added ordersDidChange to Notification.Name extension
- `TradeSim.xcodeproj/project.pbxproj` - Registered NotificationService.swift and OrderService.swift in build system

## Decisions Made

- `@Observable` added to `NotificationService` — required because SwiftUI's `.environment()` modifier (used to inject into view hierarchy) requires the type to conform to `Observable`. This is a correctness requirement, not a feature addition.
- `ordersDidChange` placed in existing `Notification.Name` extension in TutorialViewModel.swift — avoids duplicate extension definitions; extension already serves as the notification name registry for the app.
- MarketDataService is an `actor` with no `AsyncStream` or publisher — the plan's alternative integration path was used: `checkOrders` called in the `.active` scenePhase handler with current actor-isolated prices. This fires on foreground activation which is the main practical use case.
- OrderService initialized lazily in `onAppear` (not at `@State` declaration time) — `sharedModelContainer.mainContext` is only available after the model container is configured, which happens at struct init time but referencing it at property init time causes Swift initialization ordering issues.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Added @Observable to NotificationService**
- **Found during:** Task 2 verification (build)
- **Issue:** `.environment(notificationService)` requires the type to conform to `Observable`; plain `@MainActor class` does not satisfy this. Build error: "instance method 'environment' requires that 'NotificationService' conform to 'Observable'"
- **Fix:** Added `@Observable` macro and `import Observation` to NotificationService.swift
- **Files modified:** TradeSim/Services/NotificationService.swift
- **Verification:** BUILD SUCCEEDED after fix
- **Committed in:** adb6a80 (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 build error)
**Impact on plan:** Required to satisfy SwiftUI environment injection conformance. No scope creep.

## Next Phase Readiness

- OrderService and NotificationService are functional and wired into the app
- Phase 13 Plan 03 (UI for creating limit orders) can proceed — OrderService.checkOrders is the runtime dependency
- Phase 13 Plan 04 (UI for price alerts) can proceed — NotificationService.scheduleImmediate and PriceAlert model are both ready

## Self-Check: PASSED

- [x] TradeSim/Services/NotificationService.swift exists
- [x] TradeSim/Services/OrderService.swift exists
- [x] Commits 3f6ae95 and adb6a80 exist in git log
- [x] BUILD SUCCEEDED with simulator destination
- [x] ordersDidChange defined (TutorialViewModel.swift line grep confirmed)
- [x] checkOrders called in TradeSimApp.swift (grep confirmed)

---
*Phase: 13-advanced-trading-tools*
*Completed: 2026-03-19*
