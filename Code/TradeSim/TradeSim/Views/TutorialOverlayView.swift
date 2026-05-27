import SwiftUI

struct TutorialOverlayView: View {
    @Bindable var viewModel: TutorialViewModel
    @State private var scrollPositionID: TutorialStep? = nil
    @State private var highlightFrame: CGRect = .zero

    let activeSteps: [TutorialStep] = [.welcome, .earnCoins, .chooseAsset, .placeTrade, .checkPortfolio]

    var body: some View {
        ZStack {
            // Dim + spotlight layer (passes taps through via allowsHitTesting(false))
            SpotlightOverlay(highlightFrame: highlightFrame)

            // Step cards pinned to bottom
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(activeSteps, id: \.self) { step in
                        TutorialStepView(
                            step: step,
                            isWaitingForMarketData: step == .chooseAsset && viewModel.isWaitingForMarketData,
                            onNext: { viewModel.advance() },
                            onSkip: { viewModel.skip() }
                        )
                        .containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $scrollPositionID)
            .scrollTargetBehavior(.viewAligned)
            .scrollDisabled(true)  // No free swiping — steps gated by advance()
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 24)
        }
        .onChange(of: viewModel.currentStep) { _, newStep in
            withAnimation(.easeInOut(duration: 0.4)) {
                scrollPositionID = newStep
            }
            // Update spotlight: for steps that target tab bar areas, use approximate CGRects.
            // These are approximations (not pixel-perfect); research explicitly approves this.
            updateHighlightFrame(for: newStep)
        }
        .onAppear {
            updateHighlightFrame(for: viewModel.currentStep)
            // Start bridging MarketDataService.prices to the main actor so the loading guard
            // for the "Choose an Asset" step clears reactively when prices arrive.
            viewModel.observeMarketDataReady()
        }
    }

    private func updateHighlightFrame(for step: TutorialStep) {
        // Approximate tab bar item frames for common iPhone widths (390pt wide).
        // Tab bar at bottom: ~83pt tall, starts at screen height - 83.
        // UIScreen.main is deprecated in iOS 16+ but acceptable here — only used for
        // approximate spotlight positioning in tutorial overlay. If compiler warning
        // is unacceptable, pass screen size via GeometryReader from HomeView instead.
        switch step.highlightTarget {
        case .earnCoinsTab:
            // 3rd tab (index 2 of 4 tabs): roughly x=195+, bottom area
            highlightFrame = CGRect(x: 195, y: UIScreen.main.bounds.height - 60, width: 80, height: 50)
        case .portfolioTab:
            // 1st tab (index 0): roughly x=40, bottom area
            highlightFrame = CGRect(x: 40, y: UIScreen.main.bounds.height - 60, width: 80, height: 50)
        case .assetList, .tradeButton:
            highlightFrame = .zero  // No spotlight; full dim for these steps
        case .none:
            highlightFrame = .zero
        }
    }
}
