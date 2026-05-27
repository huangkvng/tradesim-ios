import SwiftUI

struct TutorialStepView: View {
    let step: TutorialStep
    /// When true (only for the .chooseAsset step), shows a loading spinner instead of the
    /// Next button while MarketDataService loads prices. Clears reactively when prices arrive.
    var isWaitingForMarketData: Bool = false
    let onNext: () -> Void
    let onSkip: () -> Void

    // 1-based display index derived from rawValue (welcome=0 → "Step 1 of 5")
    private var stepNumber: Int { step.rawValue + 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top row: step counter + Skip button
            HStack {
                Text("Step \(stepNumber) of 5")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Skip Tutorial") {
                    onSkip()
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            // Title
            Text(step.title)
                .font(.headline)

            // Instruction
            Text(step.instruction)
                .font(.body)
                .foregroundStyle(.secondary)

            // Loading guard for .chooseAsset step — shown while market prices are not yet loaded
            if step == .chooseAsset && isWaitingForMarketData {
                VStack(spacing: 12) {
                    ProgressView()
                        .progressViewStyle(.circular)
                    Text("Loading market prices...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            } else if step == .placeTrade {
                // No Next button on .placeTrade — waiting for real trade notification
                Text("Complete a buy order to continue")
                    .font(.caption)
                    .foregroundStyle(.orange)
            } else {
                Button(action: onNext) {
                    Text(step == .checkPortfolio ? "Finish Tutorial" : "Next →")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(step == .chooseAsset && isWaitingForMarketData)
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(16)
        .frame(maxWidth: 500)  // iPad safety: prevents card stretching on large screens
        .padding(.horizontal)
    }
}
