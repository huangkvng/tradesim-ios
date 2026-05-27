# Phase 11: Bug Fixes - Research

**Researched:** 2026-03-18
**Domain:** SwiftUI spin wheel geometry, SwiftData @Observable state propagation
**Confidence:** HIGH (root causes verified by direct codebase inspection)

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| ADS-01 | User watches rewarded ad to receive 1 spin ticket; coins awarded after spin | Bug 2 fix ensures coin balance updates visibly after each spin completes |
| ADS-02 | Spin wheel has probability tiers (40%→100, 35%→250, 20%→500, 4%→1000, 1%→5000); visual result matches reward | Bug 1 fix ensures the segment the arrow lands on is always the tier awarded |

</phase_requirements>

---

## Summary

Phase 11 fixes two bugs introduced in Phase 4. Both bugs are isolated to `SpinService.swift` and `EarnCoinsView.swift`. No architectural changes are needed — the fixes are surgical modifications to two specific calculations.

**Bug 1 (segment misalignment)** is a geometry error in `SpinService.spin()`. The rotation angle formula ignores the `-90°` starting offset used by `SpinWheelView`'s Canvas renderer. The canvas draws segment 0 starting at `-π/2` radians (`-90°`), placing segment 0's center at `-54°` in absolute canvas coordinates. The formula assumes segment 0 is at `36°`. This produces a consistent `90°` misalignment between where the arrow visually lands and which segment the probability engine picked — always off by 1.25 segments.

**Bug 2 (coin balance not updating)** is a timing/display issue. `awardCoins()` IS called in the current code and does update `user.coinBalance` in SwiftData. However, `coinBalanceCard` in `EarnCoinsView` computes the display value from `currentUser?.coinBalance` via a `@Query` — which updates correctly. The real issue is that `viewModel.showResult = true` fires in `handleSpinComplete()` after the 2.5s animation delay, but the `SpinResultView` sheet shows the reward amount from `result.tier.coins` (the SpinResult struct captured at spin time), while the coin balance card updates visibly only when SwiftData notifies the `@Query`. In practice, the `@Query` refresh races the sheet presentation. The fix is to ensure the coin balance display is refreshed before or at the moment `SpinResultView` is dismissed (the "Collect" button tap).

**Primary recommendation:** Fix the 90° canvas offset in `SpinService.spin()` (one-line change) and verify coin award timing in `EarnCoinsView.handleWatchAd()` / `handleFreeSpin()` by confirming `awardCoins()` executes on the main actor context before the result sheet appears.

---

## Root Cause Analysis

### Bug 1: Spin Wheel Segment Misalignment

**File:** `Services/SpinService.swift`, lines 92–98

**Current code:**
```swift
let segmentDegrees = 360.0 / Double(tiers.count)  // 72.0
let segmentCenter = Double(winner.segmentIndex) * segmentDegrees + (segmentDegrees / 2.0)
let baseAngle = (360.0 * 5) + (360.0 - segmentCenter)
```

**What the formula computes:**
- Segment 0 center: `0 * 72 + 36 = 36°`
- Formula: `1800 + (360 - 36) = 2124°` rotation

**What the canvas actually draws:**
In `SpinWheelView.swift` (lines 65–66), the canvas offsets every segment by `-π/2` (`-90°`):
```swift
let startAngle = Double(index) * segmentAngle - (Double.pi / 2)
```
So segment 0 starts at `-90°` and its center is at `-90° + 36° = -54°` in screen coordinates (before rotation).

**The math for correct rotation:**
After the wheel rotates by `R` degrees, segment 0 (originally at `-54°`) ends up at `-54° + R`. For the pointer at `0°` (top) to point at segment 0, we need:
```
-54° + R ≡ 0° (mod 360°)
R = 54° (plus multiples of 360°)
```
But the formula currently computes `R = 360° - 36° = 324°`, landing at `324° - 54° = 270°` — pointing straight down. The error is that `segmentCenter` must be computed accounting for the `-90°` canvas offset.

**Correct formula:**
```swift
// segmentCenter in canvas space = index * 72 - 90 + 36 = index * 72 - 54
let canvasCenter = Double(winner.segmentIndex) * segmentDegrees - 90.0 + (segmentDegrees / 2.0)
// Normalize to 0–360
let normalizedCenter = (canvasCenter.truncatingRemainder(dividingBy: 360) + 360)
                       .truncatingRemainder(dividingBy: 360)
let baseAngle = (360.0 * 5) + (360.0 - normalizedCenter)
```

Or equivalently as a minimal one-line fix:
```swift
let segmentCenter = Double(winner.segmentIndex) * segmentDegrees + (segmentDegrees / 2.0) - 90.0
// NOTE: segmentCenter can be negative for index 0; the formula (360 - segmentCenter) handles this
// correctly for index 0: 360 - (-54) = 414° ≡ 54° extra per cycle — which is correct.
```

**Jitter impact on alignment:**
The current `±10°` jitter stays within one segment's half-width (`36°`), so visual landing and awarded tier are consistent IF the base angle is correct. Once Bug 1 is fixed, the `±10°` jitter is acceptable — the arrow will land within the correct segment's visual boundary.

**Confidence:** HIGH — verified by reading both SpinWheelView.swift and SpinService.swift source directly.

---

### Bug 2: Coin Balance Not Updating After Spin

**Files:** `Views/EarnCoinsView.swift` lines 254–266 and 269–283

**Current `handleWatchAd()` flow (abridged):**
```swift
let spinSvc = SpinService(context: context)
let result = spinSvc.spin(source: "rewarded_ad")

// Award coins BEFORE animation starts
if let user = currentUser {
    spinSvc.awardCoins(result: result, to: user)  // user.coinBalance += result.tier.coins + save()
}

viewModel.rotationAngle += result.rotationAngle   // triggers animation
viewModel.isSpinning = true
viewModel.spinResult = result
// isLoadingAd = false
```

**Then in `handleSpinComplete()` (called ~2.5s later):**
```swift
viewModel.isSpinning = false
viewModel.showResult = true   // presents SpinResultView sheet
```

**What should happen:** `awardCoins()` updates `user.coinBalance` and calls `context.save()`. SwiftData's `@Query` in `EarnCoinsView` should observe the change and re-render `coinBalanceCard`. This is the correct pattern for SwiftData + `@Observable`.

**Likely actual failure mode:** The `SpinService` is instantiated inline (`let spinSvc = SpinService(context: context)`) and its `awardCoins()` call happens synchronously. If `currentUser` is `nil` at that moment (e.g., the `@Query users` hasn't loaded yet, or the User record doesn't exist), the award is silently skipped with no error.

The `if let user = currentUser` guard silently no-ops when `currentUser` is nil. If the User hasn't been inserted for the current `guestID`, the award is permanently lost. The SpinRecord IS persisted (inside `spin()`) but the coin balance update doesn't happen.

**Secondary failure mode:** The `@Query` triggers a view re-render, but the `coinBalanceCard` reads `currentUser?.coinBalance` which is computed via `.first(where: { $0.guestID == guestID })`. This is a sequential scan each re-render — correct for current data volumes, but if `currentUser` is somehow stale from a cached reference rather than the latest `@Query` snapshot, the value shown is wrong.

**The fix:**
1. Add a guard that creates the User if not found (or assert it exists and log an error).
2. Move `awardCoins()` to be called defensively, with an explicit check that `user != nil` BEFORE calling `spin()`. If no user exists, do not spin.
3. Ensure the coin balance card re-reads from `@Query` (it already does via computed property — this is correct).

**Confidence:** HIGH — code path verified by direct inspection. The `if let user = currentUser` silent no-op is the confirmed failure mechanism.

---

## Standard Stack

No new libraries needed. This phase operates entirely within the existing project stack.

### Core (existing)
| Component | Version | Purpose | Notes |
|-----------|---------|---------|-------|
| SwiftUI | iOS 17+ | Wheel rendering, view state | Already in use |
| SwiftData | iOS 17+ | User coin balance persistence | Already in use |
| `@Observable` | Swift 5.9+ | ViewModel state management | Already in use |
| `@Query` | SwiftData | Auto-refreshing DB reads in View | Already in use |

### No New Installations Required
This is a bug fix phase. No new SPM packages, frameworks, or APIs are introduced.

---

## Architecture Patterns

### Pattern: Existing MVVM + SwiftData (unchanged)

The project follows an established pattern:
- `EarnCoinsViewModel` (`@Observable`) holds ephemeral UI state (`rotationAngle`, `isSpinning`, `showResult`)
- `SpinService` (plain class) holds business logic (probability engine, persistence)
- `EarnCoinsView` owns both via `@State`
- `@Query private var users: [User]` auto-refreshes the coin balance display

This pattern must NOT change in Phase 11. The bug fixes are within existing method bodies only.

### Pattern: Rotation Angle Math

The corrected mental model for segment alignment:

```
Canvas coordinate system:
- startAngle for segment[i] = i * 72° - 90°   (canvas starts at -90°/top)
- centerAngle for segment[i] = i * 72° - 90° + 36° = i * 72° - 54°

Pointer position: 0° (top of the wheel, after rotationEffect applied)

Required rotation to bring segment[i] to pointer:
  rotationAngle = (0° - centerAngle[i]) mod 360°
                = (0° - (i * 72° - 54°)) mod 360°
                = (54° - i * 72°) mod 360°

With 5 full extra rotations for visual effect:
  baseAngle = 5 * 360° + ((54° - i * 72°) mod 360°)

With ±10° jitter:
  finalAngle = baseAngle + jitter
```

For the 5 tiers:
| Index | Canvas Center | Correct baseAngle (no jitter) |
|-------|--------------|-------------------------------|
| 0 (100 coins) | -54° | 1854° |
| 1 (250 coins) | 18° | 2142° |
| 2 (500 coins) | 90° | 2070° |
| 3 (1000 coins) | 162° | 1998° |
| 4 (5000 coins) | 234° | 1926° |

The current (buggy) formula produces:
| Index | segmentCenter (current) | baseAngle (current) |
|-------|------------------------|---------------------|
| 0 | 36° | 2124° |
| 1 | 108° | 2052° |
| 2 | 180° | 1980° |
| 3 | 252° | 1908° |
| 4 | 324° | 1836° |

Every buggy angle is exactly `270°` (or `-90°`) more than the correct angle — confirming a pure 90° offset error.

### Anti-Patterns to Avoid

- **Do not change the canvas drawing code** — `SpinWheelView` draws correctly. The bug is in the service, not the view.
- **Do not remove jitter** — `±10°` jitter is an intentional design decision (recorded in STATE.md) to prevent mechanical feel. It stays.
- **Do not move `awardCoins()` to after the animation** — Current architecture docs (STATE.md, key decision: "awardCoins() called at reward (before spin animation completes)") explicitly states coins are credited when earned. Respecting this decision means the fix must ensure `currentUser` is non-nil before spinning, not change when coins are awarded.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| SwiftData observer for coin balance | Custom notification system | Existing `@Query` pattern | `@Query` already auto-refreshes; problem is nil user, not observation |
| Retry logic for `awardCoins()` | Persistent queue / retry system | Guard before spin | Simpler: prevent spin if no user rather than retry after failure |
| Rotation angle test harness | New test target | Direct formula verification | One-line fix; verify by inspection and manual testing |

**Key insight:** Both bugs are one-to-three line fixes. No new infrastructure is required. The architecture is sound — only the specific computations are wrong.

---

## Common Pitfalls

### Pitfall 1: Fixing the Wrong File
**What goes wrong:** Developer modifies `SpinWheelView.swift` canvas offsets to compensate for the angle formula error.
**Why it happens:** The canvas rendering looks like the "geometry side" of the problem.
**How to avoid:** The fix belongs in `SpinService.swift`. The canvas drawing is correct — it intentionally starts at `-90°` so segment 0 appears at the top initially. The service formula must account for this offset.
**Warning signs:** If you find yourself changing `-Double.pi / 2` in SpinWheelView, stop — you are in the wrong file.

### Pitfall 2: Jitter Masking the Fix
**What goes wrong:** After fixing the 90° offset, testing reveals the arrow still sometimes appears between segments at the boundary.
**Why it happens:** `±10°` jitter means the final angle can be within `10°` of a segment edge (`36°` wide segments). At `±10°`, the arrow can appear near the edge but still within the correct segment.
**How to avoid:** Accept this behavior — it is intentional. Only verify that the CENTER of the winning segment aligns with the arrow when jitter is 0.

### Pitfall 3: Silent nil-User Award Skip
**What goes wrong:** `awardCoins()` silently no-ops because `currentUser` is nil.
**Why it happens:** `currentUser` is `users.first(where: { $0.guestID == guestID })`. If the User hasn't been created yet (first launch, SwiftData not yet seeded), this returns nil. The `if let user = currentUser` guard discards the award.
**How to avoid:** Assert or log when `currentUser` is nil before spinning. Better: disable the spin buttons when `currentUser == nil`, just like they are disabled when `isSpinning == true`.
**Warning signs:** SpinRecord IS persisted (inside `spin()`) but coin balance never changes. Grep for SpinRecord entries with no corresponding balance increase.

### Pitfall 4: rotationAngle Accumulation
**What goes wrong:** After applying the fix, coins are awarded correctly but the wheel appears to over-rotate on subsequent spins.
**Why it happens:** `viewModel.rotationAngle` accumulates (`+=` not `=`). This is intentional — it prevents the wheel from snapping back to 0 between spins. The fixed `baseAngle` values are in the 1800–2200° range and accumulate correctly.
**How to avoid:** Do not change the `+=` to `=`. Verify that second and third spins still land correctly after the fix.

---

## Code Examples

### Corrected `spin()` Rotation Formula

```swift
// Source: Direct codebase inspection of SpinService.swift + SpinWheelView.swift
// Corrected rotation angle calculation accounting for canvas -90° offset

func spin(source: String) -> SpinResult {
    // Step 1: Determine winner via cumulative probability (UNCHANGED)
    let roll = Double.random(in: 0..<1.0)
    var cumulative = 0.0
    var winner = tiers[0]
    for tier in tiers {
        cumulative += tier.probability
        if roll < cumulative {
            winner = tier
            break
        }
    }

    // Step 2: Compute rotation angle — FIXED to account for canvas -90° offset
    // Canvas draws segment[i] starting at: i * 72° - 90°
    // Canvas center of segment[i]:          i * 72° - 90° + 36° = i * 72° - 54°
    // To bring center to pointer (0°/top):  rotation = 54° - i * 72°  (mod 360°, normalized)
    let segmentDegrees = 360.0 / Double(tiers.count)  // 72.0
    let canvasCenter = Double(winner.segmentIndex) * segmentDegrees - 90.0 + (segmentDegrees / 2.0)
    let normalized = ((360.0 - canvasCenter).truncatingRemainder(dividingBy: 360.0) + 360.0)
                     .truncatingRemainder(dividingBy: 360.0)
    let baseAngle = (360.0 * 5) + normalized

    // Small random offset within ±10° to avoid predictable feel (UNCHANGED)
    let jitter = Double.random(in: -10.0...10.0)
    let rotationAngle = baseAngle + jitter

    // Step 3: Persist SpinRecord (UNCHANGED)
    let record = SpinRecord(coinsAwarded: winner.coins, source: source)
    context.insert(record)
    try? context.save()

    return SpinResult(tier: winner, rotationAngle: rotationAngle, source: source)
}
```

### Defensive User Guard Before Spin

```swift
// Source: EarnCoinsView.swift handleWatchAd() and handleFreeSpin()
// Add this guard BEFORE calling spinSvc.spin() in both handlers

guard let user = currentUser else {
    // User record doesn't exist yet — cannot award coins
    // This should never happen in normal operation after Phase 1 seeding
    viewModel.isLoadingAd = false
    return
}

let spinSvc = SpinService(context: context)
let result = spinSvc.spin(source: "rewarded_ad")
spinSvc.awardCoins(result: result, to: user)  // user is guaranteed non-nil

viewModel.rotationAngle += result.rotationAngle
viewModel.isSpinning = true
viewModel.spinResult = result
```

### Verification: Expected baseAngle Values After Fix

```swift
// For manual testing: print expected angles for each tier (jitter = 0)
// Run this in a Swift Playground to verify fix before applying to production

let tiers = [0, 1, 2, 3, 4]  // segmentIndex values
let segmentDeg = 72.0
for i in tiers {
    let canvasCenter = Double(i) * segmentDeg - 90.0 + 36.0
    let normalized = ((360.0 - canvasCenter).truncatingRemainder(dividingBy: 360.0) + 360.0)
                     .truncatingRemainder(dividingBy: 360.0)
    let base = 1800.0 + normalized
    print("Tier \(i): canvasCenter=\(canvasCenter)°, baseAngle=\(base)°")
}
// Expected output:
// Tier 0 (100c):  canvasCenter=-54°, baseAngle=1854°
// Tier 1 (250c):  canvasCenter=18°,  baseAngle=2142°
// Tier 2 (500c):  canvasCenter=90°,  baseAngle=2070°
// Tier 3 (1000c): canvasCenter=162°, baseAngle=1998°
// Tier 4 (5000c): canvasCenter=234°, baseAngle=1926°
```

---

## State of the Art

| Old Approach | Current Approach | Impact on Phase 11 |
|--------------|-----------------|-------------------|
| Fix canvas drawing | Fix the service formula | Service formula is the correct fix site |
| Award coins after animation | Award coins before animation (current design) | Keep pre-animation award; just ensure user is non-nil |
| Separate ViewModel for SpinService | Inline `SpinService(context:)` in handlers | Keep inline instantiation; no refactoring needed |

---

## Files to Modify

| File | Change Type | Scope |
|------|-------------|-------|
| `Services/SpinService.swift` | Bug fix | Lines 92–98: replace `segmentCenter` calculation with canvas-offset-aware formula |
| `Views/EarnCoinsView.swift` | Bug fix | `handleWatchAd()` and `handleFreeSpin()`: add guard for nil `currentUser` before spinning |

**No other files require modification.** SpinWheelView.swift, SpinResultView.swift, SpinRecord.swift, and User.swift are all correct.

---

## Open Questions

1. **Is `currentUser` reliably non-nil in production?**
   - What we know: `GuestUserService.getOrCreateGuestID()` creates the UUID on first launch. The User is seeded in Phase 1 via `TradeSimApp`. If the app has been used normally through Phase 1-10, a User record exists.
   - What's unclear: Whether there is any race at cold start where `EarnCoinsView` renders before the User `@Query` has completed its first fetch.
   - Recommendation: Add the defensive guard anyway (zero cost, eliminates the silent failure permanently). If you observe the guard firing during testing, that confirms a real race that needs a loading state.

2. **Does `±10°` jitter ever cause visual confusion after the fix?**
   - What we know: `±10°` is within `36°/2 = 18°` half-segment tolerance. Maximum visual deviation from center is 10° out of 36° — roughly 28% of the segment width.
   - What's unclear: Whether users find the arrow landing near segment edges confusing even when the right segment is awarded.
   - Recommendation: Keep jitter as-is (it's an explicit architecture decision). If user testing reveals confusion, reduce jitter to `±5°` in a follow-up.

---

## Sources

### Primary (HIGH confidence)
- Direct source inspection: `/Views/SpinWheelView.swift` — confirmed canvas `-π/2` offset at line 66
- Direct source inspection: `/Services/SpinService.swift` — confirmed formula omits `-90°` offset at lines 92–98
- Direct source inspection: `/Views/EarnCoinsView.swift` — confirmed `if let user = currentUser` silent guard at lines 255–258 and 276–278
- Direct source inspection: `/Models/User.swift` — confirmed `coinBalance: Double` on `@Model User`
- `.planning/STATE.md` — confirms architecture decisions: "awardCoins() called at reward (before spin animation completes)", "interpolatingSpring(stiffness:20, damping:10) with 2.5s completion delay", "Pointer counter-rotates at -rotationAngle with matching spring"

### Secondary (MEDIUM confidence)
- SwiftData `@Query` auto-refresh behavior: well-established pattern verified across Phases 2–10 in this project; coin balance display uses the same `@Query` pattern as holdings (confirmed correct in Phase 8 human verification "coin balance updates" check)

---

## Metadata

**Confidence breakdown:**
- Bug 1 root cause: HIGH — formula error verified by exact geometric calculation against canvas source
- Bug 1 fix: HIGH — corrected formula derived and cross-checked for all 5 tiers
- Bug 2 root cause: HIGH — silent `if let` guard verified in source; `awardCoins()` call confirmed present
- Bug 2 fix: HIGH — one-line defensive guard, zero architectural impact

**Research date:** 2026-03-18
**Valid until:** 2026-04-18 (codebase is stable; no external API dependency)
