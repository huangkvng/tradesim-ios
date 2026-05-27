import SwiftUI

/// Reusable disclaimer banner satisfying CMP-01 compliance requirement.
/// Must appear above the fold on HomeView without any scrolling required.
/// Displays AppConstants.disclaimerText verbatim — do not inline the text here.
struct DisclaimerBanner: View {
    var body: some View {
        Text(AppConstants.disclaimerText)
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6))
    }
}

#Preview {
    DisclaimerBanner()
}
