import SwiftUI

/// OHLCV tooltip shown as a chart annotation when the user touches the candlestick chart.
struct OHLCVTooltipView: View {
    let candle: OHLCVPoint

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .short
        return f
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(dateFormatter.string(from: candle.date))
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                labeled("O", value: candle.open)
                labeled("H", value: candle.high)
                labeled("L", value: candle.low)
                labeled("C", value: candle.close)
            }
            if candle.volume > 0 {
                Text("Vol: \(Int(candle.volume).formatted())")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(6)
        .background(Color(hex: "#1E2433").opacity(0.95))
        .cornerRadius(6)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.15), lineWidth: 1))
    }

    private func labeled(_ label: String, value: Double) -> some View {
        HStack(spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(formatPrice(value)).font(.caption2).bold()
                .foregroundStyle(candle.isGreen ? Color(hex: "#26a69a") : Color(hex: "#ef5350"))
        }
    }

    private func formatPrice(_ value: Double) -> String {
        if value >= 1000 { return String(format: "%.0f", value) }
        if value >= 1    { return String(format: "%.2f", value) }
        return String(format: "%.4f", value)
    }
}
