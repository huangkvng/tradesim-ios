# Phase 9: Compliance & App Store - Research

**Researched:** 2026-03-07
**Domain:** iOS App Store compliance, GDPR/CCPA consent (UMP SDK), ATT, financial simulation disclaimers
**Confidence:** MEDIUM-HIGH (Google official docs verified; Apple age rating system recently changed)

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| CMP-01 | App displays "For entertainment only — not financial advice. No real money involved." prominently | DisclaimerBanner SwiftUI pattern (already scaffolded in Phase 1); splash screen addition; verified against App Store 5.3 simulated gambling guideline |
| CMP-02 | Privacy Policy in-app (Settings tab) and AdMob consent flow (GDPR/CCPA) | UMP SDK 3.0 via SPM; SFSafariViewController for privacy policy URL; PrivacyInfo.xcprivacy manifest required |
| CMP-03 | App handles API errors gracefully with cached data badge | Already implemented in Phase 3; Phase 9 verifies and audits completeness |
</phase_requirements>

---

## Summary

Phase 9 has three compliance pillars: (1) disclaimer UI ensuring the app is clearly labeled entertainment-only per App Store guideline 5.3, (2) privacy/consent infrastructure using Google's UMP SDK 3.0 for GDPR and ATT for EU/US users, and (3) App Store submission metadata — age rating questionnaire, odds disclosure in App Store description, and PrivacyInfo.xcprivacy manifest.

The most technically complex piece is the consent initialization order: UMP SDK must run before AdMob SDK initialization, and the ATT (App Tracking Transparency) prompt is triggered by the UMP IDFA message (not manually). The correct sequence is: `requestConsentInfoUpdate` → `loadAndPresentIfRequired` (which triggers the ATT system alert if needed) → check `canRequestAds` → `GADMobileAds.sharedInstance().start()`. This sequence must happen at every app launch, with consent presented only if required.

Apple overhauled its age rating system in 2025 — the old 12+ rating no longer exists. The spin wheel (virtual currency, no real money payout) falls under "Chance-Based Activities" (infrequent simulated gambling), which maps to 13+ under the new system. The app must explicitly answer the age rating questionnaire reflecting this. The odds table required by App Store guideline 3.2.2 must appear in the app (Help/Info section) AND in the App Store description.

**Primary recommendation:** Implement UMP SDK 3.0 via SPM with the exact initialization sequence: consent-first, ads-second. Ship the privacy policy as a hosted URL opened via SFSafariViewController in SettingsView. Use PrivacyInfo.xcprivacy (required since Feb 2025 for apps using AdMob). Target age rating 13+ for the spin wheel mechanic.

---

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| GoogleUserMessagingPlatform (UMP SDK) | 3.0.0 (2025-03-24) | GDPR consent forms, ATT IDFA message | Google's official consent solution; required for AdMob GDPR compliance; bundled via SPM |
| GoogleMobileAds (AdMob) | 13.1.0 (2026-02-24) | Rewarded ads (already in project from Phase 4) | Already integrated; must NOT be started before consent |
| AppTrackingTransparency (Apple framework) | iOS 14+ | IDFA permission prompt | Apple system framework; triggered via UMP IDFA message, not manually |
| SafariServices (SFSafariViewController) | iOS 9+ | Display privacy policy URL in-app | No WKWebView boilerplate; respects Safari cookies; Apple-approved pattern |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| PrivacyInfo.xcprivacy | N/A (Xcode file) | Privacy manifest for App Store submission | Required since Feb 2025 for all apps using third-party SDKs like AdMob |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| SFSafariViewController (privacy policy) | WKWebView via UIViewRepresentable | SFSafariViewController simpler, handles redirects, requires iOS 9+; WKWebView only if you need custom header/footer |
| UMP SDK for ATT | Manual ATTManager.requestTrackingAuthorization | UMP handles both GDPR consent form and ATT in one flow; manual ATT misses the IDFA explainer screen Google expects |
| Hosted privacy policy URL | In-app attributed string | Hosted URL is easier to update without App Store releases; attributed string works for static policies |

**Installation (SPM — add via Xcode File > Add Package Dependencies):**
```
UMP SDK:     https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git
AdMob SDK:   https://github.com/googleads/swift-package-manager-google-mobile-ads.git
```

---

## Architecture Patterns

### Recommended Project Structure

```
TradeSim/
├── Compliance/
│   ├── ConsentManager.swift        # UMP SDK wrapper, @Observable
│   ├── ConsentManager+ATT.swift    # ATT status helpers
│   └── PrivacyInfo.xcprivacy      # Apple privacy manifest
├── Views/
│   ├── Shared/
│   │   └── DisclaimerBanner.swift  # Already exists from Phase 1
│   ├── Settings/
│   │   ├── SettingsView.swift      # Hosts Privacy Policy link + privacy options
│   │   └── PrivacyPolicyView.swift # SFSafariViewController wrapper
│   └── Help/
│       └── OddsTableView.swift     # Spin wheel probability disclosure
└── Info.plist                      # NSUserTrackingUsageDescription key
```

### Pattern 1: Consent-First, Ads-Second Initialization

**What:** UMP SDK consent must resolve before `GADMobileAds.sharedInstance().start()` is called. This is enforced by checking `ConsentInformation.shared.canRequestAds` as the gate.

**When to use:** Every app launch, in `TradeSimApp.init()` or `onAppear` of the root scene.

**Example:**
```swift
// Source: https://developers.google.com/admob/ios/privacy
import UserMessagingPlatform
import GoogleMobileAds

@main
struct TradeSimApp: App {
    @State private var consentManager = ConsentManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    await consentManager.requestConsentAndLoadAds()
                }
        }
    }
}

// ConsentManager.swift
@Observable
final class ConsentManager {
    var canShowAds: Bool = false

    @MainActor
    func requestConsentAndLoadAds() async {
        // Step 1: Update consent info every launch
        let parameters = UMPRequestParameters()
        // Debug only:
        // let debugSettings = UMPDebugSettings()
        // debugSettings.testDeviceIdentifiers = ["YOUR-TEST-DEVICE-ID"]
        // debugSettings.geography = .EEA
        // parameters.debugSettings = debugSettings

        await withCheckedContinuation { continuation in
            ConsentInformation.shared.requestConsentInfoUpdate(
                with: parameters
            ) { error in
                continuation.resume()
                if let error { print("UMP error: \(error)") }
            }
        }

        // Step 2: Present consent form if required (also triggers ATT if configured)
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }

        do {
            try await UMPConsentForm.loadAndPresentIfRequired(from: rootVC)
        } catch {
            print("Consent form error: \(error)")
        }

        // Step 3: Gate ads on consent
        if ConsentInformation.shared.canRequestAds {
            GADMobileAds.sharedInstance().start()
            canShowAds = true
        }
    }

    // For Settings: show privacy options form
    @MainActor
    func presentPrivacyOptionsForm(from vc: UIViewController) async {
        guard ConsentInformation.shared.privacyOptionsRequirementStatus == .required else { return }
        do {
            try await UMPConsentForm.presentPrivacyOptionsForm(from: vc)
        } catch {
            print("Privacy form error: \(error)")
        }
    }
}
```

### Pattern 2: Disclaimer Banner (Already in HomeView from Phase 1)

**What:** Permanent banner above the fold on HomeView. Phase 9 audits it is prominent (not hidden behind scroll), adds it to splash/onboarding screen.

**When to use:** Splash screen AND HomeView (DisclaimerBanner already scaffolded in Phase 1).

**Example:**
```swift
// Source: Phase 1 scaffolding + App Store guideline 5.3
struct DisclaimerBanner: View {
    var body: some View {
        Text("For entertainment only — not financial advice. No real money involved.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(.systemYellow).opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
```

### Pattern 3: Privacy Policy via SFSafariViewController

**What:** Open a hosted URL (e.g., GitHub Pages or your website) from SettingsView. No WKWebView boilerplate needed.

**When to use:** "Privacy Policy" button in SettingsView.

**Example:**
```swift
// Source: Apple Developer docs - SFSafariViewController
import SafariServices

struct PrivacyPolicyButton: View {
    @State private var showingPolicy = false
    let policyURL = URL(string: "https://your-domain.com/tradesim-privacy")!

    var body: some View {
        Button("Privacy Policy") {
            showingPolicy = true
        }
        .sheet(isPresented: $showingPolicy) {
            SafariView(url: policyURL)
                .ignoresSafeArea()
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
```

### Pattern 4: Odds Table (Spin Wheel Probability Disclosure)

**What:** In-app table showing exact probabilities for each spin outcome. Required by App Store guideline 3.2.2 (loot box odds disclosure). Must also appear in App Store description.

**When to use:** Help/Info section in SettingsView or as a modal accessible from SpinWheelView.

**Example:**
```swift
struct OddsTableView: View {
    let outcomes: [(label: String, coins: Int, probability: String)] = [
        ("Common",   100,   "40.0%"),
        ("Uncommon", 250,   "35.0%"),
        ("Rare",     500,   "20.0%"),
        ("Epic",     1_000, "4.0%"),
        ("Jackpot",  5_000, "1.0%"),
    ]

    var body: some View {
        List {
            Section(header: Text("Spin Wheel Probabilities")) {
                ForEach(outcomes, id: \.label) { outcome in
                    HStack {
                        Text(outcome.label)
                        Spacer()
                        Text("\(outcome.coins) coins")
                            .foregroundStyle(.secondary)
                        Text(outcome.probability)
                            .bold()
                            .frame(width: 50, alignment: .trailing)
                    }
                }
            }
            Section {
                Text("All spins use virtual coins only. No real money is involved. Coins cannot be exchanged for real currency.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Spin Wheel Odds")
    }
}
```

### Anti-Patterns to Avoid

- **Starting AdMob before consent:** Calling `GADMobileAds.sharedInstance().start()` in `App.init()` before UMP SDK resolves — violates GDPR and Google's own guidelines.
- **Requesting ATT manually:** Calling `ATTrackingManager.requestTrackingAuthorization` yourself when UMP IDFA message is configured — leads to double prompts or missed UMP flows.
- **Hiding the disclaimer:** DisclaimerBanner below the fold or in a modal — App Store reviewers check for prominent placement. Must be visible on first screen without scrolling.
- **Static privacy policy in-app:** Hardcoding policy text in the app — policy updates require App Store releases. Use a hosted URL.
- **Omitting odds from App Store description:** Odds table in-app is required, but guideline 3.2.2 also requires the description to reference probabilities. Reviewers check both.
- **Not providing "Manage Privacy" button in Settings:** UMP requires an accessible privacy options entry point whenever `privacyOptionsRequirementStatus == .required`.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| GDPR consent UI | Custom consent modal with checkboxes | UMP SDK `loadAndPresentIfRequired` | IAB TCF framework compliance, GDPR legal text, localized by Google |
| ATT prompt timing/flow | Manual `ATTrackingManager` call | UMP SDK IDFA message (configured in AdMob console) | UMP shows explanatory pre-prompt before system ATT alert; manual call skips this |
| Privacy manifest | Manual `PrivacyInfo.xcprivacy` construction from scratch | Start from Apple's template + Google's AdMob manifest docs | Required reason API codes are specific; wrong codes = App Store rejection |
| Privacy policy content | Writing legal text from scratch | Use a privacy policy generator (iubenda, Termly, TermsFeed) for AdMob apps | GDPR/CCPA legal language is complex; must disclose AdMob data collection specifically |

**Key insight:** Consent management is a moving legal target — UMP SDK absorbs TCF updates, CCPA changes, and new regional requirements automatically as Google releases SDK updates.

---

## Common Pitfalls

### Pitfall 1: Wrong Consent Initialization Order
**What goes wrong:** `GADMobileAds.sharedInstance().start()` fires before UMP consent resolves. Ads may show to EU users without consent, violating GDPR.
**Why it happens:** Developers put `GADMobileAds.sharedInstance().start()` in `App.init()` for simplicity; UMP is async and resolves later.
**How to avoid:** Always gate `GADMobileAds.sharedInstance().start()` behind `ConsentInformation.shared.canRequestAds`. Use async/await with `loadAndPresentIfRequired` before calling start.
**Warning signs:** Ads appear before any consent dialog on EU test devices.

### Pitfall 2: ATT Prompt Shown Before Onboarding Completes
**What goes wrong:** ATT prompt fires on first app launch before the user has experienced any value. Acceptance rates drop to ~15%.
**Why it happens:** UMP SDK requests ATT during first launch if configured, which is usually too early.
**How to avoid:** Configure the UMP IDFA message in AdMob console to trigger after onboarding. In the app, delay calling `requestConsentAndLoadAds()` until after the tutorial/onboarding is dismissed (check `UserDefaults` for onboarding completion flag set in Phase 5).
**Warning signs:** ATT dialog appears on very first screen before user sees anything.

### Pitfall 3: Missing PrivacyInfo.xcprivacy
**What goes wrong:** App Store submission rejected since February 2025 if any third-party SDK (including AdMob) lacks a privacy manifest, or if the app itself doesn't declare required reason APIs.
**Why it happens:** PrivacyInfo.xcprivacy is a new file type (Xcode 15+) that developers overlook.
**How to avoid:** Add `PrivacyInfo.xcprivacy` to the app target. Google AdMob SDK 11.2.0+ includes its own manifest, but the app target still needs one. Declare `NSPrivacyAccessedAPITypes` for any APIs used (UserDefaults = CA92.1, FileTimestamp = 3B52.1, etc.).
**Warning signs:** App Store Connect upload warning about missing privacy manifest.

### Pitfall 4: Age Rating Questionnaire — New System (2025)
**What goes wrong:** Developer selects wrong age rating. Old 12+ rating no longer exists after Apple's 2025 overhaul. Spin wheel falls under "Chance-Based Activities" (infrequent simulated gambling) → 13+.
**Why it happens:** Documentation and tutorials still reference 12+.
**How to avoid:** In App Store Connect, complete the updated age rating questionnaire honestly. For "Chance-Based Activities," select "Infrequent/Mild" for simulated gambling (virtual coins only, no real money). Result should be 13+.
**Warning signs:** Reviewer flags age rating mismatch with app content.

### Pitfall 5: Odds Not in App Store Description
**What goes wrong:** App rejected under guideline 3.2.2. In-app odds table exists but App Store description doesn't reference probabilities.
**Why it happens:** Developers add the in-app table but forget the metadata requirement.
**How to avoid:** Include a "Spin Wheel Probabilities" section in the App Store description: "100 coins (40%), 250 coins (35%), 500 coins (20%), 1,000 coins (4%), 5,000 coins Jackpot (1%)."
**Warning signs:** Review rejection citing 3.2.2 loot box odds disclosure.

### Pitfall 6: No "Manage Privacy" Settings Entry Point
**What goes wrong:** GDPR requires that users can modify their consent at any time. If UMP determines `privacyOptionsRequirementStatus == .required` and there's no UI element to open the privacy options form, the app is non-compliant.
**Why it happens:** Developers implement initial consent flow but forget the ongoing management entry point.
**How to avoid:** Add a "Manage Privacy Settings" button in SettingsView. Show it conditionally only when `privacyOptionsRequirementStatus == .required`. Tapping it calls `UMPConsentForm.presentPrivacyOptionsForm(from:)`.
**Warning signs:** GDPR audit failure; EU users complain they cannot revoke consent.

---

## Code Examples

Verified patterns from official sources:

### Info.plist Keys Required

```xml
<!-- Source: https://developers.google.com/admob/ios/privacy/idfa -->
<!-- NSUserTrackingUsageDescription — required for ATT prompt -->
<key>NSUserTrackingUsageDescription</key>
<string>This identifier helps us show you relevant ads and support the app.</string>

<!-- GADApplicationIdentifier — required for AdMob (already in project from Phase 4) -->
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX</string>
```

### PrivacyInfo.xcprivacy Template

```xml
<!-- Source: https://developer.apple.com/documentation/bundleresources/privacy-manifest-files -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyCollectedDataTypes</key>
    <array>
        <!-- AdMob collects advertising identifiers -->
        <dict>
            <key>NSPrivacyCollectedDataType</key>
            <string>NSPrivacyCollectedDataTypeDeviceID</string>
            <key>NSPrivacyCollectedDataTypeLinked</key>
            <false/>
            <key>NSPrivacyCollectedDataTypeTracking</key>
            <true/>
            <key>NSPrivacyCollectedDataTypePurposes</key>
            <array>
                <string>NSPrivacyCollectedDataTypePurposeThirdPartyAdvertising</string>
            </array>
        </dict>
    </array>
    <key>NSPrivacyAccessedAPITypes</key>
    <array>
        <!-- UserDefaults access -->
        <dict>
            <key>NSPrivacyAccessedAPIType</key>
            <string>NSPrivacyAccessedAPICategoryUserDefaults</string>
            <key>NSPrivacyAccessedAPITypeReasons</key>
            <array>
                <string>CA92.1</string>
            </array>
        </dict>
    </array>
    <key>NSPrivacyTracking</key>
    <true/>
    <key>NSPrivacyTrackingDomains</key>
    <array>
        <string>googleadservices.com</string>
        <string>googlesyndication.com</string>
    </array>
</dict>
</plist>
```

### Consent Manager Integration in App Entry Point

```swift
// Source: https://developers.google.com/admob/ios/privacy
// TradeSimApp.swift — integrate consent with onboarding gate
@main
struct TradeSimApp: App {
    @State private var consentManager = ConsentManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(consentManager)
                .task {
                    // Only request consent after onboarding is complete
                    // (onboarding completion set by TutorialViewModel in Phase 5)
                    let onboardingDone = UserDefaults.standard.bool(forKey: "onboarding_complete")
                    if onboardingDone {
                        await consentManager.requestConsentAndLoadAds()
                    }
                }
        }
    }
}
```

### Settings View with Privacy Controls

```swift
// SettingsView.swift — privacy section
Section("Privacy") {
    Button("Privacy Policy") {
        showingPrivacyPolicy = true
    }

    if consentManager.isPrivacyOptionsRequired {
        Button("Manage Ad Preferences") {
            // Present UMP privacy options form
            Task { await consentManager.presentPrivacyOptionsForm(from: rootVC) }
        }
    }
}
.sheet(isPresented: $showingPrivacyPolicy) {
    SafariView(url: URL(string: "https://your-domain.com/tradesim-privacy")!)
        .ignoresSafeArea()
}
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Manual ATT `requestTrackingAuthorization` | UMP SDK IDFA message triggers ATT | 2021 (ATT), UMP matured 2022-2023 | UMP provides pre-prompt explanation; higher acceptance rates |
| 12+ age rating for simulated gambling | 13+ under new Apple system | 2025 (July) | Must update questionnaire; old 12+ invalid |
| CocoaPods for UMP SDK | Swift Package Manager supported | UMP 3.0 (2025-03-24) | Simpler integration for SPM-only projects |
| AdMob SDK 11.x | AdMob SDK 13.x (2026-02-24) | Latest | Swift 6 concurrency migration, iOS 13+ minimum |

**Deprecated/outdated:**
- Age rating 12+: Replaced by 13+ in Apple's 2025 overhaul — do not use 12+ in questionnaire answers
- `UMPConsentForm.load(completionHandler:)` then `.present()`: Replaced by `loadAndPresentIfRequired(from:)` as single async call in UMP 2.0+
- CocoaPods `pod 'GoogleUserMessagingPlatform'`: Still works but SPM is now the recommended path for UMP 3.0

---

## Open Questions

1. **Privacy policy URL — where to host?**
   - What we know: Must be a publicly accessible URL; must cover AdMob data collection, GDPR/CCPA rights, local UUID (guest mode)
   - What's unclear: Whether GitHub Pages is acceptable to Apple vs. a "real" domain
   - Recommendation: Use a simple GitHub Pages site or Notion public page for v1; upgrade to branded domain before launch. iubenda or Termly can generate AdMob-compliant policy text.

2. **Onboarding gate for consent timing**
   - What we know: Best practice is to show ATT after user experiences value (20-40pp improvement in opt-in rates); Phase 5 sets `onboarding_complete` flag
   - What's unclear: Whether showing consent on second launch (after onboarding complete) vs. end of onboarding flow is better for TradeSim
   - Recommendation: Trigger consent at end of tutorial (step 5 of 5 in TutorialOverlayView), not on second launch. Pass `consentManager` into tutorial and call it from the final step.

3. **CMP-03 audit scope in Phase 9**
   - What we know: CMP-03 (API error graceful handling) was implemented in Phase 3; Phase 9 is listed as verification/audit
   - What's unclear: Whether any new error states from Phase 8 trading UI need CMP-03 treatment
   - Recommendation: Phase 9 plan should include a task to audit all network call sites against the CMP-03 spec (cached data + "Using cached prices from [time]" badge). This is a review task, not new implementation.

4. **AdMob SDK version alignment**
   - What we know: Project specifies "AdMob v12" but current SDK is v13.1.0 (released 2026-02-24)
   - What's unclear: Whether Phase 4 integrated v12 or upgraded to v13
   - Recommendation: Use whatever version Phase 4 installed; verify it includes privacy manifest support (v11.2.0+ does). If still on v12, consider upgrading to v13 in Phase 9 for Swift 6 concurrency compatibility.

---

## App Store Submission Checklist

These are the submission-time requirements verified for TradeSim:

### Age Rating (New 2025 System)
- [ ] Complete updated questionnaire in App Store Connect
- [ ] "Chance-Based Activities" → select "Infrequent/Mild" (virtual coins only, no real money)
- [ ] Expected result: **13+** rating
- [ ] Note: Australia will add R18+ regional label alongside Apple global rating for simulated gambling

### Guideline 5.3 (Simulated Gambling Compliance)
- [ ] Disclaimer visible on splash screen and HomeView without scrolling
- [ ] Virtual coins cannot be converted to real money (enforced by design — no withdrawal feature)
- [ ] No IAP for coins (TradeSim uses only rewarded ads — compliant; no IAP coins to trigger guideline)
- [ ] Spin wheel clearly labeled as entertainment

### Guideline 3.2.2 (Loot Box Odds Disclosure)
- [ ] Odds table in-app: accessible from Help section in Settings
- [ ] Odds in App Store description: explicit text listing all 5 tiers with percentages
- [ ] App Store description example text: "Spin Wheel rewards: 100 coins (40%), 250 coins (35%), 500 coins (20%), 1,000 coins (4%), 5,000 coins Jackpot (1%)"

### Privacy
- [ ] `PrivacyInfo.xcprivacy` file added to app target
- [ ] `NSUserTrackingUsageDescription` in Info.plist
- [ ] App Privacy labels in App Store Connect filled out (Device ID → Advertising)
- [ ] Privacy Policy URL in App Store Connect metadata and in-app Settings

### Consent
- [ ] UMP SDK initialized before AdMob SDK
- [ ] "Manage Ad Preferences" button in Settings (when `privacyOptionsRequirementStatus == .required`)
- [ ] Consent reset for testing verified (uninstall/reinstall)

---

## Sources

### Primary (HIGH confidence)
- [Google AdMob UMP SDK iOS Quick Start](https://developers.google.com/admob/ump/ios/quick-start) — consent initialization flow, `requestConsentInfoUpdate`, `loadAndPresentIfRequired`, `canRequestAds`
- [Google AdMob IDFA/ATT Documentation](https://developers.google.com/admob/ios/privacy/idfa) — ATT + UMP integration, Info.plist requirements, `NSUserTrackingUsageDescription`
- [Google Mobile Ads SDK Release Notes](https://developers.google.com/admob/ios/rel-notes) — confirmed current version 13.1.0 (2026-02-24), v12 breaking changes, privacy manifest added in v11.2.0
- [Apple Age Ratings Reference](https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions) — confirmed 12+ removed; 13+ is correct for infrequent simulated gambling
- [Apple Privacy Manifest Files](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files) — PrivacyInfo.xcprivacy required reason API codes

### Secondary (MEDIUM confidence)
- [UMP SDK SPM GitHub](https://github.com/googleads/swift-package-manager-google-user-messaging-platform) — UMP 3.0.0 SPM package URL verified
- [Apple App Store Guideline 5.3 analysis](https://shopapper.com/fix-apple-gambling-app-rejection-guideline-5-3/) — simulated gambling requirements: virtual-only coins, no real payouts, transparent IAP (N/A for TradeSim — no IAP)
- [AdMob GDPR support](https://developers.google.com/admob/ios/privacy/gdpr) — IAB TCF integration via UMP SDK
- [Playwire ATT timing guide](https://www.playwire.com/blog/mastering-idfa-opt-in-rates-the-complete-apptrackingtransparency-guide-for-ios-apps) — ATT after onboarding achieves 65% vs 25% opt-in baseline

### Tertiary (LOW confidence — validate before implementing)
- Age rating result 13+ for this specific app: Based on questionnaire guidance; actual result depends on how reviewer interprets "frequent" vs "infrequent" for a spin wheel that's the core monetization loop
- Australia R18+ regional label for simulated gambling: reported by multiple sources, unverified with official Apple documentation

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — UMP SDK, SFSafariViewController, PrivacyInfo.xcprivacy all verified via official Google/Apple docs
- Architecture: HIGH — consent initialization order verified from official AdMob docs; code patterns follow official examples
- Age rating: MEDIUM — new 2025 system confirmed, but specific questionnaire answers for spin wheel as "infrequent" vs "frequent" requires judgment call at submission time
- Pitfalls: HIGH — all pitfalls sourced from official docs or verified multi-source

**Research date:** 2026-03-07
**Valid until:** 2026-04-07 (30 days; AdMob and UMP SDKs are actively updated; Apple guideline changes quarterly)
