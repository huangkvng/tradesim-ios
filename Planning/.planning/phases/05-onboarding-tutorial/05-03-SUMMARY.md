---
phase: 05-onboarding-tutorial
plan: "03"
subsystem: onboarding-wiring
tags: [tutorial, settings, free-spin, milestone-toast, homeview]
dependency_graph:
  requires: ["05-01", "05-02"]
  provides: ["SettingsView", "FreeSpinBannerView", "HomeView-overlays"]
  affects: ["HomeView.swift"]
tech_stack:
  added: []
  patterns: ["SwiftUI overlay chaining", "scenePhase onChange", "NotificationCenter onReceive", "DispatchQueue.main.asyncAfter for toast dismiss"]
key_files:
  created:
    - TradeSim/Views/SettingsView.swift
    - TradeSim/Views/FreeSpinBannerView.swift
  modified:
    - TradeSim/Views/HomeView.swift
decisions:
  - "Settings tab added as 5th tab (tag 4) to preserve existing Home/Portfolio/History/EarnCoins structure"
  - "SettingsView hosts its own TutorialOverlayView — restart takes effect immediately without returning to HomeView"
  - "FreeSpinBanner onSpinNow uses selectedTab=3 (not plan-specified 2) to correctly target Earn Coins tab"
  - "Tutorial overlay applied to TabView (not outer VStack) so it covers all tabs including tab bar"
metrics:
  duration: "~2 min"
  completed: "2026-03-08"
  tasks_completed: 2
  files_modified: 3
---

# Phase 5 Plan 03: Settings Tab, Free Spin Banner, and HomeView Wiring Summary

**One-liner**: SettingsView (Restart Tutorial + Daily Spin status) + FreeSpinBannerView (dismissible sparkles banner) + HomeView wired with tutorial overlay, free spin banner, milestone toast, and scenePhase re-check.

## What Was Built

### Task 1: SettingsView + FreeSpinBannerView (commit 0285d49)

**SettingsView.swift** — 4th (5th in app) tab providing:
- Tutorial section: "Restart Tutorial" button calls `tutorialVM.restart()` and shows its own `TutorialOverlayView` overlay inline
- Daily Spin section: reads `DailyFreeSpinTracker.hasFreeSpinAvailable` to display "Ready" (green) or "Used Today" (secondary)
- About section: version string from `CFBundleShortVersionString`
- Self-contained tutorial restart: `showTutorialOverlay` local state, dismisses via `.onChange(of: tutorialVM.shouldShowTutorial)`

**FreeSpinBannerView.swift** — Dismissible top banner:
- `onDismiss` and `onSpinNow` callbacks for parent control
- Sparkles icon (`.yellow`), "Your free spin is ready!" text, "Spin Now" button (`.borderedProminent`, `.small`), dismiss X button
- `.ultraThinMaterial` background, `cornerRadius(12)`, shadow

### Task 2: HomeView — 5-tab wiring + all overlays (commit 2117cc6)

Added to HomeView.swift:
- `tutorialVM`, `showFreeSpinBanner`, `showMilestoneToast`, `milestoneMessage` state properties
- `DailyFreeSpinTracker` service + `@Environment(\.scenePhase)`
- Settings tab at `.tag(4)` (5th tab, preserving all existing tabs)
- Tutorial overlay on TabView: `TutorialOverlayView` when `tutorialVM.shouldShowTutorial`
- Free spin banner overlay: `FreeSpinBannerView` at `.top` alignment with spring animation
- Milestone toast overlay: green capsule at `.top` with `.padding(.top, 60)`, auto-dismisses after 3s
- `.task` modifier: checks free spin availability + calls `tutorialVM.observeFirstTrade()`
- `.onChange(of: scenePhase)`: re-checks spin availability on `.active`
- `.onReceive(.firstTradeCompleted)`: shows "+100 Bonus Coins! First Trade Complete!" toast for 3s

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed FreeSpinBanner onSpinNow selectedTab index**
- **Found during:** Task 2
- **Issue:** Plan specified `onSpinNow: { selectedTab = 2 }` for "Earn Coins tab", but in the existing 5-tab structure (Home=0, Portfolio=1, History=2, EarnCoins=3, Settings=4) index 2 maps to History — not Earn Coins
- **Fix:** Changed to `selectedTab = 3` to correctly navigate to Earn Coins tab
- **Files modified:** TradeSim/Views/HomeView.swift
- **Commit:** 2117cc6

**2. [Rule 2 - Missing functionality] Added Settings as 5th tab instead of replacing existing structure**
- **Found during:** Task 2
- **Issue:** Plan described current HomeView as having "3-tab TabView (Portfolio, History/Transactions, Earn Coins)" but it actually has 4 tabs (Home, Portfolio, History, Earn Coins). Blindly following the plan's "4th tab = Settings at tag(3)" would either conflict with the existing Earn Coins tag(3) or remove the Home tab.
- **Fix:** Added Settings as a 5th tab at tag(4), preserving all 4 existing tabs
- **Files modified:** TradeSim/Views/HomeView.swift
- **Commit:** 2117cc6

## Self-Check: PASSED

| Item | Status |
|------|--------|
| TradeSim/Views/SettingsView.swift | FOUND |
| TradeSim/Views/FreeSpinBannerView.swift | FOUND |
| TradeSim/Views/HomeView.swift | FOUND |
| Commit 0285d49 (SettingsView + FreeSpinBannerView) | FOUND |
| Commit 2117cc6 (HomeView wiring) | FOUND |
