# Phase 4: Monetization Loop - Research

**Researched:** 2026-03-06**Domain:** AdMob Rewarded Ads + SwiftUI Spin Wheel + Probability Engine + Daily Cap**Confidence:** HIGH (AdMob API verified via official docs; SwiftUI animation patterns verified via Apple docs + official Google SwiftUI case study)

## Phase Requirements

ID

Description

Research Support

ADS-01

User watches rewarded ad to earn 1 spin ticket (max 10 ads/day)

RewardedAd.load() + userDidEarnRewardHandler pattern; AdViewControllerRepresentable for SwiftUI presentation

ADS-02

Spin wheel with probability tiers: 40%→100, 35%→250, 20%→500, 4%→1000, 1%→5000

Weighted cumulative probability engine (0.0–1.0 Double.random); rotationEffect + spring animation

ADS-03

Odds table visible in-app (help/info section) — App Store compliance

Apple guideline 3.1.1 requires odds disclosure before/at point of use; simple List or Table view sufficient

ADS-04

Daily ad limit 10/day, resets at midnight

UserDefaults with date key: store date string of last reset + daily count; Calendar.isDateInToday check

ONB-01

New users receive 1 free spin immediately on first app launch (no ad required)

UserDefaults bool flag "hasReceivedFirstFreeSpin"; award in onFirstLaunch() path via SpinService

---

## Summary

Phase 4 introduces three interlocking systems: AdMob rewarded ad loading/presentation, a probability-weighted spin wheel with SwiftUI animation, and a daily-cap/free-spin tracking layer backed by UserDefaults. All three must be independently testable — the spin wheel must work without a real ad, and the ad system must work without triggering a real spin.

The Google Mobile Ads SDK v12.x (released February 2025) made a breaking rename: all `GAD`-prefixed types are now unprefixed in Swift (`GADRewardedAd` → `RewardedAd`, `GADMobileAds` → `MobileAds`). Code examples in the wild using the old prefix will not compile with SDK 12+. The SDK is available via Swift Package Manager at the official Google repo — this is the only third-party SPM dependency for the entire app (per architecture constraints). The official Google SwiftUI case study (2022, still current as of SDK 12) provides the canonical pattern for presenting full-screen ads from SwiftUI: use a zero-frame `UIViewControllerRepresentable` attached via `.background {}` to give the ad a real UIViewController to present from.

The spin wheel animation is built with native SwiftUI: `.rotationEffect()` driven by a `Double` degrees state variable, animated with `.animation(.easeOut(duration:))` or a spring curve. The probability engine is a simple cumulative threshold lookup (no external library). The final landing segment is determined by the probability engine first, then the rotation angle is calculated backward from the target segment — not the other way around.

App Store compliance for odds disclosure is required by guideline 3.1.1 (randomized virtual items must disclose odds prior to purchase/use). Since spins are earned (not purchased with real money), this is a lower-risk category than IAP loot boxes, but disclosing odds in a visible info sheet is the correct approach and matches project design intent.

**Primary recommendation:** Build a `SpinService` (business logic, no UI) that owns the probability engine, daily ad count tracking, free spin tracking, and coin award logic. Build `RewardedAdService` separately. The `SpinWheelViewModel` orchestrates both. This separation means the spin wheel is testable without AdMob and AdMob integration is testable without animation.

---

## Standard Stack

### Core

Library

Version

Purpose

Why Standard

GoogleMobileAds (via SPM)

12.x (12.12.0 current as of Mar 2026)

Rewarded ad loading, presentation, reward callbacks

Only allowed third-party dep; project constraint; AdMob is industry standard

SwiftUI

iOS 17+

Spin wheel UI, rotation animation, celebration overlay

Project framework choice; rotationEffect is native

AVFAudio (AudioToolbox)

Built-in

Short coin/win sound effect on spin result

System-level; no app size penalty; AudioServicesPlaySystemSound for simple sounds

UserDefaults

Built-in

Daily ad count + last-reset date + free spin tracking

Sufficient for lightweight counters; survives app restart; @AppStorage reactive in SwiftUI

SwiftData (existing)

iOS 17+

SpinRecord persistence (already in Phase 1 schema)

Phase 1 already defined SpinRecord @Model; use it

### Supporting

Library

Version

Purpose

When to Use

Foundation (Calendar)

Built-in

midnight reset check via `Calendar.current.isDateInToday`

Daily reset logic; avoids manual date arithmetic

UIKit (UIViewController)

Built-in

Bridge layer for AdMob presentation in SwiftUI

Required by AdMob's `present(fromRootViewController:)`

### Alternatives Considered

Instead of

Could Use

Tradeoff

AudioToolbox SystemSoundID

AVAudioPlayer

SystemSoundID is simpler for short one-shot effects (<30s); AVAudioPlayer needed if looping or custom volume control required

Custom Canvas spin wheel

Image-based wheel (UIImage rotated)

Custom Canvas gives full control over segment probabilities mapped to visual arcs; image wheel is easier but harder to make probability-accurate

UserDefaults for daily tracking

SpinRecord @Query count

SpinRecord query can compute today's count but requires ModelContext; UserDefaults is simpler and doesn't require SwiftData context in service layer

**Installation (SPM):**

In Xcode: File > Add Package DependenciesURL: `https://github.com/googleads/swift-package-manager-google-mobile-ads.git`Target: TradeSim app target only (not test targets)

---

## Architecture Patterns

### Recommended Project Structure (Phase 4 additions)

```
TradeSim/├── Services/│   ├── RewardedAdService.swift      # AdMob load/present lifecycle; delegate conformance│   ├── SpinService.swift            # Probability engine, daily cap, free spin, coin award│   └── SoundService.swift          # AudioServicesPlaySystemSound wrapper├── ViewModels/│   └── SpinWheelViewModel.swift    # Orchestrates SpinService + RewardedAdService; @Observable├── Views/│   ├── SpinWheelView.swift         # Animated wheel + Watch Ad button + celebration overlay│   ├── OddsTableView.swift         # Help/info sheet listing exact percentages│   └── Components/│       ├── AdViewControllerRepresentable.swift  # UIViewControllerRepresentable bridge│       └── CelebrationOverlay.swift             # Coins animation + balance update display└── App/    └── AppConstants.swift          # Add: adUnitID, maxDailyAds = 10, spinTiers array
```

### Pattern 1: AdMob SDK Initialization (SDK v12)

**What:** Initialize MobileAds at app launch, before any ads are loaded. SDK v12 renamed `GADMobileAds` to `MobileAds`.**When to use:** In `TradeSimApp.swift` `init()` or `.onAppear` of root view.

```swift
// Source: https://developers.google.com/admob/ios/quick-start// SDK v12 naming: MobileAds (not GADMobileAds)import GoogleMobileAds@mainstruct TradeSimApp: App {    init() {        MobileAds.shared.start()    }    // ...}
```

Info.plist required keys:

```xml
<key>GADApplicationIdentifier</key><string>ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX</string>
```

### Pattern 2: RewardedAdService — Load and Present

**What:** Service class that loads a `RewardedAd`, holds a reference, and presents it from a UIViewController.**When to use:** Called by `SpinWheelViewModel` when user taps "Watch Ad".

```swift
// Source: https://developers.google.com/admob/ios/rewarded (SDK v12 naming)// and https://ads-developers.googleblog.com/2022/11/swiftui-case-study-presenting-from-view.htmlimport GoogleMobileAdsimport UIKit// SDK v12: RewardedAd (not GADRewardedAd), Request (not GADRequest)@MainActorclass RewardedAdService: NSObject, FullScreenContentDelegate {    private var rewardedAd: RewardedAd?    var onRewardEarned: (() -> Void)?    var onAdDismissed: (() -> Void)?    // Test unit ID for development    // Production: replace with real ad unit ID from AdMob console    private let adUnitID = "ca-app-pub-3940256099942544/1712485313"    func loadAd() async {        do {            rewardedAd = try await RewardedAd.load(                with: adUnitID,                request: Request()            )            rewardedAd?.fullScreenContentDelegate = self        } catch {            print("Rewarded ad failed to load: (error.localizedDescription)")        }    }    var isAdReady: Bool { rewardedAd != nil }    func presentAd(from viewController: UIViewController) {        guard let ad = rewardedAd else { return }        ad.present(fromRootViewController: viewController) { [weak self] in            // userDidEarnRewardHandler — called when user completes the ad            self?.onRewardEarned?()        }    }    // MARK: - FullScreenContentDelegate (SDK v12: not GADFullScreenContentDelegate)    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {        rewardedAd = nil  // Must nil out after dismiss        onAdDismissed?()        // Preload next ad immediately        Task { await loadAd() }    }    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {        rewardedAd = nil        onAdDismissed?()    }}
```

### Pattern 3: UIViewControllerRepresentable Bridge for SwiftUI

**What:** Zero-frame UIViewController embedded in SwiftUI view hierarchy to satisfy AdMob's presentation requirement.**When to use:** Attach to `SpinWheelView` via `.background {}`. Pass its `viewController` to `RewardedAdService.presentAd(from:)`.

```swift
// Source: https://ads-developers.googleblog.com/2022/11/swiftui-case-study-presenting-from-view.htmlimport SwiftUIimport UIKitstruct AdViewControllerRepresentable: UIViewControllerRepresentable {    let viewController = UIViewController()    func makeUIViewController(context: Context) -> UIViewController {        return viewController    }    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}}// In SpinWheelView:struct SpinWheelView: View {    private let adVC = AdViewControllerRepresentable()    @State private var viewModel = SpinWheelViewModel()    var body: some View {        VStack {            // spin wheel content        }        .background {            adVC.frame(width: .zero, height: .zero)  // zero-frame; invisible but in hierarchy        }        .onTapGesture {            // viewModel.watchAd(from: adVC.viewController)        }    }}
```

### Pattern 4: Probability Engine (Weighted Random)

**What:** Cumulative threshold algorithm for probability-tiered spin outcomes. Determine result FIRST via probability, then animate to that segment.**When to use:** In `SpinService.spin()` before calculating rotation angle.

```swift
// Source: Standard algorithm — verified against Swift stdlib Double.random docsstruct SpinTier {    let coinsAwarded: Int    let probability: Double  // 0.0 to 1.0    let label: String}// AppConstants.spinTiers — probabilities must sum to exactly 1.0static let spinTiers: [SpinTier] = [    SpinTier(coinsAwarded: 100,   probability: 0.40, label: "Common"),    SpinTier(coinsAwarded: 250,   probability: 0.35, label: "Uncommon"),    SpinTier(coinsAwarded: 500,   probability: 0.20, label: "Rare"),    SpinTier(coinsAwarded: 1000,  probability: 0.04, label: "Epic"),    SpinTier(coinsAwarded: 5000,  probability: 0.01, label: "Jackpot"),]// Probability engine — cumulative threshold lookupfunc selectTier(from tiers: [SpinTier]) -> SpinTier {    let roll = Double.random(in: 0..<1.0)    var cumulative = 0.0    for tier in tiers {        cumulative += tier.probability        if roll < cumulative {            return tier        }    }    return tiers.last!  // Fallback; unreachable if probabilities sum to 1.0}
```

Verify probabilities sum to 1.0 at app start with `assert(tiers.map(.probability).reduce(0, +) == 1.0)`.

### Pattern 5: Spin Wheel Animation

**What:** SwiftUI `rotationEffect` with `easeOut` animation. Rotation target is computed from winning segment index.**When to use:** In `SpinWheelView` when spin is triggered.

```swift
// Source: Apple Developer Documentation — rotationEffect// https://developer.apple.com/documentation/swiftui/view/rotationeffect(_:anchor:)@State private var rotationDegrees: Double = 0@State private var isSpinning: Bool = falsefunc spin(winningTierIndex: Int, totalTiers: Int) {    guard !isSpinning else { return }    isSpinning = true    // Degrees per segment    let segmentDegrees = 360.0 / Double(totalTiers)    // Calculate angle where pointer (at 0°/top) lands on winning segment center    // Segments are laid out clockwise; segment 0 starts at top    let targetSegmentCenter = segmentDegrees * Double(winningTierIndex) + segmentDegrees / 2.0    // Add multiple full rotations for visual effect (3-5 full spins + landing angle)    let fullSpins = Double(Int.random(in: 3...5)) * 360.0    let finalAngle = rotationDegrees + fullSpins + (360.0 - targetSegmentCenter)    withAnimation(.easeOut(duration: 3.5)) {        rotationDegrees = finalAngle    }    // After animation completes, award coins and trigger celebration    DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {        isSpinning = false        // trigger celebration overlay    }}
```

Note: For iOS 17+, prefer using `.animation(_:value:)` with a binding instead of `withAnimation` for more precise control. The `DispatchQueue.asyncAfter` approach is acceptable for this use case.

### Pattern 6: Daily Ad Count Tracking (ADS-04)

**What:** Store ad count and last-reset date in UserDefaults. Reset count if stored date is not today.**When to use:** In `SpinService.canWatchAd()` and `SpinService.recordAdWatched()`.

```swift
// Source: Apple Developer Documentation — UserDefaults, Calendar// https://developer.apple.com/documentation/foundation/userdefaultsclass SpinService {    private let defaults = UserDefaults.standard    private let adCountKey = "tradesim.dailyAdCount"    private let adDateKey = "tradesim.dailyAdDate"    private let freeSpinKey = "tradesim.hasReceivedFirstFreeSpin"    static let maxDailyAds = 10  // AppConstants.maxDailyAds    // Returns current ad count, resetting if it's a new day    var todayAdCount: Int {        let stored = defaults.string(forKey: adDateKey) ?? ""        let todayStr = Self.dateString(for: Date())        if stored != todayStr {            // New day — reset count            defaults.set(0, forKey: adCountKey)            defaults.set(todayStr, forKey: adDateKey)        }        return defaults.integer(forKey: adCountKey)    }    var canWatchAd: Bool { todayAdCount < SpinService.maxDailyAds }    func recordAdWatched() {        _ = todayAdCount  // trigger reset check        defaults.set(defaults.integer(forKey: adCountKey) + 1, forKey: adCountKey)    }    // MARK: - Free First Spin (ONB-01)    var hasReceivedFirstFreeSpin: Bool {        defaults.bool(forKey: freeSpinKey)    }    func markFirstFreeSpinUsed() {        defaults.set(true, forKey: freeSpinKey)    }    // MARK: - Helpers    private static func dateString(for date: Date) -> String {        let fmt = DateFormatter()        fmt.dateFormat = "yyyy-MM-dd"        return fmt.string(from: date)    }}
```

Note: Using `Calendar.current.isDateInToday` is equivalent but the date string comparison is more explicit and easier to debug. Both are valid.

### Pattern 7: Sound Effect on Win

**What:** Short coin-award sound using AudioToolbox. No bundled audio file needed for system sounds.**When to use:** In `CelebrationOverlay` or triggered from `SpinWheelViewModel` after coins are awarded.

```swift
// Source: Apple Developer Documentation — AudioToolboximport AudioToolboxfunc playCoinSound() {    // System sound 1057 = camera shutter; 1016 = tweet; 1025 = new mail    // For a "coin" feel, use custom bundled .wav or system sound    // System sound IDs: https://github.com/TUNER88/iOSSystemSoundsLibrary    AudioServicesPlaySystemSound(1057)}// Or with a bundled sound file (preferred for custom coin sound):import AVFAudioclass SoundService {    private var player: AVAudioPlayer?    func playCoinWin() {        guard let url = Bundle.main.url(forResource: "coin_win", withExtension: "wav") else { return }        player = try? AVAudioPlayer(contentsOf: url)        player?.play()    }}
```

### Anti-Patterns to Avoid

-   **Getting root view controller from UIApplication.shared.windows:** Deprecated in iOS 15+; nullability risk; use `AdViewControllerRepresentable` pattern instead.
-   **Awarding coins before `userDidEarnRewardHandler` fires:** The handler only fires after the user watches the full ad. Never award coins on ad dismiss — `adDidDismissFullScreenContent` is called whether or not the user watched to completion.
-   **Calling `present()` before `isAdReady`:** Always check `rewardedAd != nil` before presenting. If ad isn't loaded, show "Ad not available" state.
-   **Determining spin result from final rotation angle:** Calculate the winning tier first via probability engine, then compute the angle. The reverse (random spin → read segment) creates floating-point mapping errors.
-   **Using `GAD`-prefixed types with SDK v12:** SDK v12 (released Feb 2025) removed the `GAD` prefix. `GADRewardedAd` is now `RewardedAd`. Using old names causes compile errors.
-   **Storing daily count without a date:** If you only store the count (not the date it was created), it never resets. Always pair the count with the date string.

---

## Don't Hand-Roll

Problem

Don't Build

Use Instead

Why

Ad network integration

Custom ad fetching/display

GoogleMobileAds SDK

Fill rates, ad expiry, GDPR consent, impression tracking, server-side verification all handled

Weighted random selection

Custom RNG with retry loops

Cumulative threshold + Double.random(in: 0..<1.0)

One-liner after tiers array; retry loops create infinite loops if probabilities are wrong

Sound playback

Custom audio pipeline

AudioToolbox / AVAudioPlayer

System handles audio session conflicts (phone calls, media playback); AVAudioPlayer manages buffer lifecycle

Daily midnight reset

Cron job / Timer

Date string comparison in UserDefaults

No background timer needed; check at access time; simpler and more reliable

**Key insight:** The probability engine is genuinely simple — the complexity is in wiring it correctly to the animation. Don't build a complex animation state machine when `withAnimation + rotationEffect` with a pre-computed angle handles it cleanly.

---

## Common Pitfalls

### Pitfall 1: SDK v12 Naming — GAD Prefix Removed

**What goes wrong:** Code using `GADRewardedAd`, `GADMobileAds`, `GADRequest`, `GADFullScreenContentDelegate` fails to compile with SDK v12+.**Why it happens:** Version 12.0.0 (February 2025) removed the `GAD`/`GAM`/`GADM` prefixes from all Swift type names per Apple's Swift API design guidelines. The SPM package still resolves correctly, but the types have new names.**How to avoid:** Use unprefixed names throughout: `RewardedAd`, `MobileAds`, `Request`, `FullScreenContentDelegate`, `FullScreenPresentingAd`.**Warning signs:** Compile error "Use of undeclared type 'GADRewardedAd'" even though the package is correctly added.

Source: [https://ads-developers.googleblog.com/2025/02/announcing-ios-google-mobile-ads-sdk.html](https://ads-developers.googleblog.com/2025/02/announcing-ios-google-mobile-ads-sdk.html)

### Pitfall 2: Coins Awarded on Ad Dismiss (Not on Reward Callback)

**What goes wrong:** User sees "reward earned" even if they skipped the ad (if your app closes the ad early via a custom dismiss button).**Why it happens:** `adDidDismissFullScreenContent` fires for all dismissals, including user skip before completion. `userDidEarnRewardHandler` only fires when the ad qualifies for reward.**How to avoid:** Award coins exclusively in `userDidEarnRewardHandler` (the closure passed to `present(fromRootViewController:userDidEarnRewardHandler:)`). Never in `adDidDismissFullScreenContent`.**Warning signs:** Users report getting coins without watching full ads.

### Pitfall 3: Ad Preloading Timing

**What goes wrong:** User taps "Watch Ad" → 3-5 second delay while ad loads → user thinks button is broken.**Why it happens:** Ads are not preloaded; loading starts only when the button is tapped.**How to avoid:** Preload the next ad in `adDidDismissFullScreenContent`. On app launch, call `RewardedAdService.loadAd()` proactively so the first ad is ready immediately. Show a disabled button state ("Loading ad...") while `isAdReady == false`.**Warning signs:** Users wait more than 2 seconds after tapping "Watch Ad".

### Pitfall 4: Spin Wheel Angle Mapping Off by One Segment

**What goes wrong:** Wheel stops visually on a 500-coin segment but the probability engine selected 1,000 coins.**Why it happens:** Segment angle math assumes 0° is at the top (12 o'clock), but SwiftUI's `rotationEffect` default anchor is center with 0° at 3 o'clock (east). Or segment index ordering doesn't match visual segment layout.**How to avoid:** Draw segments with an explicit starting angle offset (use `Canvas` with `Path` and start each arc at a known angle relative to 12 o'clock). Test each tier by forcing `selectTier` to return it and verifying the wheel stops on the correct visual segment.**Warning signs:** Occasional mismatch between displayed prize and awarded coins.

### Pitfall 5: Daily Reset Not Thread-Safe

**What goes wrong:** App reads `todayAdCount`, another path writes it; race condition corrupts the count.**Why it happens:** UserDefaults reads/writes are not atomic for read-modify-write sequences.**How to avoid:** All UserDefaults mutations for the daily cap go through a single `@MainActor` service class. Never update the count from background threads.**Warning signs:** Daily ad count exceeds 10, or count resets unexpectedly mid-day.

### Pitfall 6: GADApplicationIdentifier Missing or Wrong in Info.plist

**What goes wrong:** App crashes at launch with "GADApplicationIdentifier must be added to Info.plist" or ads fail silently.**Why it happens:** SDK v12 strictly requires `GADApplicationIdentifier` in Info.plist before `MobileAds.shared.start()` is called.**How to avoid:** Use test App ID `ca-app-pub-3940256099942544~1458002511` during development. Replace with production App ID before release. Verify Info.plist is in the correct target.**Warning signs:** Console: "GADApplicationIdentifier must be added to Info.plist" or EXC_BAD_ACCESS at SDK start.

### Pitfall 7: Spin Wheel Animation Completes but Celebration Not Triggered

**What goes wrong:** Wheel stops spinning but coin overlay never appears; state updates missed.**Why it happens:** `DispatchQueue.main.asyncAfter` delay doesn't precisely match `withAnimation` duration, or animation is cancelled early.**How to avoid:** In iOS 17+, use `withAnimation(.easeOut(duration: 3.5), completionCriteria: .removed)` which has a completion handler, eliminating timing guesswork. On iOS 16 (not targeted here), DispatchQueue delay is the fallback.**Warning signs:** Animation completes but celebration UI doesn't appear.

### Pitfall 8: AdMob Consent Flow (GDPR/CCPA) Not Integrated

**What goes wrong:** App runs ads without user consent in EU/EEA — violates GDPR; potential App Store rejection.**Why it happens:** AdMob alone does not enforce consent; developer must integrate the User Messaging Platform (UMP) SDK.**How to avoid:** Phase 9 owns AdMob consent (CMP-02). In Phase 4, use test ads only and add a TODO comment noting UMP integration is required before release. Do NOT ship Phase 4 to production without Phase 9.**Warning signs:** Production ads in EU regions without consent dialog.

---

## Code Examples

Verified patterns from official sources:

### Complete SpinService Skeleton

```swift
// SpinService.swift — business logic only, no UIimport Foundationimport SwiftData@MainActorclass SpinService {    private let defaults = UserDefaults.standard    private let context: ModelContext    init(context: ModelContext) { self.context = context }    // MARK: - Probability Engine    func spinResult() -> SpinTier {        return selectTier(from: AppConstants.spinTiers)    }    private func selectTier(from tiers: [SpinTier]) -> SpinTier {        let roll = Double.random(in: 0..<1.0)        var cumulative = 0.0        for tier in tiers {            cumulative += tier.probability            if roll < cumulative { return tier }        }        return tiers.last!    }    // MARK: - Daily Ad Cap    var todayAdCount: Int {        let stored = defaults.string(forKey: "tradesim.dailyAdDate") ?? ""        let today = Self.todayString()        if stored != today {            defaults.set(0, forKey: "tradesim.dailyAdCount")            defaults.set(today, forKey: "tradesim.dailyAdDate")        }        return defaults.integer(forKey: "tradesim.dailyAdCount")    }    var canWatchAd: Bool { todayAdCount < AppConstants.maxDailyAds }    func recordAdWatched() {        _ = todayAdCount  // ensure reset check runs        defaults.set(defaults.integer(forKey: "tradesim.dailyAdCount") + 1,                     forKey: "tradesim.dailyAdCount")    }    // MARK: - Coin Award + SpinRecord    func awardCoins(to user: User, amount: Int) throws {        user.coinBalance += Double(amount)        let record = SpinRecord(coinsAwarded: Double(amount), source: "rewarded_ad")        context.insert(record)        try context.save()    }    // MARK: - First Free Spin (ONB-01)    var shouldAwardFirstFreeSpin: Bool {        !defaults.bool(forKey: "tradesim.hasReceivedFirstFreeSpin")    }    func markFirstFreeSpinUsed() {        defaults.set(true, forKey: "tradesim.hasReceivedFirstFreeSpin")    }    // MARK: - Helpers    private static func todayString() -> String {        let f = DateFormatter()        f.dateFormat = "yyyy-MM-dd"        return f.string(from: Date())    }}
```

### Odds Table View (ADS-03)

```swift
// OddsTableView.swift — displayed in help/info sectionimport SwiftUIstruct OddsTableView: View {    var body: some View {        List {            Section("Spin Wheel Odds") {                ForEach(AppConstants.spinTiers, id: .coinsAwarded) { tier in                    HStack {                        Text(tier.label)                        Spacer()                        Text("(tier.coinsAwarded) coins")                            .foregroundStyle(.secondary)                        Text("((Int(tier.probability * 100))%)")                            .foregroundStyle(.tertiary)                            .monospacedDigit()                    }                }            }            Section {                Text("Odds are fixed and do not change based on previous results.")                    .font(.caption)                    .foregroundStyle(.secondary)            }        }        .navigationTitle("How It Works")    }}
```

### withAnimation Completion (iOS 17+)

```swift
// Source: Apple WWDC 2023 — SwiftUI animation completion callbacks// Available iOS 17+withAnimation(.easeOut(duration: 3.5), completionCriteria: .removed) {    rotationDegrees = finalAngle} completion: {    // Guaranteed to run after animation visually completes    isSpinning = false    showCelebration = true}
```

---

## State of the Art

Old Approach

Current Approach

When Changed

Impact

`GADMobileAds.sharedInstance().start()`

`MobileAds.shared.start()`

SDK v12, Feb 2025

Breaking change; old code won't compile

`GADRewardedAd.load(...)`

`RewardedAd.load(...)` async/await

SDK v12, Feb 2025

Cleaner async API; no completion handler callback hell

`UIApplication.shared.windows.first?.rootViewController` for ad presentation

`AdViewControllerRepresentable` pattern

iOS 15 deprecation + Google official guidance

No nullability risk; works with multiple windows

`withAnimation {}` with `DispatchQueue.asyncAfter` for completion

`withAnimation(_:completionCriteria:) completion:`

iOS 17

Precise completion callback; no timing guesswork

CocoaPods for AdMob

Swift Package Manager

SDK v9+, fully supported in v12

No Podfile; standard Xcode integration

**Deprecated/outdated:**

-   `GAD`-prefixed type names: Removed in SDK v12 (February 2025)
-   `GADSimulatorID`: Removed in SDK v12 — simulator test mode is now automatic
-   CocoaPods-only integration: SPM is now the recommended and fully supported path
-   `present(fromRootViewController: UIApplication.shared.keyWindow?.rootViewController)`: Deprecated in iOS 15

---

## Open Questions

1.  **Production Ad Unit ID storage**
    
    -   What we know: Test ID (`ca-app-pub-3940256099942544/1712485313`) must be replaced before App Store submission
    -   What's unclear: Where to securely store the production ID (hardcoded constant vs. xcconfig vs. remote config)
    -   Recommendation: Use xcconfig (same pattern as Phase 3 API keys). Add `ADMOB_REWARDED_AD_UNIT_ID` to xcconfig, read via `Bundle.main.infoDictionary`. Never commit production ID to source control if repo is public.
2.  **Spin wheel visual design: segments vs. pointer**
    
    -   What we know: 5 tiers with very different probabilities (40% vs 1%); equal visual segments won't reflect actual odds
    -   What's unclear: Whether segments should be proportional to probability (showing 40% as 144° arc vs 1% as 3.6°) or equal-sized (pure visual)
    -   Recommendation: Use equal-sized visual segments (72° each) for clean UI. The probability engine is mathematical, not visual. Clearly state in OddsTableView that visual segments are decorative. This avoids a very thin 1% segment that's nearly invisible.
3.  **AdMob UMP/consent timing**
    
    -   What we know: GDPR consent is required for EU users; Phase 9 owns CMP-02
    -   What's unclear: Whether Phase 4's ad integration can be tested end-to-end before Phase 9 adds consent flow
    -   Recommendation: In Phase 4, guard ad loading with a `consentObtained: Bool` flag defaulting to `true` for development. Phase 9 replaces with real UMP check. This prevents Phase 4 from being blocked by Phase 9.
4.  **Sound asset inclusion**
    
    -   What we know: Project wants coin sound on win (ADS-02 success criteria); system sounds may not give the right feel
    -   What's unclear: Whether a custom .wav will be bundled or system sound used
    -   Recommendation: Use `AudioServicesPlaySystemSound(1057)` (camera shutter) as placeholder in Phase 4. Bundle a proper `coin_win.wav` in Phase 10 Polish. This avoids asset creation blocking Phase 4 implementation.

---

## Sources

### Primary (HIGH confidence)

-   Google AdMob iOS Rewarded Ads official docs: [https://developers.google.com/admob/ios/rewarded](https://developers.google.com/admob/ios/rewarded) — SDK v12 `RewardedAd.load()` async/await, `FullScreenContentDelegate`, test ad unit ID, reward callback
-   Google AdMob iOS Quick Start official docs: [https://developers.google.com/admob/ios/quick-start](https://developers.google.com/admob/ios/quick-start) — SPM URL, `MobileAds.shared.start()`, Info.plist keys, iOS 12.0 minimum
-   Google AdMob SDK v12 release announcement: [https://ads-developers.googleblog.com/2025/02/announcing-ios-google-mobile-ads-sdk.html](https://ads-developers.googleblog.com/2025/02/announcing-ios-google-mobile-ads-sdk.html) — breaking changes (prefix removal, Xcode 16 requirement, Swift 6 concurrency)
-   Google Official SwiftUI Case Study: [https://ads-developers.googleblog.com/2022/11/swiftui-case-study-presenting-from-view.html](https://ads-developers.googleblog.com/2022/11/swiftui-case-study-presenting-from-view.html) — `AdViewControllerRepresentable` canonical pattern for SwiftUI ad presentation
-   Apple rotationEffect docs: [https://developer.apple.com/documentation/swiftui/view/rotationeffect(_:anchor:)](https://developer.apple.com/documentation/swiftui/view/rotationeffect(_:anchor:)) — rotation animation fundamentals
-   Apple UserDefaults docs: [https://developer.apple.com/documentation/foundation/userdefaults](https://developer.apple.com/documentation/foundation/userdefaults) — date storage and daily tracking
-   Apple App Store Review Guidelines 3.1.1: [https://developer.apple.com/app-store/review/guidelines/](https://developer.apple.com/app-store/review/guidelines/) — odds disclosure requirement for randomized virtual items

### Secondary (MEDIUM confidence)

-   SPM package releases verified: [https://github.com/googleads/swift-package-manager-google-mobile-ads/releases](https://github.com/googleads/swift-package-manager-google-mobile-ads/releases) — v12.12.0 current as of research date
-   Spin wheel iOS technical guide: [https://spinthewheel.cc/blog/ios/](https://spinthewheel.cc/blog/ios/) — Canvas/Path segment drawing, GeometryReader, rotationEffect patterns
-   HackingWithSwift AVAudioPlayer: [https://www.hackingwithswift.com/example-code/media/how-to-play-sounds-using-avaudioplayer](https://www.hackingwithswift.com/example-code/media/how-to-play-sounds-using-avaudioplayer) — AVAudioPlayer usage pattern

### Tertiary (LOW confidence — needs validation)

-   System sound IDs for coin-like effects: Community resource (iOSSystemSoundsLibrary); specific IDs should be tested on device before committing
-   Equal vs. proportional segment visual design: Based on UX reasoning, not tested with users

---

## Metadata

**Confidence breakdown:**

-   Standard stack: HIGH — AdMob v12 verified via official release notes and official docs; SPM URL verified via GitHub; SwiftUI rotationEffect is Apple-documented
-   Architecture: HIGH — UIViewControllerRepresentable pattern from official Google SwiftUI case study; SpinService pattern is standard iOS service layer
-   AdMob API names: HIGH — SDK v12 naming changes verified via official blog post (Feb 2025); old GAD-prefix names confirmed removed
-   Pitfalls: HIGH for AdMob pitfalls (verified via official docs); MEDIUM for spin angle mapping (based on experience, not cited)
-   App Store compliance: HIGH — guideline 3.1.1 clearly states odds disclosure requirement; verified via official Apple review guidelines

**Research date:** 2026-03-06**Valid until:** 2026-09-06 (SDK v12 is stable; check for v13 before using — Google typically maintains 1-year deprecation windows)