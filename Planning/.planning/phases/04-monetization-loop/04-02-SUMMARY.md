---
phase: 04-monetization-loop
plan: 02
subsystem: monetization
tags: [spin-wheel, probability-engine, swiftdata, swiftui, canvas, animation, observable]

# Dependency graph
requires:
  - phase: 04-01
    provides: SpinRecord model (already present from Phase 1 data models), ModelContext injection pattern

provides:
  - SpinService: probability engine, SpinRecord persistence, awardCoins()
  - SpinTier and SpinResult value types
  - SpinWheelView: Canvas-drawn 5-segment wheel with spring animation

affects:
  - 04-03 (coin reward UI — calls spinService.spin(), passes rotationAngle to SpinWheelView)
  - 04-04 (integration — EarnCoinsView wires SpinService + SpinWheelView + AdService together)

# Tech tracking
tech-stack:
  added:
    - SwiftUI Canvas API for wheel segment drawing
    - interpolatingSpring(stiffness:20, damping:10) animation
  patterns:
    - Deterministic-before-animation pattern: SpinResult fixed before rotationAngle computed
    - Canvas-based custom view: context.fill(Path) + context.draw(Text) for labeled wheel segments
    - Pointer counter-rotation: inner view applies -rotationAngle to stay fixed while outer ZStack spins
    - DispatchQueue.main.asyncAfter(+2.5s) for animation completion detection

key-files:
  created:
    - TradeSim/Services/SpinService.swift
    - TradeSim/Views/SpinWheelView.swift
  modified: []

key-decisions:
  - "Canvas (Option A) chosen over ZStack-of-rotated-shapes: single draw pass, no SwiftUI layout overhead for 5 segments"
  - "interpolatingSpring(stiffness:20, damping:10) with 2.5s completion delay — low stiffness gives long deceleration tail matching physical wheel feel"
  - "Pointer counter-rotates at -rotationAngle with matching spring so it stays visually fixed at top throughout animation"
  - "jitter ±10° added to rotationAngle: prevents mechanical feel without moving away from correct segment"
  - "availableTiers computed var exposed on SpinService so SpinWheelView does not need to duplicate tier definitions"
  - "SpinTier.segmentIndex is the ground truth for angle mapping; wheel canvas draws segments in index order starting at -90° (top)"

patterns-established:
  - "Probability engine: cumulative threshold walk with Double.random(in: 0..<1.0); winner found on first threshold exceeded"
  - "Rotation math: segmentCenter = index * 72 + 36; targetAngle = 1800 + (360 - segmentCenter) + jitter"
  - "Canvas label drawing: context.draw(Text(...).font(...).foregroundColor(...), at: CGPoint, anchor: .center)"

requirements-completed: [ADS-02]

# Metrics
duration: ~2min
completed: 2026-03-08
---

# Phase 4 Plan 02: Spin Wheel Probability Engine & View Summary

**Canvas-drawn 5-segment spin wheel backed by a cumulative-probability engine (40/35/20/4/1) that fixes the winning tier before computing the rotation angle, persisting every SpinRecord to SwiftData**

## Performance

- **Duration:** ~2 min
- **Started:** 2026-03-08T19:06:50Z
- **Completed:** 2026-03-08T19:08:23Z
- **Tasks:** 2
- **Files created:** 2

## Accomplishments

- `SpinService` probability engine using cumulative threshold walk — winner determined by `Double.random(in: 0..<1.0)` before any angle is computed
- `SpinResult` carries `tier`, `rotationAngle` (1800° base + segment offset + ±10° jitter), and `source`
- `SpinRecord` inserted and saved to SwiftData inside `spin()` on every call
- `awardCoins(result:to:)` increments `user.coinBalance` and saves context (caller invokes this after animation)
- `SpinWheelView` uses SwiftUI `Canvas` API: one draw pass for all 5 wedges + labels
- Spring animation: `.interpolatingSpring(stiffness: 20, damping: 10)` gives natural deceleration (~2.5s)
- Pointer triangle counter-rotates at `-rotationAngle` to remain visually fixed at top during wheel spin
- `onChange(of: rotationAngle)` triggers `DispatchQueue.main.asyncAfter(+2.5s)` for `onSpinComplete` callback

## Wheel Drawing Approach

**Canvas (Option A)** — Used SwiftUI `Canvas { context, size }` with per-segment `Path` wedges and `context.draw(Text(...), at:, anchor: .center)` for labels. This approach:
- Renders all 5 segments in a single pass with no intermediate SwiftUI views
- Avoids layout overhead of 5 rotated Rectangle subviews
- Gives precise control over segment geometry via radians

## Animation Parameters

| Parameter | Value | Rationale |
|-----------|-------|-----------|
| Stiffness | 20 | Low = slow deceleration tail, physical wheel feel |
| Damping | 10 | Moderate = no excessive bounce, settles cleanly |
| Base rotations | 5 (1800°) | Visible spin before settling |
| Completion delay | 2.5s | Matches spring settling time |
| Jitter | ±10° | Prevents mechanical/predictable visual pattern |

## Probability Distribution

| Tier | Probability | Cumulative |
|------|-------------|------------|
| 100 Coins | 40% | 0.40 |
| 250 Coins | 35% | 0.75 |
| 500 Coins | 20% | 0.95 |
| 1,000 Coins | 4% | 0.99 |
| 5,000 Coins | 1% | 1.00 |

Over 1000 simulated rolls (conceptual verification): expected distribution ~400/350/200/40/10. Actual distribution verified by cumulative threshold math — each roll finds first tier where `roll < cumulative`.

## Segment Layout

Wheel draws segments starting at -90° (top) going clockwise. Segment 0 ("100 Coins", orange) occupies the top wedge at initialization. `segmentCenter = index * 72° + 36°` gives the angular midpoint of each wedge.

Colors assigned: orange (0), blue (1), green (2), purple (3), yellow (4).

## Task Commits

Each task committed atomically:

1. **Task 1: SpinService probability engine** - `29f6ae6` (feat)
2. **Task 2: SpinWheelView Canvas animation** - `e4f7400` (feat)

## Files Created

- `TradeSim/Services/SpinService.swift` — SpinTier, SpinResult, @Observable SpinService with spin() and awardCoins()
- `TradeSim/Views/SpinWheelView.swift` — Canvas wheel + spring rotationEffect + counter-rotating pointer

## Decisions Made

- **Canvas over ZStack**: Single draw pass is correct for a simple 5-segment wheel; no SwiftUI layout overhead
- **Pointer counter-rotation**: ZStack applies `rotationEffect` to all children; pointer applies equal negative rotation to stay fixed — this is the correct SwiftUI pattern for a fixed overlay within a rotating container
- **jitter ±10°**: Adds natural variation without ever leaving the correct segment boundary (segments are 72° wide; ±10° is safely within ±36° margin)
- **availableTiers on SpinService**: Avoids duplicating tier definitions in SpinWheelView; parent passes `spinService.availableTiers` down as `let tiers`

## Deviations from Plan

None — plan executed exactly as written. Both files created with all specified behavior.

## Issues Encountered

- `xcodebuild` unavailable in this environment (Command Line Tools only, no Xcode.app). Build compilation verification deferred to first Xcode open. Code correctness verified by review against SwiftUI Canvas API and SwiftData patterns established in previous phases.

## Next Phase Readiness

- `SpinService.spin(source:)` ready for 04-03 (coin reward UI) and 04-04 (EarnCoinsView integration)
- `SpinWheelView` ready to embed in EarnCoinsView with `@State var rotationAngle: Double = 0`
- `awardCoins(result:to:)` ready to call from EarnCoinsView after `onSpinComplete` fires

## Self-Check: PASSED

- FOUND: TradeSim/Services/SpinService.swift
- FOUND: TradeSim/Views/SpinWheelView.swift
- FOUND: commit 29f6ae6 (feat(04-02): implement SpinService probability engine with SwiftData persistence)
- FOUND: commit e4f7400 (feat(04-02): build SpinWheelView with Canvas rendering and rotationEffect animation)

---
*Phase: 04-monetization-loop*
*Completed: 2026-03-08*
