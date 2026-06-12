import Foundation
import SwiftUI
import Combine

// MARK: - Model

struct ConversionRecord: Identifiable, Codable {
    let id: UUID
    let sourceName: String       // original filename
    let targetFormat: ImageFormat
    let outputURL: URL?          // nil on failure
    let timestamp: Date
    let succeeded: Bool
}

// MARK: - Store

/// Owns recent-conversion history, quality settings, and in-flight drag state.
@MainActor
final class ConversionStore: ObservableObject {

    // MARK: Published

    @Published private(set) var recent: [ConversionRecord] = []

    /// Set by the AppKit drag delegate during drag-over; drives DropZoneView highlighting.
    @Published var hoveredFormat: ImageFormat?

    @Published var jpegQuality: Double {
        didSet { UserDefaults.standard.set(jpegQuality, forKey: Self.jpegKey) }
    }
    @Published var heicQuality: Double {
        didSet { UserDefaults.standard.set(heicQuality, forKey: Self.heicKey) }
    }

    // MARK: Private

    private let activityQueue: LiveActivityQueue
    private static let jpegKey = "imageConvert.jpegQuality"
    private static let heicKey = "imageConvert.heicQuality"
    private static let maxRecent = 20

    // MARK: - Init

    init(activityQueue: LiveActivityQueue) {
        self.activityQueue = activityQueue
        self.jpegQuality = UserDefaults.standard.object(forKey: Self.jpegKey) as? Double ?? 0.9
        self.heicQuality = UserDefaults.standard.object(forKey: Self.heicKey) as? Double ?? 0.85
        loadRecent()
    }

    // MARK: - Conversion

    /// Filters `urls` to accepted image types, converts each in a background task,
    /// appends records, and enqueues a completion peek.
    func runConversion(urls: [URL], to format: ImageFormat) {
        let imageURLs = urls.filter {
            ImageFormat.acceptedExtensions.contains($0.pathExtension.lowercased())
        }
        guard !imageURLs.isEmpty else { return }

        let quality: Double = switch format {
        case .jpeg: jpegQuality
        case .heic: heicQuality
        case .png:  1.0
        }

        Task.detached { [weak self] in
            var results: [(sourceName: String, outputURL: URL?, succeeded: Bool)] = []
            for url in imageURLs {
                do {
                    let out = try ImageConverter.convert(url, to: format, quality: quality)
                    results.append((url.lastPathComponent, out, true))
                } catch {
                    results.append((url.lastPathComponent, nil, false))
                }
            }
            await MainActor.run { [results] in
                self?.didFinishBatch(results: results, format: format)
            }
        }
    }

    // MARK: - Private helpers

    private func didFinishBatch(
        results: [(sourceName: String, outputURL: URL?, succeeded: Bool)],
        format: ImageFormat
    ) {
        for r in results {
            recent.insert(
                ConversionRecord(
                    id: UUID(),
                    sourceName: r.sourceName,
                    targetFormat: format,
                    outputURL: r.outputURL,
                    timestamp: Date(),
                    succeeded: r.succeeded
                ),
                at: 0
            )
        }
        if recent.count > Self.maxRecent {
            recent = Array(recent.prefix(Self.maxRecent))
        }
        saveRecent()

        let successCount = results.filter(\.succeeded).count
        guard successCount > 0 else { return }

        let subtitle = successCount == 1
            ? results.first?.sourceName
            : "\(successCount) images"

        activityQueue.enqueue(LiveActivity(
            icon: "photo.on.rectangle.angled",
            title: "Converted to \(format.displayName)",
            subtitle: subtitle,
            color: .blue,
            duration: 4,
            priority: 1,
            moduleID: ImageConvertModule.moduleID
        ))
    }

    // MARK: - Persistence

    private var persistURL: URL {
        AppSupport.subdirectory("conversions").appendingPathComponent("recent.json")
    }

    private func saveRecent() {
        try? JSONEncoder().encode(recent).write(to: persistURL)
    }

    private func loadRecent() {
        guard let data = try? Data(contentsOf: persistURL),
              let records = try? JSONDecoder().decode([ConversionRecord].self, from: data)
        else { return }
        recent = records
    }
}
