import SwiftUI

/// Sheet presented from AssetDetailView's indicator button.
/// Allows toggling each of the 10 technical indicators on/off.
struct IndicatorToggleView: View {
    @Binding var activeIndicators: Set<ChartIndicator>

    private let overlayIndicators    = ChartIndicator.allCases.filter {  $0.isOverlay }
    private let oscillatorIndicators = ChartIndicator.allCases.filter { !$0.isOverlay }

    var body: some View {
        NavigationStack {
            List {
                Section("Price Chart Overlays") {
                    ForEach(overlayIndicators) { indicator in
                        Toggle(indicator.rawValue, isOn: Binding(
                            get: { activeIndicators.contains(indicator) },
                            set: { isOn in
                                if isOn { activeIndicators.insert(indicator) }
                                else    { activeIndicators.remove(indicator)  }
                            }
                        ))
                    }
                }
                Section("Oscillator Panels") {
                    ForEach(oscillatorIndicators) { indicator in
                        Toggle(indicator.rawValue, isOn: Binding(
                            get: { activeIndicators.contains(indicator) },
                            set: { isOn in
                                if isOn { activeIndicators.insert(indicator) }
                                else    { activeIndicators.remove(indicator)  }
                            }
                        ))
                    }
                }
            }
            .navigationTitle("Indicators")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}
