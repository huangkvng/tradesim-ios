# App Store Metadata — TradeSim

> Copy-paste each field into App Store Connect. Character counts are verified.
> All fields marked [CONFIRM] require human review before submission.

---

## App Name

```
TradeSim - Virtual Trading
```

**Character count**: 26 / 30 ✓

---

## Subtitle

```
Paper Trade Stocks & Crypto
```

**Character count**: 27 / 30 ✓

---

## Description

```
Trade real stocks, crypto, gold, forex, and futures at live market prices — using virtual coins only. No real money, no risk. Start with 1,000 virtual coins, earn more by watching rewarded ads or spinning the daily reward wheel.

TradeSim covers 5 asset classes: Stocks (AAPL, TSLA, MSFT, AMZN, GOOGL), Crypto (BTC, ETH, SOL, BNB, XRP), Gold (XAU/USD), Forex (EUR/USD, GBP/USD, USD/JPY), and Futures (Oil, S&P 500). All prices update live from real market feeds.

FEATURES
• Live price charts with 30-day history
• Buy and sell any of 18 assets
• Portfolio tracker with real-time P&L
• Transaction history with buy/sell filter
• Watchlist for your favourite assets
• Daily spin wheel — earn virtual coins every day
• Rewarded ads — watch an ad to earn extra spins
• Leaderboard — compete with 200+ simulated players
• Hall of Fame — top monthly performers
• Full onboarding tutorial for new traders
• Guest mode — no account required

DAILY REWARD WHEEL ODDS
Spin wheel probability tiers:
• 40% chance = 100 coins
• 35% chance = 250 coins
• 20% chance = 500 coins
• 4% chance = 1,000 coins
• 1% chance = 5,000 coins (jackpot)

One free spin per day. Watch rewarded ads to earn extra spins (up to 3 per day).

COMPLIANCE & DISCLAIMER
For entertainment purposes only — not financial advice. No real money is involved at any point. All trading uses virtual coins earned through the app. TradeSim does not provide investment recommendations. Past simulated performance does not indicate future real-world results.

Age Rating: 12+
Contains simulated gambling mechanics (spin wheel with probability tiers). No real currency is wagered or won at any time.
```

**Character count**: 1,492 / 4,000 ✓
**First 252 characters preview**: "Trade real stocks, crypto, gold, forex, and futures at live market prices — using virtual coins only. No real money, no risk. Start with 1,000 virtual coins, earn more by watching rewarded ads or spinning the daily reward wheel."

[CONFIRM] Verify first 252 characters contain core value proposition ✓

---

## Promotional Text

```
Trade stocks, crypto, gold, forex and futures with virtual coins — no real money, no risk. Watch ads to earn spins. Check today's leaderboard rank!
```

**Character count**: 151 / 170 ✓
**Note**: Promotional text can be updated without submitting a new app version.

---

## Keywords

```
stock,trading,crypto,simulator,investing,game,portfolio,leaderboard,paper trading,virtual
```

**Character count**: 89 / 100 ✓

---

## Age Rating

**Rating**: 12+
**Reason**: Frequent/Intense Simulated Gambling — YES (spin wheel with probability tiers: 40%/35%/20%/4%/1%)
**Note**: No real money is wagered. All prizes are virtual coins within the app.

---

## Primary Category

**Recommended**: Games > Simulation

**Alternative**: Finance > Financial
**Note on category choice**: "Finance" risks stricter App Store review scrutiny regarding gambling classification. "Games > Simulation" better fits the entertainment framing and virtual-coin mechanics. Select "Finance" only if Apple review feedback specifically requests it.

---

## Secondary Category

Entertainment

---

## Support URL

```
[PLACEHOLDER — must be a live URL before submission]
```

Options:
- GitHub repository page (e.g., https://github.com/yourname/TradeSim)
- Simple landing page (GitHub Pages, or any hosting)
- Developer website

[CONFIRM] Replace with a live, accessible URL before submitting to App Store Connect.

---

## Privacy Policy URL

```
[PLACEHOLDER — must be a live URL before submission]
```

**Note**: The privacy policy content was authored in Phase 9. Host it at:
- The same domain as your Support URL, or
- A GitHub Pages page (e.g., https://yourname.github.io/tradesim-privacy)

[CONFIRM] Replace with a live, accessible URL before submitting to App Store Connect.

---

## Version

```
1.0
```

---

## Copyright

```
[CONFIRM — enter your legal name or company name]
```

Example: `© 2026 Your Name`

---

## Pre-Submission Checklist

Complete all items before clicking "Submit for Review" in App Store Connect.

### Assets
- [ ] AppIcon-1024.png dropped into TradeSim/Assets.xcassets/AppIcon.appiconset/ (1024×1024 px, no transparency, no rounded corners)
- [ ] Screenshots taken for 6.9" iPhone 16 Pro Max (1320×2868 px portrait) — all 7 screens: home, portfolio, markets, trading, leaderboard, spin wheel, tutorial
- [ ] Run `./Scripts/take_screenshots.sh` from the TradeSim repo root to capture all 7 screenshots

### URLs
- [ ] Support URL is live and accessible from a browser (not localhost)
- [ ] Privacy Policy URL is live and accessible from a browser (not localhost)

### Build
- [ ] App builds in Release mode without warnings (`Product > Archive` in Xcode)
- [ ] Tested on a physical device (not just Simulator) — verify ads, spin wheel, live prices
- [ ] Instruments profiling completed: cold launch target < 2 seconds (Time Profiler instrument)

### Quality
- [ ] Tutorial tested with 3+ users; completion rate noted (target: >70%)
- [ ] DisclaimerBanner visible on every tab (compliance requirement CMP-01)
- [ ] Odds table visible in Earn Coins tab (compliance requirement CMP-02)
- [ ] PriceStatusBadge present on AssetListView, AssetDetailView, PortfolioView (CMP-03)
- [ ] Privacy Policy link functional in Settings > Privacy & Legal
- [ ] App Store metadata fields filled in App Store Connect (copy from this document)

### Final
- [ ] Support URL and Privacy Policy URL updated from PLACEHOLDER to live URLs in this document
- [ ] Copyright field set to your legal name in App Store Connect
- [ ] Primary category confirmed: Games > Simulation (or Finance if review feedback requires it)
