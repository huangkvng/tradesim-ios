# TradeSim — App Store Submission Checklist

Last updated: 2026-03-14
Status: In progress (pre-submission)

---

## 1. App Category

**Recommended:** Games > Simulation

Alternative: Finance > Personal Finance (check App Store Connect — the final category affects discoverability and review team assignment).

Note: "Games > Simulation" is preferred because the spin wheel mechanic is the primary acquisition hook and the app is virtual-only. Finance may trigger stricter regulatory review.

---

## 2. Age Rating

**Rating: 13+**

Questionnaire answers (App Store Connect > Age Rating):

| Question | Answer | Reason |
|----------|--------|--------|
| Infrequent/Mild Simulated Gambling | YES | Daily free spin with coin rewards; no real money |
| Unrestricted Web Access | NO | SFSafariViewController opens only the Privacy Policy URL |
| In-App Purchases | NO | Virtual coin system only; no real-money transactions |
| User-Generated Content | NO | Local-only data, no user accounts, no social features |
| Medical/Treatment Info | NO | Not applicable |

**Critical:** Selecting "Infrequent/Mild Simulated Gambling = YES" drives the 13+ rating. This is correct and required — the spin wheel odds must also be disclosed in the App Store description.

---

## 3. Privacy Policy

**URL:** [PLACEHOLDER — must be live before submission]

Placeholder used in app: `https://example.com/tradesim-privacy`

The Privacy Policy must cover all of the following before submission:

- **Local UUID**: A random guest ID is stored in UserDefaults to identify the session. No name, email, or personal data collected.
- **AdMob data collection**: Google Mobile Ads SDK may collect device identifiers (IDFA) for ad targeting. Google's own Privacy Policy applies to data collected by AdMob.
- **GDPR rights**: EU/EEA users can withdraw consent and manage ad preferences via Settings > Privacy & Legal > Manage Ad Preferences.
- **CCPA rights**: California users can opt out of sale of personal information (via AdMob consent).
- **No account or server**: All user data (portfolio, coin balance, leaderboard) is stored locally on device only. No server receives user data.
- **Data deletion**: Deleting the app removes all local data. No server-side deletion request needed.

Recommended hosting: GitHub Pages (free), Notion public page, or a simple static HTML page on any host.

---

## 4. App Store Descriptions

### Short Description (30 characters max — used for search subtitles)

**Draft:** "Stock sim — no real money"

Must include a phrase that communicates virtual/entertainment nature.

### Long Description

Must include:
1. A statement that this is entertainment only and no real money is involved.
2. The spin wheel odds (required for simulated gambling disclosure).

**Required odds disclosure block (copy verbatim into long description):**

```
Spin Wheel Odds:
• 100 coins — 40% chance
• 250 coins — 35% chance
• 500 coins — 20% chance
• 1,000 coins — 4% chance
• 5,000 coins (Jackpot) — 1% chance

TradeSim uses virtual coins only. No real money is wagered or won.
```

**Draft long description excerpt:**

> TradeSim lets you trade real stocks, crypto, gold, forex, and futures using virtual coins — not real money. Practice trading Apple, Bitcoin, gold, and more without any financial risk.
>
> Earn virtual coins by watching rewarded video ads or spinning the daily wheel. Use your coins to buy and sell real market-priced assets. Track your portfolio performance and compete on the local leaderboard.
>
> For entertainment only — not financial advice. No real money involved.
>
> Spin Wheel Odds:
> • 100 coins — 40% chance
> • 250 coins — 35% chance
> • 500 coins — 20% chance
> • 1,000 coins — 4% chance
> • 5,000 coins (Jackpot) — 1% chance

---

## 5. App Review Notes

Add these notes in App Store Connect > App Review Information:

```
This app uses virtual coins only — no real money, no in-app purchases.
Coins are earned by watching rewarded video ads (Google AdMob) or spinning the daily wheel.

Rewarded ads use Google AdMob test unit IDs in debug builds.
Production ad unit IDs are configured via xcconfig (not hardcoded in source).

Guest mode — no login required. All data is stored locally on-device only.
No server connection is made for user data.

The spin wheel displays odds in-app (OddsTableView accessible from the Earn Coins tab).
Odds are also listed in the App Store description.

UMP (User Messaging Platform) consent is collected at first launch (after onboarding) for GDPR/CCPA compliance.
EU users can revisit consent preferences via Settings > Privacy & Legal > Manage Ad Preferences.
```

---

## 6. Content Rights

- All market prices displayed are live or cached data from Alpha Vantage and CoinGecko APIs, used for simulation purposes only.
- The disclaimer "For entertainment only — not financial advice. No real money involved." is permanently visible above the tab bar in the app.
- No content from third parties requiring licensing is used (no logos, trademarks, or copyrighted imagery).

---

## 7. AdMob Compliance Checklist

| Item | Status | Notes |
|------|--------|-------|
| UMP SDK integrated | Done (09-01) | UserMessagingPlatform SPM package |
| GDPR/CCPA consent before ads serve | Done (09-02) | ConsentManager gates GADMobileAds.start() |
| ATT prompt via UMP (not separate ATT framework) | Done (09-01) | Prevents double prompt |
| PrivacyInfo.xcprivacy with NSPrivacyTracking=true | Done (09-01) | IDFA tracking declared |
| NSUserTrackingUsageDescription in Info.plist | Done (09-01) | ATT usage string present |
| Production App ID in GADApplicationIdentifier | Pending | Replace test ID before submission |
| Production ad unit IDs | Pending | Switch DEBUG/RELEASE xcconfig values |

---

## 8. Pre-Submission Checklist

Complete all items before submitting to App Review:

- [ ] Privacy Policy URL live and publicly accessible (replace placeholder in SettingsView.swift)
- [ ] GADApplicationIdentifier in Info.plist set to real AdMob App ID (not ca-app-pub-3940256099942544~1458002511 test ID)
- [ ] Ad unit IDs in AppConstants.swift / xcconfig switched from test to production
- [ ] PrivacyInfo.xcprivacy added to the TradeSim app target in Xcode (verify in Target > Build Phases > Copy Bundle Resources)
- [ ] NSUserTrackingUsageDescription in Info.plist verified present with meaningful text
- [ ] DisclaimerBanner visible and non-dismissible above tab bar (verified in 09-03 — done)
- [ ] OddsTableView accessible from EarnCoinsView (tap "View Odds" — implemented in Phase 4)
- [ ] Spin wheel odds listed in App Store long description text (copy block from Section 4 above)
- [ ] Age rating questionnaire filled in App Store Connect (13+, Infrequent Simulated Gambling = YES)
- [ ] App screenshots show disclaimer banner visible above the tab bar
- [ ] App Store review notes filled in with test credentials / notes from Section 5 above
- [ ] Test build on physical device (not just Simulator) before submission
- [ ] Validate app archive in Xcode Organizer (no bitcode/signing warnings)

---

## 9. Screenshots Requirements

Screenshots must show:
1. The disclaimer banner strip at the top (above tab bar) — validates CMP-01 for reviewers
2. The spin wheel with odds visible (or OddsTableView)
3. The Portfolio view with live prices
4. The Markets view with 18 assets
5. Settings > Privacy & Legal section (shows Privacy Policy link)

Required sizes: 6.9" (iPhone 16 Pro Max), 6.5" (iPhone 15 Plus), 5.5" (iPhone 8 Plus).
iPad screenshots optional for v1 (TradeSim targets iPhone).

---

## 10. Known Remaining Work Before Submission

| Item | Phase | Notes |
|------|-------|-------|
| Privacy Policy URL | Post-09 | Host and update placeholder URL in SettingsView |
| Production AdMob IDs | Post-09 | Apply for real ad unit IDs in AdMob console |
| PrivacyInfo.xcprivacy target membership | Post-09 | Verify file is added to app target in Xcode |
| Phase 10 launch polish | Phase 10 | Final UX review, crash testing, performance |
