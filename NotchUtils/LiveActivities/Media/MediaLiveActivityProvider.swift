import Foundation
import Combine

/// Peeks when the playing track changes while MediaRemote is available.
@MainActor
final class MediaLiveActivityProvider: LiveActivityProviding {

    private let monitor: MediaMonitor
    private let queue: LiveActivityQueue
    private var cancellable: AnyCancellable?
    private var previousTitle: String?

    init(monitor: MediaMonitor, queue: LiveActivityQueue) {
        self.monitor = monitor
        self.queue = queue
    }

    func start() {
        cancellable = monitor.$nowPlaying
            .receive(on: RunLoop.main)
            .sink { [weak self] info in self?.handleUpdate(info) }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }

    // MARK: - Private

    private func handleUpdate(_ info: NowPlayingInfo?) {
        guard let info, info.isPlaying else {
            previousTitle = nil
            return
        }
        // Only peek on track change, not on play/pause toggling same track
        guard info.title != previousTitle else { return }
        previousTitle = info.title

        let subtitle = [info.artist, info.album]
            .compactMap { $0 }.joined(separator: " — ")

        queue.enqueue(LiveActivity(
            icon: "music.note",
            title: info.title,
            subtitle: subtitle.isEmpty ? nil : subtitle,
            color: .pink,
            duration: 4,
            priority: 15
        ))
    }
}
