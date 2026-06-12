import UniformTypeIdentifiers

/// The three target formats the image converter supports.
enum ImageFormat: String, CaseIterable, Identifiable, Codable, Equatable {
    case png
    case jpeg
    case heic

    var id: String { rawValue }

    /// UTType used when creating the ImageIO destination.
    var utType: UTType {
        switch self {
        case .png:  return .png
        case .jpeg: return .jpeg
        case .heic: return .heic   // macOS 11+
        }
    }

    /// Output file extension (written next to the source file).
    var fileExtension: String {
        switch self {
        case .png:  return "png"
        case .jpeg: return "jpg"
        case .heic: return "heic"
        }
    }

    /// Short display label shown in the drop-zone UI.
    var displayName: String {
        switch self {
        case .png:  return "PNG"
        case .jpeg: return "JPG"
        case .heic: return "HEIC"
        }
    }

    // MARK: - Input filtering

    /// Extensions accepted as drag-drop input sources.
    static let acceptedExtensions: Set<String> = [
        "png", "jpg", "jpeg", "heic", "heif", "tiff", "tif", "bmp", "gif", "webp"
    ]

    /// Returns the `ImageFormat` whose zone (left/middle/right third of the drop band)
    /// corresponds to the given 0–1 fraction along the active band.
    static func zone(for xFraction: CGFloat) -> ImageFormat {
        let index = min(2, max(0, Int(xFraction * 3)))
        return allCases[index]
    }
}
