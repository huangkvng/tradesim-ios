import Foundation

/// A single price data point for use in charts.
/// `isIndicative` is true when the data is mock/estimated (gold, futures) rather than live API data.
/// NOTE: Views that display ChartPoint arrays MUST apply `.chartYScale(domain: .automatic(includesZero: false))`
/// on the Chart view to prevent flat-line rendering when price range is narrow relative to zero.
struct ChartPoint: Identifiable {
    let id: UUID
    let date: Date
    let price: Double
    /// When true, the data point is estimated/mock rather than from a live API.
    /// Used to display an "Indicative" badge in PriceChartView.
    let isIndicative: Bool

    init(id: UUID = UUID(), date: Date, price: Double, isIndicative: Bool = false) {
        self.id = id
        self.date = date
        self.price = price
        self.isIndicative = isIndicative
    }
}
