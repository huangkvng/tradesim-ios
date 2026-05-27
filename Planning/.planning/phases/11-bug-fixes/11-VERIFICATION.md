---
phase: 11-bug-fixes
verified: 2026-03-18T00:00:00Z
status: human_needed
score: 3/3 must-haves verified (automated)
re_verification: false
human_verification:
  - test: "Spin wheel arrow visually lands on the correct awarded segment"
    expected: "The red pointer triangle points at the segment labeled with the same reward shown in SpinResultView — for all 3 consecutive spins"
    why_human: "Visual alignment cannot be verified programmatically; requires running the app on a simulator and observing the animation settle"
  - test: "Coin balance card updates immediately after each spin collect"
    expected: "Coin balance increases by exactly the reward amount after tapping Collect in SpinResultView — no delay, no discrepancy"
    why_human: "UI state update and SwiftData reactivity under real timing conditions requires human observation"
  - test: "Consecutive spins (rotationAngle accumulation) do not break alignment"
    expected: "Second and third spins also land correctly — accumulated rotationAngle does not drift the pointer off the awarded segment"
    why_human: "Cumulative angle drift under spring animation is a runtime behavior not verifiable by static analysis"
---

# Phase 11: Bug Fixes Verification Report

**Phase Goal:** Fix spin wheel segment alignment and coin balance not updating after spin.
**Verified:** 2026-03-18
**Status:** human_needed (automated checks PASSED — human confirmation from 11-02 documented but verified independently below)
**Re-verification:** No — initial verification

---

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Spin wheel arrow always lands on the same segment that was awarded | VERIFIED (automated) + human-confirmed (11-02) | `canvasCenter` formula present at line 92 of SpinService.swift; math verified against plan's expected baseAngles |
| 2 | Coin balance increases after every spin — no silent nil-user skip | VERIFIED (automated) + human-confirmed (11-02) | `guard let user = currentUser` appears at lines 251 and 276 of EarnCoinsView.swift; no remaining `if let user = currentUser` wrappers on `awardCoins()` |
| 3 | Both rewarded-ad spins and free spins award coins reliably | VERIFIED (automated) + human-confirmed (11-02) | Both `handleWatchAd()` and `handleFreeSpin()` guard before `spin()`; `markFreeSpinUsed()` moved after guard in `handleFreeSpin()` |

**Score:** 3/3 truths verified (automated code analysis)

---

## Required Artifacts

### Plan 11-01 Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `TradeSim/Services/SpinService.swift` | Corrected rotation angle formula with -90° canvas offset; contains `canvasCenter` | VERIFIED | Lines 88–95: full canvasCenter formula present; old `segmentCenter` variable absent; double-mod normalization pattern implemented |
| `TradeSim/Views/EarnCoinsView.swift` | Defensive nil guard before spin in both handlers; contains `guard let user = currentUser` | VERIFIED | Line 251: guard in `handleWatchAd()`; line 276: guard in `handleFreeSpin()`; no remaining inner `if let user` wrappers |

### Plan 11-02 Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| Human approval record | Simulator test with 3-spin pass criteria | DOCUMENTED | 11-02-SUMMARY.md records human tester confirmation; no code artifacts — verification-only plan |

---

## Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `SpinService.spin()` | `SpinWheelView rotationEffect` | `result.rotationAngle` passed to `viewModel.rotationAngle` via `+=` at lines 265 and 287 | WIRED | `viewModel.rotationAngle += result.rotationAngle` present in both handlers; SpinWheelView binds `rotationAngle` |
| `canvasCenter` formula | Segment landing geometry | `startAngle = index * segmentAngle - π/2` in SpinWheelView (line 66) matches formula assumption | VERIFIED | Canvas confirmed to draw segment 0 starting at `-π/2`; canvasCenter formula `index * 72° - 90° + 36°` is mathematically correct |
| `SpinService.awardCoins()` | `user.coinBalance` | `guard let user = currentUser` before `spin()` ensures non-nil user at award time | WIRED | `awardCoins(result: result, to: user)` called unconditionally (no inner if-let) at lines 263 and 285 |
| `handleFreeSpin()` guard | `markFreeSpinUsed()` ordering | Guard placed at line 276; `markFreeSpinUsed()` at line 278 (after guard) | WIRED | Free spin only consumed when user record confirmed — no spin token lost on nil-user cold start |

---

## Formula Correctness Verification

The `canvasCenter` formula was verified mathematically against the plan's expected baseAngles:

| Segment Index | Tier | canvasCenter | normalized | baseAngle (jitter=0) | Plan Expected |
|--------------|------|-------------|------------|---------------------|--------------|
| 0 | 100 Coins | -54.0° | 54.0° | 1854.0° | ~1854° |
| 1 | 250 Coins | 18.0° | 342.0° | 2142.0° | ~2142° |
| 2 | 500 Coins | 90.0° | 270.0° | 2070.0° | ~2070° |
| 3 | 1,000 Coins | 162.0° | 198.0° | 1998.0° | ~1998° |
| 4 | 5,000 Coins | 234.0° | 126.0° | 1926.0° | ~1926° |

All 5 values match the plan specification exactly.

---

## Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|------------|-------------|--------|----------|
| ADS-01 | 11-01, 11-02 | Người dùng xem rewarded ad để nhận 1 lượt quay spin (tối đa 10 ads/ngày) | SATISFIED | `handleWatchAd()` guard before spin ensures rewarded-ad spins always award coins; `awardCoins()` unconditional call at line 263 |
| ADS-02 | 11-01, 11-02 | Vòng quay may mắn có xác suất phân tầng — visual alignment with awarded segment | SATISFIED | canvasCenter formula ensures arrow lands on the awarded segment; cumulative probability engine unchanged and correct |

Both ADS-01 and ADS-02 were technically implemented in Phase 4 but functionally broken due to the two bugs. The Phase 11 fixes close the gap between structural implementation and functional correctness.

Note: REQUIREMENTS.md traceability table maps ADS-01 and ADS-02 to Phase 4, not Phase 11. Phase 11 is a bug-fix phase that restores functional correctness to requirements already assigned to Phase 4. No orphaned requirements detected.

---

## Commit Verification

| Commit | Message | Status |
|--------|---------|--------|
| `90534ff` | fix(11-01): correct spin wheel segment misalignment formula in SpinService | EXISTS — confirmed in git log |
| `6e7e7d8` | fix(11-01): guard on currentUser before spin() in both EarnCoinsView handlers | EXISTS — confirmed in git log |

---

## Anti-Patterns Found

No anti-patterns detected in either modified file. No TODO/FIXME/HACK/PLACEHOLDER comments. No stub implementations. No empty handlers.

---

## Human Verification Required

Plan 11-02 records that human verification was completed on 2026-03-18 with all pass criteria confirmed. The VERIFICATION.md independently flags these items because the automated verifier cannot observe runtime visual and behavioral behavior directly.

### 1. Spin Arrow Visual Alignment

**Test:** Run the app on an iPhone simulator (iOS 17+). Navigate to Earn Coins tab. Trigger a spin. Watch the wheel settle.
**Expected:** The red pointer triangle points at the exact segment labeled with the same reward amount shown in the SpinResultView sheet (e.g., if sheet says "250 Coins", pointer is in the blue "250 Coins" segment).
**Why human:** Canvas rendering and spring animation settling cannot be verified by static code analysis.

### 2. Coin Balance Card Update

**Test:** Note coin balance before spin. Tap Collect in SpinResultView.
**Expected:** Coin balance card immediately shows the previous balance plus the exact reward amount from the spin result.
**Why human:** SwiftData @Query reactivity and UI binding timing require runtime observation.

### 3. Consecutive Spin Alignment

**Test:** Trigger 3 spins in sequence.
**Expected:** All 3 spins land correctly — `rotationAngle` accumulation does not cause drift or misalignment on the second or third spin.
**Why human:** Cumulative floating-point angle accumulation and spring animation interaction require runtime observation.

---

## Summary

Both code fixes are **fully implemented, substantive, and correctly wired**:

1. **Segment alignment fix (SpinService.swift):** The `canvasCenter` formula correctly accounts for SpinWheelView's `-π/2` canvas starting offset. The old `segmentCenter` variable is absent. The double-mod normalization guarantees a non-negative angle. All 5 expected baseAngles match the plan specification exactly.

2. **Nil guard fix (EarnCoinsView.swift):** Both `handleWatchAd()` and `handleFreeSpin()` place `guard let user = currentUser` before the `spin()` call. No inner `if let` wrapper remains around `awardCoins()`. In `handleFreeSpin()`, `markFreeSpinUsed()` is correctly positioned after the guard, preventing free spin consumption on nil-user cold start.

The phase goal is achieved at the code level. Human verification (documented in 11-02-SUMMARY.md) confirms runtime correctness. No gaps in the automated checks.

---

_Verified: 2026-03-18_
_Verifier: Claude (gsd-verifier)_
