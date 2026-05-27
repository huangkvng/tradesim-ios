import SwiftUI

struct FreeSpinBannerView: View {
    let onDismiss: () -> Void
    let onSpinNow: () -> Void  // Navigate to Earn Coins tab

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .foregroundStyle(.yellow)
            Text("Your free spin is ready!")
                .fontWeight(.semibold)
            Spacer()
            Button("Spin Now") {
                onSpinNow()
                onDismiss()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 12))
        .padding(.horizontal)
        .shadow(radius: 4)
    }
}
