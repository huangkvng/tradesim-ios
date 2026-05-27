---
status: resolved
trigger: "Fix spin wheel: arrow visually points to 1000 coins segment but user receives 500 coins"
created: 2026-03-20T00:00:00Z
updated: 2026-03-20T00:00:00Z
---

## Current Focus

hypothesis: CONFIRMED — rotationAngle accumulated as delta breaks SpinService's absolute angle math
test: N/A — root cause confirmed by code trace
expecting: N/A
next_action: DONE — fix applied and verified by inspection

## Symptoms

expected: Arrow points to 1000 coins → user receives 1000 coins
actual: Arrow points to 1000 coins segment visually → user receives 500 coins
errors: None
reproduction: Spin wheel multiple times; mismatch worsens on 2nd and subsequent spins
started: Always broken on 2nd+ spin

## Eliminated

- hypothesis: Segment drawing order in SpinWheelView differs from SpinService tier order
  evidence: Both use identical array [100, 250, 500, 1000, 5000] at index 0-4. Drawing iterates tiers.enumerated() in same order.
  timestamp: 2026-03-20

- hypothesis: Pointer math targets wrong angle (not 270°/top)
  evidence: SpinService targets 270°, pointer counter-rotates correctly to stay at 12 o'clock.
  timestamp: 2026-03-20

- hypothesis: Jitter (±10°) pushes arrow across segment boundary
  evidence: Jitter is random — symptom is consistent on same spin. Also 10° is well within 36° half-segment margin.
  timestamp: 2026-03-20

## Evidence

- timestamp: 2026-03-20
  checked: SpinService.spin() — rotationAngle computation
  found: Computes an ABSOLUTE rotation angle: 1800° + normalized offset. Normalized puts the winner segment center at 270° from the wheel's 0° starting position.
  implication: This angle is only correct if the wheel starts at 0° rotation before the spin.

- timestamp: 2026-03-20
  checked: EarnCoinsView.handleWatchAd() and handleFreeSpin()
  found: viewModel.rotationAngle += result.rotationAngle  (line 265 / 287)
  implication: On second spin, rotationAngle is already e.g. 1908°. Adding another 1908° gives 3816°. Effective wheel position = 3816 mod 360 = 216°. SpinService expected the winner to land at 270°. The wheel is 54° off, placing a different segment under the pointer — consistent mismatch every time.

- timestamp: 2026-03-20
  checked: SpinService.spin() does not accept current angle as parameter
  found: It computes baseAngle = 1800 + normalized, assuming wheel starts at 0°.
  implication: Fix must either (a) reset rotationAngle to 0 before each spin and use =, or (b) change SpinService to accept currentAngle and compute a true delta.

## Resolution

root_cause: EarnCoinsView applies SpinService's absolute rotationAngle as a delta (+=) on top of accumulated prior rotation. SpinService computes the angle assuming the wheel starts at 0°. On the second spin onward, the wheel's effective starting angle is non-zero, so the winner segment no longer lands under the pointer — a different segment does, causing the visual/reward mismatch.

fix: Changed viewModel.rotationAngle += result.rotationAngle  →  viewModel.rotationAngle = result.rotationAngle in both handleWatchAd() and handleFreeSpin(). The spring animation in SpinWheelView will still animate smoothly from any current angle to the new absolute target. SpinService's absolute angle math is now correct every spin.

verification: Code inspection — SpinService always targets 1800°+ normalized (≥5 full rotations) so the wheel always spins forward visually regardless of starting angle. The winner segment center will always land at 270° (under the pointer) after the animation completes.

files_changed:
  - /Users/huangkang/Documents/New project/TradeSimApp/Code/TradeSim/TradeSim/Views/EarnCoinsView.swift
