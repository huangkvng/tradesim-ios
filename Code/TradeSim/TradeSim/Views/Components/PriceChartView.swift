import SwiftUI
import Charts

/// Swift Charts line chart rendering 30-day price history for a single asset.
///
/// CRITICAL: .chartYScale(domain: .automatic(includesZero: false)) is applied to prevent
/// flat-line rendering when asset prices are large relative to their daily range (e.g. BTC, AAPL).
///
/// When any ChartPoint has isIndicative == true, an "Indicative data" badge is overlaid
/// at the bottom-trailing corner to signal estimated/mock data (gold, futures, fallbacks).
struct PriceChartView: View {

    // MARK: - Parameters

    let points: [ChartPoint]
    let assetSymbol: String

    // MARK: - Computed Helpers

    private var hasIndicativeData: Bool {
        points.contains { $0.isIndicative }
    }

    // MARK: - Body

    var body: some View {
        if points.isEmpty {
            ProgressView("Loading chart...")
                .frame(height: 180)
        } else {
            Chart(points) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Price", point.price)
                )
                .foregroundStyle(Color.blue)
                .interpolationMethod(.catmullRom)
            }
            // CRITICAL: prevents flat line on large-value assets (BTC, AAPL, etc.)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) {
                    AxisValueLabel(format: .dateTime.month().day())
                }
            }
            .frame(height: 180)
            .overlay(alignment: .bottomTrailing) {
                if hasIndicativeData {
                    Text("Indicative data")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 4)
                        .padding(.trailing, 4)
                }
            }
        }
    }
}

#Preview {
    let now = Date()
    let mockPoints = (0..<30).map { i in
        ChartPoint(
            date: Calendar.current.date(byAdding: .day, value: -i, to: now)!,
            price: 45000 + Double(i * 300),
            isIndicative: false
        )
    }
    PriceChartView(points: mockPoints, assetSymbol: "BTC")
        .padding()
}
