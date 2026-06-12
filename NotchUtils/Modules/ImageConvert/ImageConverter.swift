import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Errors

enum ConversionError: LocalizedError {
    case unreadableSource
    case conversionFailed

    var errorDescription: String? {
        switch self {
        case .unreadableSource: return "Cannot read image source."
        case .conversionFailed: return "Image conversion failed."
        }
    }
}

// MARK: - Converter

/// Stateless, nonisolated image converter backed by ImageIO.
/// Safe to call from any thread / detached Task.
struct ImageConverter {

    // MARK: - Public API

    /// Converts `src` to `format`, writing the result next to the source file.
    /// - Parameters:
    ///   - quality: Compression quality in 0.0–1.0; ignored for lossless PNG.
    /// - Returns: URL of the newly written output file.
    static func convert(_ src: URL, to format: ImageFormat, quality: Double = 0.9) throws -> URL {
        guard let source = CGImageSourceCreateWithURL(src as CFURL, nil) else {
            throw ConversionError.unreadableSource
        }

        let destURL = try outputURL(for: src, format: format)

        guard let destination = CGImageDestinationCreateWithURL(
            destURL as CFURL,
            format.utType.identifier as CFString,
            1, nil
        ) else {
            throw ConversionError.conversionFailed
        }

        let options: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality
        ]
        CGImageDestinationAddImageFromSource(destination, source, 0, options as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw ConversionError.conversionFailed
        }

        return destURL
    }

    // MARK: - Private helpers

    /// Derives a non-colliding output URL in the same directory as `src`.
    /// Example: photo.heic → photo.png; if that exists → "photo 2.png".
    private static func outputURL(for src: URL, format: ImageFormat) throws -> URL {
        let dir  = src.deletingLastPathComponent()
        let base = src.deletingPathExtension().lastPathComponent
        let ext  = format.fileExtension

        var candidate = dir.appendingPathComponent("\(base).\(ext)")
        var counter = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(base) \(counter).\(ext)")
            counter += 1
        }
        return candidate
    }
}
