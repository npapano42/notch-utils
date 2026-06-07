import AppKit
import Combine

// MARK: - MediaRemote type aliases (private framework, loaded at runtime)

private typealias MRMediaRemoteGetNowPlayingInfoFn =
    @convention(c) (DispatchQueue, @escaping ([String: Any]) -> Void) -> Void
private typealias MRMediaRemoteRegisterForNowPlayingNotificationsFn =
    @convention(c) (DispatchQueue) -> Void
private typealias MRMediaRemoteSendCommandFn =
    @convention(c) (UInt32, AnyObject?) -> Bool

private enum MRCommand: UInt32 {
    case play           = 0
    case pause          = 1
    case togglePlayPause = 2
    case nextTrack      = 4
    case previousTrack  = 5
}

private let kMRMediaRemoteNowPlayingInfoDidChangeNotification =
    "kMRMediaRemoteNowPlayingInfoDidChangeNotification"

/// Metadata for the currently playing track. `nil` when nothing is playing.
struct NowPlayingInfo: Equatable {
    var title: String
    var artist: String?
    var album: String?
    var artwork: NSImage?
    var isPlaying: Bool
    var elapsed: TimeInterval?
    var duration: TimeInterval?
}

/// Loads MediaRemote via dlopen and observes now-playing state.
/// Degrades gracefully (stays inactive) if the private framework is unavailable.
@MainActor
final class MediaMonitor: ObservableObject {

    @Published private(set) var nowPlaying: NowPlayingInfo?
    @Published private(set) var isAvailable: Bool = false

    private var getInfo: MRMediaRemoteGetNowPlayingInfoFn?
    private var sendCmd: MRMediaRemoteSendCommandFn?
    private var notifObserver: NSObjectProtocol?

    // MARK: - Lifecycle

    func start() {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW) else {
            // Framework unavailable on this macOS version — degrade silently
            return
        }

        guard let getInfoSym = dlsym(handle, "MRMediaRemoteGetNowPlayingInfo"),
              let registerSym = dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications"),
              let sendSym = dlsym(handle, "MRMediaRemoteSendCommand")
        else { return }

        getInfo  = unsafeBitCast(getInfoSym, to: MRMediaRemoteGetNowPlayingInfoFn.self)
        sendCmd  = unsafeBitCast(sendSym,    to: MRMediaRemoteSendCommandFn.self)
        let register = unsafeBitCast(registerSym,
                                      to: MRMediaRemoteRegisterForNowPlayingNotificationsFn.self)

        isAvailable = true
        register(.main)

        // Observe now-playing changes
        notifObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name(kMRMediaRemoteNowPlayingInfoDidChangeNotification),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.fetchNowPlaying() }
        }

        fetchNowPlaying()
    }

    func stop() {
        if let obs = notifObserver { NotificationCenter.default.removeObserver(obs) }
        notifObserver = nil
        nowPlaying = nil
    }

    // MARK: - Controls

    func togglePlayPause() { _ = sendCmd?(MRCommand.togglePlayPause.rawValue, nil) }
    func nextTrack()       { _ = sendCmd?(MRCommand.nextTrack.rawValue, nil) }
    func previousTrack()   { _ = sendCmd?(MRCommand.previousTrack.rawValue, nil) }

    // MARK: - Private

    private func fetchNowPlaying() {
        getInfo?(.main) { [weak self] info in
            Task { @MainActor [weak self] in self?.parseInfo(info) }
        }
    }

    private func parseInfo(_ info: [String: Any]) {
        guard !info.isEmpty else { nowPlaying = nil; return }

        let title   = info["kMRMediaRemoteNowPlayingInfoTitle"]   as? String ?? ""
        let artist  = info["kMRMediaRemoteNowPlayingInfoArtist"]  as? String
        let album   = info["kMRMediaRemoteNowPlayingInfoAlbum"]   as? String
        let playing = (info["kMRMediaRemoteNowPlayingInfoPlaybackRate"] as? Double ?? 0) > 0
        let elapsed = info["kMRMediaRemoteNowPlayingInfoElapsedTime"] as? TimeInterval
        let duration = info["kMRMediaRemoteNowPlayingInfoDuration"] as? TimeInterval

        var artwork: NSImage? = nil
        if let artData = info["kMRMediaRemoteNowPlayingInfoArtworkData"] as? Data {
            artwork = NSImage(data: artData)
        }

        nowPlaying = NowPlayingInfo(
            title: title,
            artist: artist,
            album: album,
            artwork: artwork,
            isPlaying: playing,
            elapsed: elapsed,
            duration: duration
        )
    }
}
