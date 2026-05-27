import SwiftUI
import AudioToolbox

// MARK: - SpinResultView

/// Full-screen overlay celebrating a spin result.
/// Shows tier name, coins awarded, and a "Collect" button.
/// Plays a system coin sound on appear.
///
/// Displayed via .sheet or .overlay from EarnCoinsView when showResult == true.
struct SpinResultView: View {

    // MARK: - Inputs

    let result: SpinResult
    let onDismiss: () -> Void

    // MARK: - Animation State

    @State private var scale: CGFloat = 0.5

    // MARK: - Body

    var body: some View {
        ZStack {
            // Semi-transparent background
            Color.black.opacity(0.75)
                .ignoresSafeArea()

            // Celebration card
            VStack(spacing: 20) {
                Text("🎉 You won!")
                    .font(.largeTitle)
                    .bold()
                    .foregroundStyle(.white)

                Text(result.tier.label)
                    .font(.title)
                    .foregroundStyle(.yellow)

                Text("+\(Int(result.tier.coins)) coins")
                    .font(.title2)
                    .foregroundStyle(.green)

                Button("Collect") {
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(.systemGray6).opacity(0.95))
                    .shadow(radius: 20)
            )
            .scaleEffect(scale)
        }
        .onAppear {
            // Animate card from 0.5x → 1.0x with spring on appear
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                scale = 1.0
            }
            // System sound 1057 = "payment_success.caf" — coin/success tone
            // Fallback: 1025 (key click) if 1057 produces no output on a given device
            AudioServicesPlaySystemSound(1057)
        }
    }
}

// MARK: - Preview

#Preview {
    let tier = SpinTier("500 Coins", 500, 0.20, 2)
    let result = SpinResult(tier: tier, rotationAngle: 1836.0, source: "rewarded_ad")
    SpinResultView(result: result, onDismiss: {})
}
