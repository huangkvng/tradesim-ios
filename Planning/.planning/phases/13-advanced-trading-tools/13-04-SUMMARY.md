---
phase: 13-advanced-trading-tools
plan: 04
subsystem: ui
tags: [swiftui, orders, alerts, swiftdata, notifications, forms, sheets]

# Dependency graph
requires:
  - phase: 13-advanced-trading-tools/13-02
    provides: NotificationService (requestAuthorization), OrderService, ordersDidChange Notification.Name
  - phase: 13-advanced-trading-tools/13-01
    provides: PendingOrder and PriceAlert @Model classes

provides:
  - PlaceOrderView: sheet form for limitBuy/limitSell/stopLoss order entry, inserts PendingOrder to SwiftData
  - PriceAlertFormView: sheet form for price alert creation, calls requestAuthorization before save
  - OrdersAlertsView: sheet panel listing active/executed orders and active/triggered alerts with cancel/delete
  - OrdersAlertsViewModel: @Observable @MainActor class loading and grouping orders/alerts per asset+ownerID
  - AssetDetailView: plus-circle leading menu + clipboard trailing button + three wired sheets

affects: []

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Sheet-per-action pattern: separate @State bool flags for each distinct sheet (showPlaceOrder, showPriceAlert, showOrdersAlerts)
    - ViewModel.load() pattern: explicit load() call on onAppear and onReceive(ordersDidChange) instead of @Query (needed because filtering by both assetSymbol and ownerID at sheet-open time)
    - Private sub-view structs: OrderRowView, ExecutedOrderRowView, AlertRowView as private structs within OrdersAlertsView file for encapsulation

key-files:
  created:
    - TradeSim/Views/Components/PlaceOrderView.swift
    - TradeSim/Views/Components/PriceAlertFormView.swift
    - TradeSim/Views/Components/OrdersAlertsView.swift
    - TradeSim/ViewModels/OrdersAlertsViewModel.swift
  modified:
    - TradeSim/Views/AssetDetailView.swift
    - TradeSim.xcodeproj/project.pbxproj

key-decisions:
  - "OrdersAlertsView uses ViewModel.load() + onReceive(ordersDidChange) instead of @Query — allows filtering by both assetSymbol and ownerID at presentation time without a custom Query init in the sheet"
  - "All four new Swift files registered in pbxproj in Task 1 commit (including OrdersAlertsView) to keep project file consistent — build verifies all files exist before commit"
  - "ToolbarItem(placement: .navigationBarLeading) for plus-circle menu — keeps trailing bar uncluttered (drawing mode tools already there); clipboard button added to trailing group before drawing toggle"

patterns-established:
  - "Sheet flags as @State bool per sheet: showPlaceOrder, showPriceAlert, showOrdersAlerts — standard SwiftUI sheet presentation pattern"
  - "ViewModel.load() called on onAppear + onReceive notification — reactive reload without @Query complexity for multi-predicate filtering"

requirements-completed: [TRD-01, TRD-02, TRD-05]

# Metrics
duration: 5min
completed: 2026-03-19
---

# Phase 13 Plan 04: Orders & Alerts UI Summary

**PlaceOrderView, PriceAlertFormView, OrdersAlertsView, and OrdersAlertsViewModel complete the user-facing side of Phase 13 — limit buy/sell/stop-loss order placement and price alert creation wired into AssetDetailView via plus-circle menu and clipboard toolbar button**

## Performance

- **Duration:** 5 min
- **Started:** 2026-03-19T17:18:01Z
- **Completed:** 2026-03-19T17:23:17Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- PlaceOrderView.swift: segmented picker for limitBuy/limitSell/stopLoss, current price display, limit/stop price and quantity fields, inserts PendingOrder to SwiftData on "Place" with ordersDidChange notification broadcast
- PriceAlertFormView.swift: above/below direction picker, target price field, calls notificationService.requestAuthorization() (permission gated) before saving PriceAlert
- OrdersAlertsViewModel.swift: @Observable @MainActor class with load() method filtering PendingOrders and PriceAlerts by assetSymbol+ownerID; groups into activeOrders, executedOrders, activeAlerts, triggeredAlerts; cancelOrder sets status="cancelled"; deleteAlert removes record
- OrdersAlertsView.swift: NavigationStack List with Active Orders (cancel button), Executed Orders (filled price badge), Active Alerts (delete button), Triggered Alerts sections; ContentUnavailableView empty state; reloads on .onAppear and ordersDidChange notification
- AssetDetailView.swift: plus-circle leading toolbar Menu (Place Limit Order / Set Price Alert), list.bullet.clipboard trailing button (Orders & Alerts), three new .sheet modifiers for all three views
- project.pbxproj: all 4 new files registered (PBXBuildFile, PBXFileReference, group children, Sources build phase)
- BUILD SUCCEEDED on both Task 1 and Task 2 verification

## Task Commits

1. **Task 1: PlaceOrderView, PriceAlertFormView, and OrdersAlertsViewModel** - `aeeb611` (feat)
2. **Task 2: OrdersAlertsView and AssetDetailView wiring** - `dc97639` (feat)

## Files Created/Modified

- `TradeSim/Views/Components/PlaceOrderView.swift` - Limit order entry form for all three order types
- `TradeSim/Views/Components/PriceAlertFormView.swift` - Price alert creation with notification permission request
- `TradeSim/Views/Components/OrdersAlertsView.swift` - Management panel listing all orders and alerts with action buttons
- `TradeSim/ViewModels/OrdersAlertsViewModel.swift` - Observable ViewModel loading and grouping orders/alerts per asset
- `TradeSim/Views/AssetDetailView.swift` - Added state flags, toolbar buttons, and sheet modifiers
- `TradeSim.xcodeproj/project.pbxproj` - Registered all 4 new files in build system

## Decisions Made

- `OrdersAlertsView` uses `ViewModel.load()` + `onReceive(ordersDidChange)` instead of `@Query` — allows filtering by both `assetSymbol` and `ownerID` at presentation time without a complex custom Query init in the sheet view.
- All 4 new Swift files registered in pbxproj in Task 1 commit (including `OrdersAlertsView`) to keep the project file consistent — build verifies all files exist before committing.
- `ToolbarItem(placement: .navigationBarLeading)` for plus-circle menu — keeps trailing toolbar uncluttered; the clipboard (Orders & Alerts) button was added to trailing group before the existing drawing toggle.

## Deviations from Plan

None - plan executed exactly as written.

## Self-Check: PASSED

- [x] TradeSim/Views/Components/PlaceOrderView.swift: FOUND
- [x] TradeSim/Views/Components/PriceAlertFormView.swift: FOUND
- [x] TradeSim/Views/Components/OrdersAlertsView.swift: FOUND
- [x] TradeSim/ViewModels/OrdersAlertsViewModel.swift: FOUND
- [x] TradeSim/Views/AssetDetailView.swift: FOUND (updated with new toolbar + sheets)
- [x] Commit aeeb611 (Task 1): FOUND
- [x] Commit dc97639 (Task 2): FOUND
- [x] BUILD SUCCEEDED with iPhone 17 Pro simulator
- [x] grep "PlaceOrderView" AssetDetailView.swift: MATCH
- [x] grep "requestAuthorization" PriceAlertFormView.swift: MATCH
- [x] grep "ContentUnavailableView" OrdersAlertsView.swift: MATCH

---
*Phase: 13-advanced-trading-tools*
*Completed: 2026-03-19*
