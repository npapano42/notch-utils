import Foundation

/// Helpers for the app's Application Support directory.
/// Centralises path construction so modules don't embed NSHomeDirectory() calls inline.
enum AppSupport {

    /// `~/Library/Application Support/NotchUtils/`
    static var baseURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                            in: .userDomainMask).first!
        return base.appendingPathComponent("NotchUtils", isDirectory: true)
    }

    /// Returns the URL for a named subdirectory, creating it on disk if needed.
    @discardableResult
    static func subdirectory(_ name: String) -> URL {
        let url = baseURL.appendingPathComponent(name, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
