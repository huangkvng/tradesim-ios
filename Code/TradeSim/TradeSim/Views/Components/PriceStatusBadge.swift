import SwiftUI

/// Displayed when MarketDataService falls back to cached prices.
/// Satisfies CMP-03: "app shows cached prices with badge 'Using cached prices from [timestamp]'"
struct PriceStatusBadge: View {
    let isUsingCached: Bool
    let timestamp: Date?

    var body: some View {
        if isUsingCached, let ts = timestamp {
            HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                Text("Using cached prices from \(ts, style: .time)")
            }
            .font(.caption2)
            .foregroundStyle(.orange)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.orange.opacity(0.12), in: Capsule())
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        PriceStatusBadge(isUsingCached: true, timestamp: Date())
        PriceStatusBadge(isUsingCached: false, timestamp: nil)
    }
    .padding()
}
