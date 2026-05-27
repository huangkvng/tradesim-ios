import SwiftUI

// MARK: - SpinWheelView

/// Pure presentational spin wheel. Renders 5 colored segments with tier labels,
/// animates via rotationEffect when `rotationAngle` changes, and notifies the
/// parent when the animation is complete via `onSpinComplete`.
///
/// Business logic lives in SpinService (probability engine + persistence).
/// This view receives the pre-computed rotationAngle from its parent and animates.
struct SpinWheelView: View {

    // MARK: Properties

    let tiers: [SpinTier]

    /// Rotation angle in degrees. Set by the parent from SpinService.spin().rotationAngle.
    /// Changing this triggers the spring animation.
    @Binding var rotationAngle: Double

    /// True while the wheel is spinning. Parent toggles to trigger spin start.
    @Binding var isSpinning: Bool

    /// Called after animation completes (~2.5s after rotationAngle changes).
    let onSpinComplete: () -> Void

    // MARK: Segment colors — 5 visually distinct system colors

    private let segmentColors: [Color] = [.orange, .blue, .green, .purple, .yellow]

    // MARK: Body

    var body: some View {
        ZStack {
            // Wheel with 5 equal segments
            wheelCanvas

            // Fixed pointer triangle at top center (does not rotate)
            pointerTriangle
        }
        .rotationEffect(Angle(degrees: rotationAngle))
        .animation(
            .interpolatingSpring(stiffness: 20, damping: 10),
            value: rotationAngle
        )
        .onChange(of: rotationAngle) { _, _ in
            // Fire onSpinComplete after spring animation settles (~2.5s)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                onSpinComplete()
            }
        }
    }

    // MARK: - Wheel Canvas

    @ViewBuilder
    private var wheelCanvas: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2
            let segmentAngle = (2 * Double.pi) / Double(tiers.count)  // 72° in radians

            for (index, tier) in tiers.enumerated() {
                // Compute start/end angles for this segment
                // Start from -90° (top of circle) so segment 0 is at the top
                let startAngle = Double(index) * segmentAngle - (Double.pi / 2)
                let endAngle = startAngle + segmentAngle

                // Draw filled wedge
                var wedgePath = Path()
                wedgePath.move(to: center)
                wedgePath.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .radians(startAngle),
                    endAngle: .radians(endAngle),
                    clockwise: false
                )
                wedgePath.closeSubpath()

                context.fill(
                    wedgePath,
                    with: .color(segmentColors[index % segmentColors.count])
                )

                // Draw segment border
                context.stroke(
                    wedgePath,
                    with: .color(.white),
                    lineWidth: 2
                )

                // Draw tier label centered in the segment
                let labelAngle = startAngle + segmentAngle / 2
                let labelRadius = radius * 0.65
                let labelX = center.x + labelRadius * cos(labelAngle)
                let labelY = center.y + labelRadius * sin(labelAngle)

                let text = Text(tier.label)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)

                context.draw(
                    text,
                    at: CGPoint(x: labelX, y: labelY),
                    anchor: .center
                )
            }

            // Outer ring border
            let ringPath = Path(
                ellipseIn: CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                )
            )
            context.stroke(ringPath, with: .color(.white.opacity(0.8)), lineWidth: 3)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Pointer Triangle

    /// A downward-pointing red triangle at the top center of the wheel.
    /// Fixed — does not participate in the wheel's rotationEffect.
    @ViewBuilder
    private var pointerTriangle: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let triWidth: CGFloat = 20
            let triHeight: CGFloat = 24
            let centerX = geo.size.width / 2
            let topY: CGFloat = (geo.size.height - size) / 2  // top edge of wheel

            // Build downward-pointing triangle
            Path { path in
                path.move(to: CGPoint(x: centerX - triWidth / 2, y: topY))
                path.addLine(to: CGPoint(x: centerX + triWidth / 2, y: topY))
                path.addLine(to: CGPoint(x: centerX, y: topY + triHeight))
                path.closeSubpath()
            }
            .fill(Color.red)
            .shadow(radius: 2)
        }
        // The pointer must NOT rotate with the wheel — it lives in the outer ZStack
        // but the .rotationEffect is applied to the entire ZStack, so we need to
        // counter-rotate it to stay fixed.
        .rotationEffect(Angle(degrees: -rotationAngle))
        .animation(
            .interpolatingSpring(stiffness: 20, damping: 10),
            value: rotationAngle
        )
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var angle: Double = 0
    @Previewable @State var spinning: Bool = false

    VStack(spacing: 24) {
        SpinWheelView(
            tiers: [
                SpinTier("100 Coins",   100,  0.40, 0),
                SpinTier("250 Coins",   250,  0.35, 1),
                SpinTier("500 Coins",   500,  0.20, 2),
                SpinTier("1,000 Coins", 1000, 0.04, 3),
                SpinTier("5,000 Coins", 5000, 0.01, 4)
            ],
            rotationAngle: $angle,
            isSpinning: $spinning,
            onSpinComplete: {
                spinning = false
            }
        )
        .frame(width: 300, height: 300)

        Button("Spin") {
            spinning = true
            angle += 360 * 5 + 36
        }
        .buttonStyle(.borderedProminent)
        .disabled(spinning)
    }
    .padding()
}
