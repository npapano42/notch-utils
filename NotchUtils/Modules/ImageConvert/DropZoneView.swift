import SwiftUI

/// Three-zone drop target rendered while the notch is in the `.dropTarget` state.
/// Visual only — actual drop handling is at the AppKit layer.
struct DropZoneView: View {
    @EnvironmentObject private var conversionStore: ConversionStore

    var body: some View {
        HStack(spacing: 6) {
            ForEach(ImageFormat.allCases) { format in
                DropZone(
                    format: format,
                    isHovered: conversionStore.hoveredFormat == format
                )
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Individual zone

private struct DropZone: View {
    let format: ImageFormat
    let isHovered: Bool

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: "photo.fill")
                .font(.system(size: 16))
                .foregroundStyle(isHovered ? .white : .white.opacity(0.4))
            Text(format.displayName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isHovered ? .white : .white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 9)
                .fill(isHovered
                      ? Color.white.opacity(0.18)
                      : Color.white.opacity(0.07))
        )
        .animation(.easeInOut(duration: 0.1), value: isHovered)
    }
}
