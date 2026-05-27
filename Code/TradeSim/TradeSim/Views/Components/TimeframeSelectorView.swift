import SwiftUI

/// Horizontal scrollable pill buttons for selecting one of 10 chart timeframes.
/// Binding to selectedTimeframe in ChartViewModel triggers chart reload in AssetDetailView.
struct TimeframeSelectorView: View {
    @Binding var selectedTimeframe: ChartTimeframe

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ChartTimeframe.allCases) { timeframe in
                    Button(timeframe.rawValue) {
                        selectedTimeframe = timeframe
                    }
                    .font(.caption)
                    .fontWeight(selectedTimeframe == timeframe ? .bold : .regular)
                    .foregroundStyle(selectedTimeframe == timeframe ? Color(hex: "#131722") : .white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        selectedTimeframe == timeframe
                            ? Color.white
                            : Color.white.opacity(0.1)
                    )
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 4)
        }
    }
}
