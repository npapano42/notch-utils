import Foundation
import SwiftUI
import Combine

/// Enqueues a peek activity when a new file arrives in ~/Downloads.
@MainActor
final class DownloadsLiveActivityProvider: LiveActivityProviding {

    private let watcher: DownloadsWatcher
    private let queue: LiveActivityQueue
    private var cancellable: AnyCancellable?

    init(watcher: DownloadsWatcher, queue: LiveActivityQueue) {
        self.watcher = watcher
        self.queue = queue
    }

    func start() {
        cancellable = watcher.$latestFile
            .compactMap { $0 }                      // skip nil
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] url in self?.fileArrived(url) }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }

    // MARK: - Private

    private func fileArrived(_ url: URL) {
        let name = url.lastPathComponent
        let icon = iconName(for: url)
        queue.enqueue(LiveActivity(
            icon: icon,
            title: "Downloaded",
            subtitle: name,
            color: .cyan,
            duration: 4,
            priority: 8
        ))
    }

    private func iconName(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "pdf":                        return "doc.fill"
        case "zip", "gz", "tar", "rar":   return "archivebox.fill"
        case "png", "jpg", "jpeg", "gif",
             "heic", "webp":               return "photo.fill"
        case "mp4", "mov", "m4v", "mkv":  return "video.fill"
        case "mp3", "m4a", "aac", "flac": return "music.note"
        case "dmg", "pkg":                return "opticaldisc.fill"
        default:                           return "arrow.down.circle.fill"
        }
    }
}
