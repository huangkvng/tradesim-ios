---
status: complete
phase: 01-project-setup-architecture
source: [01-01-SUMMARY.md, 01-02-SUMMARY.md, 01-03-SUMMARY.md]
started: 2026-03-08T05:00:00Z
updated: 2026-03-08T05:00:00Z
---

## Current Test

[testing complete]

## Tests

### 1. App Launch & Navigation Title
expected: App opens to a screen with "TradeSim" as the navigation bar title. No login screen, no splash screen asking for credentials — lands directly on the home screen.
result: pass

### 2. Disclaimer Banner Above Fold
expected: Immediately below the navigation bar (before any scrolling), a gray banner strip displays the disclaimer text. The banner is always visible — scrolling the holdings list does NOT make the banner disappear.
result: pass

### 3. Mock Holdings List
expected: Three rows appear in the list: BTC (crypto), AAPL (stock), XAUUSD (gold). Each row shows the asset symbol (large/headline), asset type label (small/secondary), quantity to 4 decimal places, and a P&L figure. Positive P&L is green, negative P&L is red.
result: pass

### 4. Coin Balance in Toolbar
expected: The navigation bar trailing area shows a coin icon and the number 1000. This represents the starting virtual coin balance.
result: pass

### 5. Guest UUID Stability
expected: Force-quit the app and reopen it. The app goes straight to the home screen again — no login prompt, no "welcome back" onboarding. The session persists silently via a stored UUID (not visible to user, but no re-registration required).
result: pass

## Summary

total: 5
passed: 5
issues: 0
pending: 0
skipped: 0

## Gaps

[none yet]
