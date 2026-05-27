import SwiftUI

/// Observable state machine for the candlestick chart in AssetDetailView.
/// Owns: loaded OHLCV candles, selected timeframe, active indicators, crosshair selection.
/// Called from AssetDetailView via .task {} lifecycle.
@MainActor
@Observable
class ChartViewModel {

    // MARK: - Data State

    var candles: [OHLCVPoint] = []
    var isLoading: Bool = false

    // MARK: - UI State

    var selectedTimeframe: ChartTimeframe = .oneDay
    var activeIndicators: Set<ChartIndicator> = []
    var selectedCandle: OHLCVPoint? = nil  // crosshair-selected candle

    // MARK: - Drawing Mode

    var isDrawingMode: Bool = false
    var activeTool: DrawingTool = .trendline
    var drawingAnnotations: [DrawingAnnotation] = []

    func clearDrawingAnnotations() {
        drawingAnnotations = []
    }

    func toggleDrawingMode() {
        isDrawingMode.toggle()
        if isDrawingMode {
            selectedCandle = nil  // Disable crosshair when entering drawing mode
        }
    }

    // MARK: - Dependencies

    private let priceHistoryService: PriceHistoryService

    // MARK: - Init

    init(priceHistoryService: PriceHistoryService = PriceHistoryService()) {
        self.priceHistoryService = priceHistoryService
    }

    // MARK: - Data Loading

    /// Fetches OHLCV data for `asset` at `selectedTimeframe`. Called from View .task on appear
    /// and again whenever selectedTimeframe changes.
    func loadChart(for asset: AssetItem) async {
        isLoading = true
        selectedCandle = nil
        drawingAnnotations = []   // Session-transient: clear drawings on timeframe change
        candles = await priceHistoryService.fetchOHLCV(for: asset, timeframe: selectedTimeframe)
        isLoading = false
    }

    // MARK: - Indicator Computed Properties (called from View)

    /// MA line for the given period. Empty if not enough candles.
    func maLine(period: Int) -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.ma(candles: candles, period: period)
    }

    func emaLine(period: Int) -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.ema(candles: candles, period: period)
    }

    func rsiPoints() -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.rsi(candles: candles)
    }

    func macdPoints() -> [IndicatorEngine.MACDPoint] {
        IndicatorEngine.macd(candles: candles)
    }

    func bollingerPoints() -> [IndicatorEngine.BollingerBandPoint] {
        IndicatorEngine.bollingerBands(candles: candles)
    }

    func volumePoints() -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.volumePoints(candles: candles)
    }

    func stochasticPoints() -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.stochastic(candles: candles)
    }

    func atrPoints() -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.atr(candles: candles)
    }

    func vwapPoints() -> [IndicatorEngine.IndicatorPoint] {
        IndicatorEngine.vwap(candles: candles)
    }

    // MARK: - Indicator Toggle

    func toggle(_ indicator: ChartIndicator) {
        if activeIndicators.contains(indicator) {
            activeIndicators.remove(indicator)
        } else {
            activeIndicators.insert(indicator)
        }
    }

    var hasOscillatorIndicators: Bool {
        activeIndicators.contains { !$0.isOverlay }
    }

    var hasVolumeIndicator: Bool {
        activeIndicators.contains(.volume)
    }
}
