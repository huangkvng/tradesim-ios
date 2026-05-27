import XCTest

/// Performance baseline tests for TradeSim.
/// Run on a physical device in Release mode for accurate results.
/// Simulator measurements are useful as regression baselines only —
/// they do not reflect real device performance.
///
/// ROADMAP Success Criteria targets:
///   - App launch < 2s (physical device, Release)
///   - Portfolio view < 500ms with 100+ holdings
///   - Leaderboard < 1s
final class PerformanceTests: XCTestCase {

    /// Measures cold app launch time.
    /// Target: < 2 seconds (ROADMAP Success Criteria 1).
    ///
    /// IMPORTANT: Run on a physical device in Release mode for accurate results.
    /// Simulator numbers are not representative — use as a regression baseline only.
    ///
    /// First run: Xcode will warn "no baseline set". Click "Set Baseline" in
    /// the test result navigator to lock in the first measurement as the reference.
    func testLaunchTime() throws {
        let metrics: [XCTMetric] = [XCTApplicationLaunchMetric()]
        measure(metrics: metrics) {
            XCUIApplication().launch()
        }
    }
}
