import AppKit
import Combine

/// Watches ~/Downloads via FSEvents and publishes newly-arrived files.
/// Ignores in-progress temp files (.download, .crdownload, .part, dotfiles).
@MainActor
final class DownloadsWatcher: ObservableObject {

    @Published private(set) var latestFile: URL?

    private var watcher: FileWatcher?
    private var knownFiles: Set<String> = []

    private static let tempExtensions: Set<String> = [
        "download", "crdownload", "part", "tmp", "dwnld"
    ]

    // MARK: - Lifecycle

    func start() {
        let downloadsPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Downloads").path

        // Snapshot existing files so only new arrivals fire
        snapshotExisting(path: downloadsPath)

        watcher = FileWatcher(paths: [downloadsPath]) { [weak self] changed in
            Task { @MainActor [weak self] in
                self?.handleChanges(changed)
            }
        }
        watcher?.start()
    }

    func stop() {
        watcher?.stop()
        watcher = nil
    }

    // MARK: - Private

    private func snapshotExisting(path: String) {
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
        knownFiles = Set(contents)
    }

    private func handleChanges(_ paths: [String]) {
        for path in paths {
            let url = URL(fileURLWithPath: path)
            let filename = url.lastPathComponent

            // Skip dotfiles and temp extensions
            guard !filename.hasPrefix("."),
                  !Self.tempExtensions.contains(url.pathExtension.lowercased()),
                  !knownFiles.contains(filename) else { continue }

            // Only fire for files that actually exist (creation, not deletion)
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir),
                  !isDir.boolValue else { continue }

            knownFiles.insert(filename)
            latestFile = url
        }
    }
}
