import SwiftUI

/// Expanded-tab UI: recent conversions list + quality settings.
struct ImageConvertView: View {
    @ObservedObject var store: ConversionStore

    var body: some View {
        VStack(spacing: 0) {
            if store.recent.isEmpty {
                emptyState
            } else {
                recentList
            }

            Divider()
                .background(Color.white.opacity(0.1))
                .padding(.horizontal, 16)

            qualitySettings
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 26))
                .foregroundStyle(.white.opacity(0.25))
            Text("Drag images onto the notch")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
            Text("Drop over PNG · JPG · HEIC to convert")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.25))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Recent list

    private var recentList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 2) {
                ForEach(store.recent) { record in
                    ConversionRecordRow(record: record)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
    }

    // MARK: - Quality sliders

    private var qualitySettings: some View {
        VStack(spacing: 4) {
            qualityRow(label: "JPEG", value: $store.jpegQuality)
            qualityRow(label: "HEIC", value: $store.heicQuality)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func qualityRow(label: String, value: Binding<Double>) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 32, alignment: .leading)
            Slider(value: value, in: 0.5...1.0, step: 0.05)
                .tint(.white.opacity(0.55))
            Text("\(Int(value.wrappedValue * 100))%")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.35))
                .frame(width: 32, alignment: .trailing)
        }
    }
}

// MARK: - Record row

private struct ConversionRecordRow: View {
    let record: ConversionRecord

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: record.succeeded
                  ? "checkmark.circle.fill"
                  : "xmark.circle.fill")
                .font(.system(size: 11))
                .foregroundStyle(record.succeeded ? Color.green : Color.red)

            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(record.timestamp, style: .relative)
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.35))
            }
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var label: String {
        let base = URL(fileURLWithPath: record.sourceName)
            .deletingPathExtension().lastPathComponent
        return "\(base) → \(record.targetFormat.displayName)"
    }
}
