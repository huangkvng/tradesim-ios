---
phase: 09-compliance-app-store
plan: 03
subsystem: compliance-ui
tags: [compliance, privacy, settings, disclaimer, cmp-01, cmp-02, cmp-03, app-store]
dependency_graph:
  requires: [09-02, phase-3-plan-05]
  provides: [privacy-policy-ui, disclaimer-all-tabs, app-store-checklist, cached-badge-markets]
  affects: [SettingsView, HomeView, AssetListView]
tech_stack:
  added: [SafariServices, SFSafariViewController, UIViewControllerRepresentable]
  patterns: [SafariView bridge, actor polling for cached state, VStack+TabView layout for persistent banner]
key_files:
  modified:
    - TradeSim/Views/SettingsView.swift
    - TradeSim/Views/HomeView.swift
    - TradeSim/Views/AssetListView.swift
  created:
    - .planning/phases/09-compliance-app-store/APP-STORE-CHECKLIST.md
decisions:
  - SettingsView uses @Environment(ConsentManager.self) to access isPrivacyOptionsRequired — consistent with existing injection pattern from TradeSimApp
  - SafariView UIViewControllerRepresentable defined in SettingsView.swift (not a separate file) — self-contained, only used in Settings
  - DisclaimerBanner moved from homeTab VStack to outer VStack above TabView — CMP-01 requires visibility on ALL tabs, not just Home
  - Privacy Policy URL is placeholder https://example.com/tradesim-privacy — must be updated to live URL before submission
  - AssetListView polls isUsingCachedData and cacheTimestamp in same 1-second loop as prices — no extra Task needed
metrics:
  duration: 8min
  completed_date: 2026-03-14
  tasks_completed: 4
  files_modified: 3
  files_created: 1
---

# Phase 9 Plan 03: Privacy UI + App Store Checklist Summary

SettingsView got a Privacy & Legal section with SFSafariViewController-backed Privacy Policy link and conditional Manage Ad Preferences for GDPR users. DisclaimerBanner moved above the TabView for global visibility. APP-STORE-CHECKLIST.md created. AssetListView CMP-03 badge added.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | Add Privacy Policy and Ad Preferences to SettingsView | d4e3957 | SettingsView.swift |
| 2 | Verify and fix DisclaimerBanner in HomeView | baa38cf | HomeView.swift |
| 3 | Create App Store metadata checklist document | ea52118 | APP-STORE-CHECKLIST.md |
| 4 | Audit CMP-03 — cached data badge in AssetListView | fcb3b14 | AssetListView.swift |

## DisclaimerBanner State

**Was already correct in some respects, but had a placement bug.** The banner text (`AppConstants.disclaimerText`) matched exactly: `"For entertainment only — not financial advice. No real money involved."` — and the banner was non-dismissible with no @AppStorage hide mechanism.

**The issue:** DisclaimerBanner was inside the `homeTab` computed property (inside the Home tab's NavigationStack VStack), making it only visible on the Home tab. The plan requires it visible on ALL tabs ("strip above TabView, not inside individual tabs").

**Fix applied:** Restructured HomeView.body to wrap the TabView in an outer `VStack(spacing: 0)` with `DisclaimerBanner()` placed above the TabView. Removed the now-redundant DisclaimerBanner from `homeTab`. Updated the doc comment.

## Privacy Policy URL Placeholder

Placeholder URL used: `https://example.com/tradesim-privacy`

This URL must be replaced with a live, publicly accessible Privacy Policy page before App Store submission. The Privacy Policy must cover: local UUID storage, AdMob data collection, GDPR/CCPA user rights, and local-only data storage (no server).

## App Store Checklist — Key Items to Complete Before Submission

1. **Privacy Policy URL** — host and update placeholder in `SettingsView.swift` line 84
2. **GADApplicationIdentifier** — replace test AdMob App ID with production ID
3. **Ad unit IDs** — switch from test IDs (DEBUG) to production IDs (RELEASE) in xcconfig
4. **PrivacyInfo.xcprivacy** — verify it is added to app target in Xcode (Target > Build Phases)
5. **Age rating** — fill questionnaire in App Store Connect: 13+, Infrequent Simulated Gambling = YES
6. **Long description odds** — copy odds block (40/35/20/4/1%) into App Store description
7. **Screenshots** — must show disclaimer banner strip above tab bar

## CMP-03 Audit Results

| Check | Status | Notes |
|-------|--------|-------|
| MarketDataService.isUsingCachedData exists | PASS | Set true on URLSession error, false on success |
| MarketDataService.cacheTimestamp exists | PASS | Used by PriceStatusBadge for "from [time]" display |
| PriceStatusBadge component exists | PASS | Phase 3-05 implementation, confirmed working |
| PriceStatusBadge in PortfolioView | PASS | Phase 3-05, above holdings list |
| PriceStatusBadge in AssetListView | FIXED | Added in this plan — polls cached state every 1s |
| PriceHistoryService fallback on error | PASS | All catch blocks return generateMockHistory() |
| No crash on network failure | PASS | MarketDataService uses cached prices, not throw |

## SafariView / UIKit Bridging Notes

- `SafariView: UIViewControllerRepresentable` wraps `SFSafariViewController` — standard UIKit bridge pattern
- No issues encountered — the representable is minimal (makeUIViewController + updateUIViewController)
- `.ignoresSafeArea()` on the sheet ensures the Safari chrome extends to screen edges as expected

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] DisclaimerBanner only visible on Home tab, not all tabs**
- **Found during:** Task 2 audit
- **Issue:** DisclaimerBanner was inside `homeTab` computed property — only visible when the Home tab was selected. The done criteria and manual verification instructions both require visibility "on Portfolio, Markets, History, and all other tabs."
- **Fix:** Moved DisclaimerBanner to outer VStack above the TabView in HomeView.body. Removed duplicate from homeTab.
- **Files modified:** TradeSim/Views/HomeView.swift
- **Commit:** baa38cf

## Self-Check: PASSED

Files verified:
- /Users/huangkang/TradeSim/TradeSim/Views/SettingsView.swift — exists, contains SafariView, showPrivacyPolicy, Privacy & Legal section
- /Users/huangkang/TradeSim/TradeSim/Views/HomeView.swift — exists, DisclaimerBanner above TabView in VStack
- /Users/huangkang/TradeSim/TradeSim/Views/AssetListView.swift — exists, isUsingCachedData + PriceStatusBadge
- /Users/huangkang/.planning/phases/09-compliance-app-store/APP-STORE-CHECKLIST.md — exists, 10 checklist items

Commits verified:
- d4e3957 feat(09-03): add Privacy & Legal section to SettingsView
- baa38cf feat(09-03): move DisclaimerBanner above TabView in HomeView (CMP-01)
- ea52118 feat(09-03): create App Store submission checklist
- fcb3b14 feat(09-03): add CMP-03 cached data badge to AssetListView
