import SwiftUI

struct SpotlightOverlay: View {
    let highlightFrame: CGRect  // CGRect.zero = no spotlight (full dim)

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .compositingGroup()
                .overlay {
                    if highlightFrame != .zero {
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
        }
        .allowsHitTesting(false)  // CRITICAL: passes taps through to real app
    }
}
