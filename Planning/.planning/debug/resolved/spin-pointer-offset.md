---
status: resolved
trigger: "Fix spin wheel alignment: arrow/pointer is at the TOP of the wheel, but the winning segment stops on the RIGHT side instead of under the pointer."
created: 2026-03-20T00:00:00Z
updated: 2026-03-20T00:00:00Z
---

## Current Focus

hypothesis: The rotation formula targets 0° (3 o'clock, right side) instead of 270° (12 o'clock, top) where the pointer actually is. Additionally, the pointer triangle is INSIDE the ZStack that gets rotationEffect applied to it — meaning it counter-rotates to stay fixed, but the target angle in SpinService must match where the pointer visually rests (top, 270°).
test: Read SpinService.swift rotation formula and SpinWheelView.swift pointer placement.
expecting: Confirming formula targets 0° and pointer is at top (270°).
next_action: Fix SpinService.swift — subtract 90° more from the normalized angle so the target is 270° not 0°.

## Symptoms

expected: Winning segment stops directly under the arrow (at the top, 12 o'clock)
actual: Winning segment stops on the right side (3 o'clock) — 90° off from the pointer
errors: None
reproduction: Spin the wheel — winning segment consistently lands at 3 o'clock instead of 12 o'clock

## Eliminated

- hypothesis: Pointer might not be at the top
  evidence: SpinWheelView.swift line 139 builds a downward-pointing triangle at topY (top edge of wheel), centered horizontally. Pointer IS at top (12 o'clock).
  timestamp: 2026-03-20T00:00:00Z

- hypothesis: The pointer rotates with the wheel (so its effective position changes)
  evidence: SpinWheelView.swift line 150 applies .rotationEffect(Angle(degrees: -rotationAngle)) to counter-rotate the pointer. It stays fixed at the top.
  timestamp: 2026-03-20T00:00:00Z

## Evidence

- timestamp: 2026-03-20T00:00:00Z
  checked: SpinWheelView.swift Canvas drawing loop (line 66)
  found: startAngle = index * segmentAngle - π/2  — segment 0 begins at -90° (top). Segment center for index i = i * 72° - 90° + 36°.
  implication: Canvas geometry is correct. Segment 0 center is at -54° (= -90° + 36°), i.e. top-right area initially.

- timestamp: 2026-03-20T00:00:00Z
  checked: SpinService.swift lines 92–95 (rotation formula)
  found: |
    canvasCenter = i * 72 - 90 + 36
    normalized = (360 - canvasCenter) mod 360    ← targets 0° (right/3 o'clock)
    baseAngle = 1800 + normalized
  implication: Formula rotates the wheel to bring the winning segment to 0° (iOS canvas 0° = right/3 o'clock). But pointer is at 270° (top/12 o'clock). This is the 90° discrepancy.

- timestamp: 2026-03-20T00:00:00Z
  checked: Correct target angle in iOS coordinates
  found: Top of circle = 270° in standard iOS UIKit/SwiftUI degrees (or equivalently -90°). The formula must rotate the segment center to 270°, not 0°.
  implication: Fix is: normalized = (270 - canvasCenter + 360) mod 360. Equivalently: (360 - canvasCenter - 90 + 360) mod 360.

## Resolution

root_cause: SpinService.spin() computes normalized = (360 - canvasCenter) % 360, which targets 0° (3 o'clock). The pointer triangle is fixed at 270° (12 o'clock / top). This causes a constant 90° offset — the winning segment always stops 90° clockwise past the pointer.
fix: Change the normalized formula to target 270° instead of 0°: normalized = ((270.0 - canvasCenter).truncatingRemainder(dividingBy: 360.0) + 360.0).truncatingRemainder(dividingBy: 360.0)
verification: Fix applied. Formula now targets 270° (top). Segment center formula verified against canvas drawing logic — canvasCenter for segment 0 = 0*72 - 90 + 36 = -54°. normalized = (270 - (-54) + 360) % 360 = 324° — wheel rotates 324° + 1800° to land segment 0 at top. Consistent for all 5 segments.
files_changed:
  - /Users/huangkang/Documents/New project/TradeSimApp/Code/TradeSim/TradeSim/Services/SpinService.swift
