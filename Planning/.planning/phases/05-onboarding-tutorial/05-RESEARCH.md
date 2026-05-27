# Phase 5: Onboarding & Tutorial - Research

**Researched:** 2026-03-07
**Domain:** SwiftUI multi-step tutorial flow, tutorial state machine (UserDefaults/@AppStorage), spotlight overlay, app launch routing, first-trade detection, milestone rewards
**Confidence:** HIGH (core patterns from Apple documentation + official SwiftUI sources; spotlight implementation MEDIUM — pure-SwiftUI technique, no official Apple API for element highlighting)

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| ONB-02 | User completes interactive tutorial (places first trade in <3 minutes) | ScrollView-based 5-step paged flow; TutorialViewModel with @AppStorage state; milestone reward on step completion |
| ONB-03 | User receives 1 free daily spin at app launch (no ad required, persists across sessions) | DailyFreeSpinTracker.hasFreeSpinAvailable already built in Phase 4; app launch .task check in HomeView; "Your free spin is ready" banner driven by @AppStorage/UserDefaults read |
| ONB-04 | User plays immediately without registration (guest mode with local UUID) | GuestUserService already built in Phase 1; Phase 5 wires tutorial to existing guest session; no new infrastructure needed |
</phase_requirements>

---

## Summary

Phase 5 assembles three existing services (GuestUserService, DailyFreeSpinTracker, SpinService) into a coherent first-run experience. The tutorial is a 5-step interactive overlay flow that guides users from "Welcome" through their first trade without leaving the real app screens. The free daily spin check is a lightweight UserDefaults read at app launch. Guest mode is already complete from Phase 1.

The central architectural decision is **how to present the tutorial**: a full-screen replacement (sheet/fullScreenCover) versus an overlay on the real app. The project requires users to "place a trade" during the tutorial — this argues for an overlay approach where the tutorial guides the user through live app UI rather than simulating it. The recommended pattern is a `ZStack` overlay with a semi-transparent dimming layer and sequential step states, using `@AppStorage` for persistent step tracking.

For element highlighting (spotlighting specific buttons during tutorial steps), pure SwiftUI provides this via `GeometryReader` + coordinate space + a full-screen overlay with a cutout using `.blendMode(.destinationOut)`. No third-party library is required; the technique is well-documented in the community (see mszpro/ViewHighlighter for reference implementation) and uses only Apple-native APIs. Given the architecture constraint that this is a tutorial guide (not a complex product tour), a lightweight manual implementation is preferred over adding a new dependency.

App launch routing is handled by a single `@Observable AppRouter` that reads `UserDefaults` flags at startup and sets `currentRoute: AppRoute` (`.tutorial`, `.main`, `.freeSpin`). The router is injected as an environment object from `TradeSimApp.swift`.

**Primary recommendation:** Build a `TutorialViewModel` (@Observable) owning the step state machine, backed by `@AppStorage` for persistence. Present the tutorial as a ZStack overlay on the real `HomeView`. Wire the "first trade completed" detection in `TradingService.buy()` — it already executes trades — by checking `hasCompletedFirstTrade: Bool` from UserDefaults and awarding 100 bonus coins when it flips from false to true.

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftUI | iOS 17+ | Tutorial overlay, step UI, animation | Project framework; `withAnimation(completionCriteria:)` callback available iOS 17+ |
| `@AppStorage` | iOS 14+ (built-in) | Persist tutorial step, completion flags | Reactive UserDefaults wrapper; auto-invalidates views on change; no boilerplate |
| `@Observable` | iOS 17+ | TutorialViewModel, AppRouter | Project-standard ViewModel macro; tracks tutorial step for UI re-render |
| UserDefaults | All iOS | Raw read in services (SpinService, GuestUserService) | Non-view tutorial state reads that don't need SwiftUI reactivity |
| SwiftData (existing) | iOS 17+ | Read Transaction count to detect first trade | Phase 1/2 already defines Transaction @Model; @Query in TutorialViewModel |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Foundation (UUID, Calendar, DateFormatter) | Built-in | GuestID generation, daily spin date check | Already used in Phase 1 and Phase 4 |
| Combine (NotificationCenter) | Built-in | Optional: observe transaction insertions in service layer | Only if @Query approach is insufficient; prefer @Query |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| ScrollView + scrollDisabled (iOS 17) | TabView .page style | TabView allows free swipe; ScrollView with scrollDisabled gives step-gated control. Use ScrollView. |
| ZStack overlay on real HomeView | fullScreenCover or sheet | fullScreenCover replaces app; tutorial can't guide user through real UI. Use ZStack overlay so real app is live underneath. |
| Manual spotlight (GeometryReader + blendMode) | mszpro/ViewHighlighter (SPM) | ViewHighlighter is pure SwiftUI — same technique, just packaged. Use manual implementation to avoid adding a dependency for a simple 5-step flow. |
| @AppStorage for step tracking | SwiftData TutorialProgress @Model | @AppStorage is sufficient for Int/Bool flags; SwiftData overhead not justified for 3 tutorial keys |

**Installation:** No new dependencies for Phase 5. All required tools are native iOS 17+ SwiftUI.

---

## Architecture Patterns

### Recommended Project Structure (Phase 5 additions)

```
TradeSim/
├── Services/
│   ├── TutorialService.swift          # Tutorial state reads/writes; UserDefaults keys
│   └── GuestUserService.swift         # Already exists (Phase 1)
├── ViewModels/
│   └── TutorialViewModel.swift        # @Observable; step state machine; milestone rewards
├── Views/
│   ├── TutorialOverlayView.swift      # ZStack overlay; 5 steps; dimming + spotlight
│   ├── TutorialStepView.swift         # Individual step card (text, next button, skip)
│   ├── FreeSpinBannerView.swift       # "Your free spin is ready" dismissible banner
│   └── Components/
│       └── SpotlightOverlay.swift     # GeometryReader cutout for element highlight
├── App/
│   └── AppRouter.swift                # @Observable; AppRoute enum; launch routing
└── Models/ (no new @Model needed)
```

### Pattern 1: Tutorial State Machine with @AppStorage

**What:** Three UserDefaults keys model the complete tutorial lifecycle. `@AppStorage` makes them reactive in SwiftUI.
**When to use:** `TutorialViewModel` and `TutorialService` both read these; ViewModels use `@AppStorage`, Services use `UserDefaults.standard` directly.

```swift
// Source: Apple Developer Documentation — AppStorage
// https://developer.apple.com/documentation/swiftui/appstorage
// HackingWithSwift @AppStorage example:
// https://www.hackingwithswift.com/quick-start/swiftui/what-is-the-appstorage-property-wrapper

enum TutorialStep: Int {
    case welcome = 0
    case earnCoins = 1
    case chooseAsset = 2
    case placeTrade = 3
    case checkPortfolio = 4
    case completed = 5
}

@Observable
class TutorialViewModel {
    // @AppStorage in @Observable: read/write via UserDefaults directly
    // Note: @AppStorage cannot be used as a stored property inside @Observable.
    // Use UserDefaults.standard directly and emit changes via willSet/didSet.
    private let defaults = UserDefaults.standard

    var currentStep: TutorialStep {
        get { TutorialStep(rawValue: defaults.integer(forKey: "tutorial.currentStep")) ?? .welcome }
        set { defaults.set(newValue.rawValue, forKey: "tutorial.currentStep") }
    }

    var hasCompletedTutorial: Bool {
        get { defaults.bool(forKey: "tutorial.hasCompleted") }
        set { defaults.set(newValue, forKey: "tutorial.hasCompleted") }
    }

    var hasSkippedTutorial: Bool {
        get { defaults.bool(forKey: "tutorial.hasSkipped") }
        set { defaults.set(newValue, forKey: "tutorial.hasSkipped") }
    }

    var hasCompletedFirstTrade: Bool {
        get { defaults.bool(forKey: "tutorial.hasCompletedFirstTrade") }
        set { defaults.set(newValue, forKey: "tutorial.hasCompletedFirstTrade") }
    }

    // Show tutorial overlay if user hasn't completed or permanently skipped
    var shouldShowTutorial: Bool {
        !hasCompletedTutorial && !hasSkippedTutorial
    }

    func advance() {
        let next = TutorialStep(rawValue: currentStep.rawValue + 1) ?? .completed
        currentStep = next
        if next == .completed {
            hasCompletedTutorial = true
        }
    }

    func skip() {
        hasSkippedTutorial = true
    }

    func restart() {
        // Called from Settings "Restart Tutorial"
        defaults.set(0, forKey: "tutorial.currentStep")
        defaults.set(false, forKey: "tutorial.hasCompleted")
        defaults.set(false, forKey: "tutorial.hasSkipped")
    }

    func awardFirstTradeMilestone(to user: User) {
        guard !hasCompletedFirstTrade else { return }
        hasCompletedFirstTrade = true
        user.coinBalance += 100  // ONB-02: bonus 100 coins after first trade
    }
}
```

**Critical pitfall:** `@AppStorage` cannot be declared as a stored property inside an `@Observable` class — the two macros conflict. Use `UserDefaults.standard` directly inside `@Observable` ViewModels. `@AppStorage` works in SwiftUI `View` structs for view-level reactivity.

### Pattern 2: ZStack Tutorial Overlay on Real HomeView

**What:** Tutorial overlay sits above the real app in a ZStack. App remains live underneath — users interact with real UI guided by the tutorial.
**When to use:** In `HomeView`, conditioned on `tutorialViewModel.shouldShowTutorial`.

```swift
// Source: Rivera Labs SwiftUI Onboarding — overlay approach
// https://www.riveralabs.com/blog/swiftui-onboarding/
// SwiftUI official docs — overlay modifier

struct HomeView: View {
    @State private var tutorialVM = TutorialViewModel()

    var body: some View {
        TabView {
            // ... existing tabs from Phase 2
        }
        .overlay {
            if tutorialVM.shouldShowTutorial {
                TutorialOverlayView(viewModel: tutorialVM)
                    .transition(.opacity)
                    .animation(.easeInOut, value: tutorialVM.shouldShowTutorial)
            }
        }
    }
}
```

### Pattern 3: ScrollView-Based Step Pagination (Controlled)

**What:** 5-step tutorial uses `ScrollView` with `scrollDisabled(true)` and programmatic `ScrollPosition` to prevent free swiping. Each step advances only when user completes the required action.
**When to use:** Inside `TutorialOverlayView`. Do NOT use `TabView .page` style — it allows unrestricted swiping.

```swift
// Source: Rivera Labs SwiftUI Onboarding (ScrollView + scrollPosition iOS 17)
// https://www.riveralabs.com/blog/swiftui-onboarding/
// Apple docs — ScrollPosition iOS 17
// https://developer.apple.com/documentation/swiftui/scrollposition

struct TutorialOverlayView: View {
    @Bindable var viewModel: TutorialViewModel
    @State private var scrollPosition = ScrollPosition(idType: TutorialStep.self)

    var body: some View {
        ZStack {
            // Dimming layer
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .allowsHitTesting(false)  // Let taps pass through to app

            // Step cards at bottom
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach([TutorialStep.welcome, .earnCoins, .chooseAsset,
                             .placeTrade, .checkPortfolio], id: \.self) { step in
                        TutorialStepView(
                            step: step,
                            onNext: { viewModel.advance() },
                            onSkip: { viewModel.skip() }
                        )
                        .containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition($scrollPosition)
            .scrollTargetBehavior(.viewAligned)
            .scrollDisabled(true)  // No free swiping; advance() triggers scroll
            .frame(maxHeight: 200)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .onChange(of: viewModel.currentStep) { _, newStep in
            withAnimation(.easeInOut(duration: 0.4)) {
                scrollPosition.scrollTo(id: newStep)
            }
        }
    }
}
```

### Pattern 4: App Launch Router

**What:** Single `@Observable AppRouter` determines which screen shows at launch by reading UserDefaults at init time.
**When to use:** In `TradeSimApp.swift`; injected as environment object into `HomeView`.

```swift
// Source: Scott Smith Dev — Handling App Launch States in SwiftUI
// https://scottsmithdev.com/an-approach-to-handling-app-launch-states-in-swiftui

enum AppRoute {
    case tutorial        // First-time users: show tutorial overlay
    case main            // Returning users: go straight to app
}

@Observable
class AppRouter {
    var currentRoute: AppRoute

    init() {
        let defaults = UserDefaults.standard
        let hasCompleted = defaults.bool(forKey: "tutorial.hasCompleted")
        let hasSkipped = defaults.bool(forKey: "tutorial.hasSkipped")

        // Route: tutorial if never completed or skipped
        if hasCompleted || hasSkipped {
            self.currentRoute = .main
        } else {
            self.currentRoute = .tutorial
        }
    }
}

// In TradeSimApp.swift:
@main
struct TradeSimApp: App {
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(router)
        }
        .modelContainer(sharedModelContainer)
    }
}
```

### Pattern 5: Free Daily Spin Banner at App Launch

**What:** On app launch, check `DailyFreeSpinTracker.hasFreeSpinAvailable`. If true, show dismissible "Your free spin is ready" banner in `HomeView`.
**When to use:** `HomeView.task {}` on first appear (async, runs once per session).

```swift
// Source: Phase 4 research — DailyFreeSpinTracker pattern
// HackingWithSwift onAppear/task lifecycle:
// https://www.hackingwithswift.com/quick-start/swiftui/how-to-respond-to-view-lifecycle-events-onappear-and-ondisappear

struct HomeView: View {
    @State private var showFreeSpinBanner = false
    private let spinTracker = DailyFreeSpinTracker()  // Already built in Phase 4

    var body: some View {
        TabView { /* ... */ }
        .task {
            // Check free spin on every app launch (task runs on first appear)
            showFreeSpinBanner = spinTracker.hasFreeSpinAvailable
        }
        .overlay(alignment: .top) {
            if showFreeSpinBanner {
                FreeSpinBannerView(onDismiss: { showFreeSpinBanner = false })
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(), value: showFreeSpinBanner)
    }
}

struct FreeSpinBannerView: View {
    let onDismiss: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "sparkles")
            Text("Your free spin is ready!")
                .fontWeight(.semibold)
            Spacer()
            Button("Spin Now") {
                // Navigate to EarnCoinsView (Phase 4 tab)
                onDismiss()
            }
            .buttonStyle(.borderedProminent)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
            }
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 12))
        .padding(.horizontal)
    }
}
```

### Pattern 6: First Trade Detection and Milestone Reward

**What:** Detect when the user executes their first buy transaction and award 100 bonus coins.
**When to use:** In `TradingService.buy()` — the service already executes trades. Add a one-time check there.

```swift
// Source: Phase 2 TradingService pattern + UserDefaults first-trade flag
// @Query for transaction count:
// https://www.hackingwithswift.com/quick-start/swiftdata/how-to-use-query-to-read-swiftdata-objects-from-swiftui

// In TradingService.buy():
func buy(asset: String, quantity: Double, pricePerUnit: Double, user: User) throws {
    // ... existing buy logic (Phase 2) ...

    // First-trade milestone check (Phase 5 addition)
    let defaults = UserDefaults.standard
    if !defaults.bool(forKey: "tutorial.hasCompletedFirstTrade") {
        defaults.set(true, forKey: "tutorial.hasCompletedFirstTrade")
        user.coinBalance += 100  // ONB-02: bonus 100 coins milestone reward
        // Post notification so TutorialViewModel can advance to next step
        NotificationCenter.default.post(name: .firstTradeCompleted, object: nil)
    }

    try context.save()
}

extension Notification.Name {
    static let firstTradeCompleted = Notification.Name("tradesim.firstTradeCompleted")
}

// In TutorialViewModel:
func observeFirstTrade() {
    NotificationCenter.default.addObserver(
        forName: .firstTradeCompleted,
        object: nil,
        queue: .main
    ) { [weak self] _ in
        // Advance tutorial past "Place Trade" step
        if self?.currentStep == .placeTrade {
            self?.advance()
        }
    }
}
```

### Pattern 7: Spotlight Element Highlight (Pure SwiftUI)

**What:** Dim the entire screen then cut a hole around a specific UI element to spotlight it. No third-party library needed.
**When to use:** Tutorial steps that need to highlight a specific button (e.g., "Earn Coins" tab, "Buy" button).

```swift
// Source: Community pattern documented in mszpro/ViewHighlighter and Ozon tech blog
// Uses blendMode(.destinationOut) on the cutout over a compositing group
// https://habr.com/ru/companies/ozontech/articles/830802/

struct SpotlightOverlay: View {
    let highlightFrame: CGRect  // Frame in screen coordinates from GeometryReader

    var body: some View {
        ZStack {
            // Full-screen dim layer (compositing group required for blendMode to work)
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .compositingGroup()
                .overlay {
                    // Punch a hole at the highlighted element's position
                    RoundedRectangle(cornerRadius: 12)
                        .frame(
                            width: highlightFrame.width + 16,
                            height: highlightFrame.height + 16
                        )
                        .position(
                            x: highlightFrame.midX,
                            y: highlightFrame.midY
                        )
                        .blendMode(.destinationOut)
                }
        }
        .allowsHitTesting(false)  // Taps pass through to real app
    }
}

// Usage: Attach .overlay(alignment: .topLeading) on the root ZStack
// Get frame via GeometryReader with coordinate space named "screen"
```

**Limitation:** Getting the frame of a specific child view requires either:
1. A `.background(GeometryReader {...})` preference key on the target element, or
2. Passing the frame from the target view up to a parent via a `@Binding` or `Preferences`.

This is manageable for 5 fixed tutorial steps. Do not dynamically discover arbitrary elements.

### Pattern 8: Settings Tab — "Restart Tutorial" Entry Point

**What:** A Settings tab section with a "Restart Tutorial" button that calls `tutorialVM.restart()` and a free spin status row.
**When to use:** Phase 5 adds a SettingsView (or extends existing settings section in HomeView).

```swift
// Source: SwiftUI List/Section documentation pattern
struct SettingsView: View {
    @State private var tutorialVM = TutorialViewModel()
    @State private var showTutorial = false
    private let spinTracker = DailyFreeSpinTracker()

    var body: some View {
        NavigationStack {
            List {
                Section("Tutorial") {
                    Button("Restart Tutorial") {
                        tutorialVM.restart()
                        showTutorial = true
                    }
                    .foregroundStyle(.accentColor)
                }
                Section("Daily Spin") {
                    HStack {
                        Text("Free Spin Status")
                        Spacer()
                        Text(spinTracker.hasFreeSpinAvailable ? "Ready" : "Used Today")
                            .foregroundStyle(spinTracker.hasFreeSpinAvailable ? .green : .secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
        .fullScreenCover(isPresented: $showTutorial) {
            // Re-present tutorial overlay
        }
    }
}
```

### Anti-Patterns to Avoid

- **TabView .page for tutorial steps:** Allows free swiping — user can skip required "Place Trade" step by swiping. Use `ScrollView + scrollDisabled(true)`.
- **fullScreenCover for tutorial:** Hides the real app — user can't follow tutorial guidance on actual screens. Use ZStack overlay with live app underneath.
- **@AppStorage inside @Observable:** These property wrappers conflict. Declare `@AppStorage` in `View` structs only. Use `UserDefaults.standard` directly in `@Observable` ViewModels.
- **Awarding milestone coins every app launch:** Gate the 100-coin reward on a `hasCompletedFirstTrade` UserDefaults flag. Check the flag BEFORE awarding, set it AFTER.
- **Tutorial step advance without guard:** Always check current step == expected step before advancing in notification observer. Out-of-order notifications can skip steps.
- **Overlay blocking real UI interaction:** Set `.allowsHitTesting(false)` on the dim layer (not the step card). The tutorial card needs tap interaction; the dim layer does not.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Tutorial persistence | Custom plist/JSON file | `UserDefaults.standard` (3 keys: step Int, completed Bool, skipped Bool) | UserDefaults is atomic per key; survives app restart; zero setup |
| Daily spin check at launch | Re-implementing date comparison | `DailyFreeSpinTracker.hasFreeSpinAvailable` (Phase 4) | Already built and tested; calling it is a one-liner |
| Guest user identity in tutorial | New UUID per tutorial session | `GuestUserService.getOrCreateGuestID()` (Phase 1) | Already stable; tutorial must use same guest ID as the rest of app |
| First-trade detection via polling | Timer or @Query count polling | `NotificationCenter.post` from `TradingService.buy()` | Deterministic; fires exactly once; zero polling overhead |
| Element spotlight | Third-party spotlight library | `compositingGroup() + blendMode(.destinationOut)` | Native SwiftUI; no dependency; sufficient for 5 fixed steps |

**Key insight:** Phase 5 is mostly orchestration — it assembles Phase 1 and Phase 4 primitives into a coherent flow. The only net-new code is the tutorial overlay view layer and the step state machine.

---

## Common Pitfalls

### Pitfall 1: @AppStorage Conflicts with @Observable

**What goes wrong:** Declaring `@AppStorage var currentStep: Int = 0` inside an `@Observable` class causes a compile error or runtime crash — the two macros expand conflicting property wrappers on the same stored property.
**Why it happens:** `@Observable` rewrites all stored properties to use `_$observationRegistrar`. `@AppStorage` also rewrites the property with its own getter/setter. They conflict.
**How to avoid:** Use `UserDefaults.standard.integer(forKey:)` / `set(_:forKey:)` directly in `@Observable` ViewModels. Reserve `@AppStorage` for `View` structs where it provides reactive body invalidation.
**Warning signs:** Compile error "Property wrapper cannot be applied to a var declaration that is also stored."

Source: Apple Developer Forums; multiple SwiftUI community discussions (2024-2025).

### Pitfall 2: Tutorial Overlay Blocks Real UI Interaction

**What goes wrong:** The dimming overlay captures all touches — user can't tap the "Buy" button or tab bar during tutorial steps that require real UI interaction.
**Why it happens:** A `Color.black.opacity(0.6).ignoresSafeArea()` view placed in a ZStack above other content captures all `DragGesture` and `TapGesture` events by default.
**How to avoid:** Add `.allowsHitTesting(false)` to the dimming layer. The spotlight cutout and tutorial card retain hit-testing. Real app elements in the spotlight hole receive taps normally.
**Warning signs:** Tutorial step says "tap Earn Coins tab" but the tab bar doesn't respond.

### Pitfall 3: First Trade Reward Fires Multiple Times

**What goes wrong:** User completes first trade, gets 100 coins. Opens app again — coins awarded again on re-launch.
**Why it happens:** The `hasCompletedFirstTrade` flag was not set, or was read after coin award instead of before.
**How to avoid:** Read the flag FIRST. If already true, return immediately. Only after awarding coins, set the flag to true. Use `guard !defaults.bool(forKey: "tutorial.hasCompletedFirstTrade") else { return }` pattern.
**Warning signs:** User `coinBalance` grows by 100 on every app launch after first trade.

### Pitfall 4: Tutorial Step Persisted but Tutorial Overlay Hidden

**What goes wrong:** User is on tutorial step 3. Kills app. Re-opens — tutorial doesn't show (because `hasSkippedTutorial` was accidentally set, or `shouldShowTutorial` logic is wrong).
**Why it happens:** `shouldShowTutorial` checks `hasCompletedTutorial || hasSkippedTutorial`. If either is true, tutorial hides. A bug in `skip()` that accidentally sets `hasCompleted` instead of `hasSkipped` causes this.
**How to avoid:** Separate the three flags clearly. `restart()` must reset all three. Add an assertion in DEBUG builds: if `currentStep < .completed.rawValue`, `shouldShowTutorial` should be true (unless skipped).
**Warning signs:** Tutorial disappears mid-flow on app relaunch; user stuck with no way back unless they find the Settings restart option.

### Pitfall 5: Free Spin Banner Shown When Spin Already Used Today

**What goes wrong:** App shows "Your free spin is ready" but `DailyFreeSpinTracker.hasFreeSpinAvailable` is actually false after midnight reset runs.
**Why it happens:** `showFreeSpinBanner` state is set in `.task {}` which runs on first appear. If `hasFreeSpinAvailable` is stale due to a reset mid-session, the banner stays visible.
**How to avoid:** Re-check `hasFreeSpinAvailable` when the app returns from background via `scenePhase == .active` observer. The banner should disappear if the spin was used in `EarnCoinsView` during the same session.
**Warning signs:** Banner shows even after user has already spun today.

### Pitfall 6: ScrollPosition ID Type Mismatch

**What goes wrong:** `ScrollPosition(idType: TutorialStep.self)` triggers a runtime error if `TutorialStep` does not conform to `Hashable`.
**Why it happens:** `ScrollPosition` requires the `idType` to be `Hashable`. Swift enums conform to `Hashable` by default only if they have no associated values.
**How to avoid:** Declare `enum TutorialStep: Int, Hashable { ... }`. This is both `Hashable` (for ScrollPosition) and `RawRepresentable` (for UserDefaults Int storage).
**Warning signs:** Runtime crash in ScrollView setup.

---

## Code Examples

Verified patterns from official sources:

### UserDefaults Keys Constants

```swift
// Source: UserDefaults best practice — centralize keys
// https://www.hackingwithswift.com/books/ios-swiftui/storing-user-settings-with-userdefaults
extension UserDefaults {
    enum TutorialKeys {
        static let currentStep = "tutorial.currentStep"          // Int
        static let hasCompleted = "tutorial.hasCompleted"        // Bool
        static let hasSkipped = "tutorial.hasSkipped"            // Bool
        static let hasCompletedFirstTrade = "tutorial.hasCompletedFirstTrade"  // Bool
    }
    enum SpinKeys {
        static let hasFreeSpinAvailable = "tradesim.hasDailyFreeSpin"  // Phase 4 key
        static let lastFreeSpinDate = "tradesim.lastFreeSpinDate"      // Phase 4 key
    }
}
```

### TutorialStepView (Single Step Card)

```swift
// Source: Standard SwiftUI VStack/Button pattern
struct TutorialStepView: View {
    let step: TutorialStep
    let onNext: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Step \(step.rawValue + 1) of 5")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Skip Tutorial", action: onSkip)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(step.title)
                .font(.headline)

            Text(step.instruction)
                .font(.body)
                .foregroundStyle(.secondary)

            if step != .placeTrade {
                // Advance button — hidden on "Place Trade" step;
                // that step auto-advances when first trade completes
                Button(step == .checkPortfolio ? "Finish Tutorial" : "Next", action: onNext)
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
            } else {
                Text("Complete a buy order above to continue")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 16))
        .padding()
    }
}

extension TutorialStep {
    var title: String {
        switch self {
        case .welcome:       return "Welcome to TradeSim"
        case .earnCoins:     return "Earn Coins"
        case .chooseAsset:   return "Choose an Asset"
        case .placeTrade:    return "Place Your First Trade"
        case .checkPortfolio: return "Check Your Portfolio"
        case .completed:     return ""
        }
    }
    var instruction: String {
        switch self {
        case .welcome:       return "Trade real assets with virtual coins — no real money, real market prices."
        case .earnCoins:     return "Tap 'Earn Coins' to use your free daily spin. You start with 1,000 coins!"
        case .chooseAsset:   return "Tap any asset to see its current price and history."
        case .placeTrade:    return "Enter a quantity and tap Buy to execute your first trade."
        case .checkPortfolio: return "Your portfolio tracks all your holdings and P&L in real time."
        case .completed:     return ""
        }
    }
}
```

### withAnimation Completion Callback (iOS 17+)

```swift
// Source: Apple WWDC 2023 — SwiftUI animation completion callbacks
// https://developer.apple.com/documentation/swiftui/animation
// Phase 4 research verified this pattern

withAnimation(.easeInOut(duration: 0.4), completionCriteria: .removed) {
    scrollPosition.scrollTo(id: viewModel.currentStep)
} completion: {
    // Step transition animation fully complete
    // Safe to trigger spotlight re-position here
}
```

### Milestone Reward Toast

```swift
// Source: SwiftUI overlay + animation pattern
struct HomeView: View {
    @State private var showMilestoneToast = false
    @State private var milestoneMessage = ""

    var body: some View {
        TabView { /* ... */ }
        .onReceive(NotificationCenter.default.publisher(for: .firstTradeCompleted)) { _ in
            milestoneMessage = "+100 Bonus Coins! First Trade Complete!"
            withAnimation { showMilestoneToast = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation { showMilestoneToast = false }
            }
        }
        .overlay(alignment: .top) {
            if showMilestoneToast {
                Text(milestoneMessage)
                    .padding()
                    .background(.green.opacity(0.9))
                    .foregroundStyle(.white)
                    .clipShape(.capsule)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 60)
            }
        }
    }
}
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `TabView .page` for onboarding (UIPageViewController equivalent) | `ScrollView + scrollDisabled(true) + ScrollPosition` | iOS 17 | Programmatic step control; prevents free-swiping through required steps |
| `fullScreenCover` for onboarding | ZStack overlay on real app | SwiftUI best practice shift ~2022 | Tutorial can guide user through live app screens; no simulation needed |
| `@StateObject` + `ObservableObject` for tutorial VM | `@Observable` + `@State` | iOS 17 / Swift 5.9 | Property-level tracking; less boilerplate; consistent with project stack |
| `ObservableObject.objectWillChange.send()` for UserDefaults reactivity | Direct `UserDefaults.standard` reads in `@Observable` + SwiftUI `.onChange` | iOS 17 | Cleaner separation; avoid double-observation |
| UIKit-based spotlight (custom CALayer mask) | SwiftUI `compositingGroup() + blendMode(.destinationOut)` | iOS 15+ SwiftUI | Pure SwiftUI; no UIViewRepresentable needed |

**Deprecated/outdated:**
- `NavigationView`: Not relevant here (tutorial is overlay-based, not navigation-stack-based)
- `@AppStorage` in `@Observable`: Currently unsupported (2026) — use `UserDefaults.standard` directly

---

## Open Questions

1. **Spotlight frame tracking for dynamic layouts**
   - What we know: SpotlightOverlay needs the `CGRect` of target elements (tab bar items, buy button). GeometryReader + coordinate space gives this. For static layouts, hardcode or use preference keys.
   - What's unclear: Tab bar item frames are system-managed and not directly addressable via standard GeometryReader in SwiftUI. Getting the precise frame of a tab bar item requires a UIKit bridge or approximation.
   - Recommendation: For the 5-step tutorial, use approximate targeting (highlight the general "bottom tab area" not individual tab items) for steps 1-2 and 4. The full trade step (step 4) guides to a real BuyView sheet — no spotlight needed there, just instruction text.

2. **Tutorial step "Place Trade" auto-advance timing**
   - What we know: `NotificationCenter.post(name: .firstTradeCompleted)` fires immediately after buy in `TradingService`. The tutorial VM observes this and calls `advance()`.
   - What's unclear: If the user places a trade while NOT in tutorial step 3 (e.g., they skipped to the portfolio tab), should it still auto-advance?
   - Recommendation: Guard on `currentStep == .placeTrade` in the observer. If the user isn't on the trade step, the notification fires the milestone reward (100 coins) but does not change tutorial step.

3. **Tutorial on iPad**
   - What we know: Project targets iOS; iPad is technically supported by default. The ZStack overlay pattern works on iPad but step cards may appear small on large screens.
   - What's unclear: Whether iPad layout was specifically requested or tested.
   - Recommendation: Use `.frame(maxWidth: 500)` on the tutorial card container to cap width on large screens. Acceptable for Phase 5; refine in Phase 10 if needed.

4. **Settings tab — does it exist yet?**
   - What we know: HomeView has Portfolio, History, and Earn Coins tabs (Phase 2 + 4). A "Settings" tab was mentioned in requirements but not explicitly built.
   - What's unclear: Whether Phase 5 adds a Settings tab or injects the tutorial restart option into an existing tab.
   - Recommendation: Add a 4th "Settings" tab to the `TabView` in Phase 5. This is a natural Phase 5 deliverable since it needs to house "Restart Tutorial" and "Free Spin Status." HomeView already uses a 3-tab `TabView` from Phase 2 — adding a 4th tab is additive.

---

## Sources

### Primary (HIGH confidence)
- Apple Developer Documentation — `ScrollPosition` (iOS 17): https://developer.apple.com/documentation/swiftui/scrollposition
- Apple Developer Documentation — `@AppStorage`: https://developer.apple.com/documentation/swiftui/appstorage
- HackingWithSwift — @AppStorage property wrapper: https://www.hackingwithswift.com/quick-start/swiftui/what-is-the-appstorage-property-wrapper
- HackingWithSwift — Storing user settings with UserDefaults: https://www.hackingwithswift.com/books/ios-swiftui/storing-user-settings-with-userdefaults
- HackingWithSwift — scrolling pages with tabViewStyle: https://www.hackingwithswift.com/quick-start/swiftui/how-to-create-scrolling-pages-of-content-using-tabviewstyle
- Phase 4 Research (this project) — DailyFreeSpinTracker, SpinService patterns verified
- Phase 1 Research (this project) — GuestUserService, @Observable ViewModel patterns verified
- Apple WWDC 2023 — withAnimation completionCriteria: https://developer.apple.com/documentation/swiftui/animation

### Secondary (MEDIUM confidence)
- Rivera Labs — Building a Better Onboarding Flow in SwiftUI for iOS 18+: https://www.riveralabs.com/blog/swiftui-onboarding/ — ScrollView + scrollDisabled pattern; overlay vs fullScreenCover recommendation; verified consistent with Apple docs
- Scott Smith Dev — Handling App Launch States in SwiftUI: https://scottsmithdev.com/an-approach-to-handling-app-launch-states-in-swiftui — AppLaunchState enum pattern; @Observable router
- HackingWithSwift — SwiftData @Query for transaction observation: https://www.hackingwithswift.com/quick-start/swiftdata/how-to-use-query-to-read-swiftdata-objects-from-swiftui
- avanderlee.com — Sheets in SwiftUI: https://www.avanderlee.com/swiftui/presenting-sheets/ — sheet vs overlay tradeoffs

### Tertiary (LOW confidence — flag for validation)
- mszpro/ViewHighlighter (GitHub) — Reference implementation for spotlight overlay technique: https://github.com/mszpro/ViewHighlighter — pure SwiftUI, but community library not official Apple guidance
- Ozon tech blog (Habr) — Spotlight onboarding blendMode(.destinationOut) technique: https://habr.com/ru/companies/ozontech/articles/830802/ — single source; verify blendMode behavior on actual device before committing
- AppCoda — SwiftUI TabView paged scrolling: https://www.appcoda.com/swiftui-tabview-paged-scrolling/ — good reference for TabView .page; explains WHY ScrollView is superior for gated flows

---

## Metadata

**Confidence breakdown:**
- Tutorial state machine (@AppStorage, UserDefaults, step enum): HIGH — based on Apple docs + multiple verified community sources
- ZStack overlay approach vs fullScreenCover: HIGH — consistent across multiple SwiftUI onboarding guides + matches project architectural requirement to guide through real UI
- Spotlight/highlight implementation: MEDIUM — blendMode(.destinationOut) technique is community-documented but not in official Apple onboarding APIs; test on device before finalization
- First-trade detection via NotificationCenter: HIGH — pattern is standard iOS; TradingService is a service layer, not a View, so @Query is inappropriate there; NotificationCenter is the correct decoupled signal
- App launch routing (AppRouter @Observable): HIGH — well-established pattern; verified across multiple sources

**Research date:** 2026-03-07
**Valid until:** 2026-09-07 (180 days — SwiftUI @Observable, ScrollPosition, and @AppStorage are stable iOS 17 APIs; re-verify if targeting iOS 18 exclusive features)
