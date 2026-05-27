import SwiftUI
import Charts

/// Professional candlestick chart rendering OHLCV data with indicator overlays.
/// Uses Swift Charts RectangleMark (wick + body) and chartXSelection for crosshair.
/// TradingView dark theme: background #131722, up candles #26a69a, down candles #ef5350.
struct CandlestickChartView: View {

    @Bindable var viewModel: ChartViewModel

    @State private var selectedDate: Date? = nil
    @State private var showIndicators: Bool = false

    // MARK: - Computed Helpers

    private var upColor:   Color { Color(hex: "#26a69a") }
    private var downColor: Color { Color(hex: "#ef5350") }
    private func candleColor(_ c: OHLCVPoint) -> Color { c.isGreen ? upColor : downColor }

    // Active overlay indicators (render on main price chart)
    private var activeOverlays: [ChartIndicator] {
        viewModel.activeIndicators.filter { $0.isOverlay }.sorted { $0.rawValue < $1.rawValue }
    }
    // Active oscillator indicators (render in sub-chart panel)
    private var activeOscillators: [ChartIndicator] {
        viewModel.activeIndicators.filter { !$0.isOverlay && $0 != .volume }
            .sorted { $0.rawValue < $1.rawValue }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // Timeframe selector
            TimeframeSelectorView(selectedTimeframe: $viewModel.selectedTimeframe)
                .padding(.bottom, 8)

            // Indicator toggle button
            HStack {
                Spacer()
                Button {
                    showIndicators = true
                } label: {
                    Label("Indicators", systemImage: "chart.line.uptrend.xyaxis")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)

            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 280)
                    .background(Color(hex: "#131722"))
            } else if viewModel.candles.isEmpty {
                Text("No chart data")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 280)
                    .background(Color(hex: "#131722"))
            } else {
                // MARK: Main Price Chart
                priceChartWithOverlays
                    .frame(height: 280)

                // MARK: Volume Panel (optional)
                if viewModel.hasVolumeIndicator {
                    volumeChart
                        .frame(height: 60)
                }

                // MARK: Oscillator Panel (optional)
                if viewModel.hasOscillatorIndicators {
                    oscillatorChart
                        .frame(height: 100)
                }
            }
        }
        .background(Color(hex: "#131722"))
        .sheet(isPresented: $showIndicators) {
            IndicatorToggleView(activeIndicators: $viewModel.activeIndicators)
        }
    }

    // MARK: - Price Chart with Overlays
    // Single Chart block containing candlesticks, all overlay LineMark indicators,
    // and the crosshair RuleMark + OHLCVTooltipView annotation.

    private var priceChartWithOverlays: some View {
        Chart {
            // Candlesticks
            ForEach(viewModel.candles) { candle in
                RectangleMark(
                    x: .value("Date", candle.date),
                    yStart: .value("Low",  candle.low),
                    yEnd:   .value("High", candle.high),
                    width:  2
                ).foregroundStyle(candleColor(candle))

                RectangleMark(
                    x: .value("Date", candle.date),
                    yStart: .value("Open",  candle.open),
                    yEnd:   .value("Close", candle.close),
                    width:  8
                ).foregroundStyle(candleColor(candle))
            }

            // MA overlays
            if viewModel.activeIndicators.contains(.ma20) {
                ForEach(viewModel.maLine(period: 20)) { pt in
                    LineMark(x: .value("Date", pt.date), y: .value("MA20", pt.value))
                        .foregroundStyle(.yellow).lineStyle(StrokeStyle(lineWidth: 1.5))
                        .interpolationMethod(.linear)
                }
            }
            if viewModel.activeIndicators.contains(.ma50) {
                ForEach(viewModel.maLine(period: 50)) { pt in
                    LineMark(x: .value("Date", pt.date), y: .value("MA50", pt.value))
                        .foregroundStyle(.orange).lineStyle(StrokeStyle(lineWidth: 1.5))
                        .interpolationMethod(.linear)
                }
            }
            if viewModel.activeIndicators.contains(.ma200) {
                ForEach(viewModel.maLine(period: 200)) { pt in
                    LineMark(x: .value("Date", pt.date), y: .value("MA200", pt.value))
                        .foregroundStyle(.purple).lineStyle(StrokeStyle(lineWidth: 1.5))
                        .interpolationMethod(.linear)
                }
            }
            if viewModel.activeIndicators.contains(.ema20) {
                ForEach(viewModel.emaLine(period: 20)) { pt in
                    LineMark(x: .value("Date", pt.date), y: .value("EMA20", pt.value))
                        .foregroundStyle(.cyan).lineStyle(StrokeStyle(lineWidth: 1.5))
                        .interpolationMethod(.linear)
                }
            }
            if viewModel.activeIndicators.contains(.bollingerBands) {
                ForEach(viewModel.bollingerPoints()) { pt in
                    LineMark(x: .value("Date", pt.date), y: .value("BB Upper", pt.upper))
                        .foregroundStyle(.blue.opacity(0.7)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 2]))
                    LineMark(x: .value("Date", pt.date), y: .value("BB Middle", pt.middle))
                        .foregroundStyle(.blue.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1))
                    LineMark(x: .value("Date", pt.date), y: .value("BB Lower", pt.lower))
                        .foregroundStyle(.blue.opacity(0.7)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 2]))
                }
            }
            if viewModel.activeIndicators.contains(.vwap) {
                ForEach(viewModel.vwapPoints()) { pt in
                    LineMark(x: .value("Date", pt.date), y: .value("VWAP", pt.value))
                        .foregroundStyle(.pink).lineStyle(StrokeStyle(lineWidth: 1.5))
                        .interpolationMethod(.linear)
                }
            }

            // Crosshair RuleMark + OHLCV tooltip annotation
            if let selected = viewModel.selectedCandle {
                RuleMark(x: .value("Selected", selected.date))
                    .foregroundStyle(Color.white.opacity(0.3))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 2]))
                    .annotation(position: .automatic,
                                overflowResolution: .init(x: .fit, y: .disabled)) {
                        OHLCVTooltipView(candle: selected)
                    }
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 5)) {
            AxisValueLabel(format: .dateTime.month().day())
                .foregroundStyle(Color.white.opacity(0.5))
        }}
        .chartYAxis { AxisMarks(position: .trailing) {
            AxisValueLabel().foregroundStyle(Color.white.opacity(0.5))
        }}
        .chartXSelection(value: $selectedDate)
        .onChange(of: selectedDate) { _, newDate in
            guard let newDate else { viewModel.selectedCandle = nil; return }
            viewModel.selectedCandle = viewModel.candles.min(by: {
                abs($0.date.timeIntervalSince(newDate)) < abs($1.date.timeIntervalSince(newDate))
            })
        }
        .background(Color(hex: "#131722"))
    }

    // MARK: - Volume Panel

    private var volumeChart: some View {
        Chart(viewModel.volumePoints()) { pt in
            BarMark(
                x: .value("Date", pt.date),
                y: .value("Volume", pt.value),
                width: 6
            )
            .foregroundStyle(Color.white.opacity(0.4))
        }
        .chartYAxis { AxisMarks(position: .trailing) {
            AxisValueLabel().foregroundStyle(Color.white.opacity(0.4)).font(.caption2)
        }}
        .chartXAxis(.hidden)
        .background(Color(hex: "#131722"))
        .padding(.top, 2)
    }

    // MARK: - Oscillator Panel

    private var oscillatorChart: some View {
        // First active oscillator wins; rendering multiple oscillator types simultaneously
        // is complex and rare in professional apps — show the first selected one.
        let firstOscillator = activeOscillators.first ?? .rsi
        return Group {
            switch firstOscillator {
            case .rsi:
                rsiChartView
            case .macd:
                macdChartView
            case .stochastic:
                stochasticChartView
            case .atr:
                atrChartView
            default:
                EmptyView()
            }
        }
        .background(Color(hex: "#131722"))
    }

    private var rsiChartView: some View {
        Chart(viewModel.rsiPoints()) { pt in
            LineMark(x: .value("Date", pt.date), y: .value("RSI", pt.value))
                .foregroundStyle(Color.purple).lineStyle(StrokeStyle(lineWidth: 1.5))
        }
        .chartYScale(domain: 0...100)
        .chartXAxis(.hidden)
        .chartYAxis { AxisMarks(values: [30, 50, 70]) {
            AxisValueLabel().foregroundStyle(Color.white.opacity(0.4)).font(.caption2)
            AxisGridLine().foregroundStyle(Color.white.opacity(0.1))
        }}
        .overlay(alignment: .topLeading) {
            Text("RSI(14)").font(.caption2).foregroundStyle(.secondary).padding(4)
        }
    }

    private var macdChartView: some View {
        let points = viewModel.macdPoints()
        return Chart {
            ForEach(points) { pt in
                LineMark(x: .value("Date", pt.date), y: .value("MACD", pt.macd))
                    .foregroundStyle(Color.blue).lineStyle(StrokeStyle(lineWidth: 1.5))
                LineMark(x: .value("Date", pt.date), y: .value("Signal", pt.signal))
                    .foregroundStyle(Color.orange).lineStyle(StrokeStyle(lineWidth: 1))
                BarMark(x: .value("Date", pt.date), y: .value("Hist", pt.histogram), width: 4)
                    .foregroundStyle(pt.histogram >= 0 ? Color(hex: "#26a69a").opacity(0.6)
                                                       : Color(hex: "#ef5350").opacity(0.6))
            }
        }
        .chartYScale(domain: .automatic(includesZero: true))
        .chartXAxis(.hidden)
        .chartYAxis { AxisMarks(position: .trailing) {
            AxisValueLabel().foregroundStyle(Color.white.opacity(0.4)).font(.caption2)
        }}
        .overlay(alignment: .topLeading) {
            Text("MACD(12,26,9)").font(.caption2).foregroundStyle(.secondary).padding(4)
        }
    }

    private var stochasticChartView: some View {
        Chart(viewModel.stochasticPoints()) { pt in
            LineMark(x: .value("Date", pt.date), y: .value("Stoch", pt.value))
                .foregroundStyle(Color.cyan).lineStyle(StrokeStyle(lineWidth: 1.5))
        }
        .chartYScale(domain: 0...100)
        .chartXAxis(.hidden)
        .chartYAxis { AxisMarks(values: [20, 50, 80]) {
            AxisValueLabel().foregroundStyle(Color.white.opacity(0.4)).font(.caption2)
            AxisGridLine().foregroundStyle(Color.white.opacity(0.1))
        }}
        .overlay(alignment: .topLeading) {
            Text("Stoch(14,3)").font(.caption2).foregroundStyle(.secondary).padding(4)
        }
    }

    private var atrChartView: some View {
        Chart(viewModel.atrPoints()) { pt in
            LineMark(x: .value("Date", pt.date), y: .value("ATR", pt.value))
                .foregroundStyle(Color.yellow.opacity(0.8)).lineStyle(StrokeStyle(lineWidth: 1.5))
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis(.hidden)
        .chartYAxis { AxisMarks(position: .trailing) {
            AxisValueLabel().foregroundStyle(Color.white.opacity(0.4)).font(.caption2)
        }}
        .overlay(alignment: .topLeading) {
            Text("ATR(14)").font(.caption2).foregroundStyle(.secondary).padding(4)
        }
    }
}

#Preview {
    let vm = ChartViewModel()
    let now = Date()
    vm.candles = (0..<60).map { i in
        let date = Calendar.current.date(byAdding: .day, value: i - 59, to: now)!
        let base = 65000.0 + Double(i) * 100
        return OHLCVPoint(date: date, open: base - 200, high: base + 400,
                          low: base - 500, close: base + 150, volume: 1_000_000)
    }
    return CandlestickChartView(viewModel: vm)
        .background(Color(hex: "#131722"))
        .frame(height: 400)
}
