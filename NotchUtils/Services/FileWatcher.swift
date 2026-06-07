import Foundation

/// Wraps FSEvents to watch a directory tree for file changes.
final class FileWatcher {

    private var stream: FSEventStreamRef?
    private let paths: [String]
    private let latency: CFTimeInterval
    private let callback: @Sendable (_ changedPaths: [String]) -> Void
    private let queue: DispatchQueue

    init(
        paths: [String],
        latency: CFTimeInterval = 0.5,
        queue: DispatchQueue = DispatchQueue(label: "com.nicholaspapano.NotchUtils.FileWatcher"),
        callback: @escaping @Sendable (_ changedPaths: [String]) -> Void
    ) {
        self.paths = paths
        self.latency = latency
        self.queue = queue
        self.callback = callback
    }

    func start() {
        guard stream == nil else { return }

        var ctx = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passRetained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )

        let flags: FSEventStreamCreateFlags = UInt32(
            kFSEventStreamCreateFlagUseCFTypes |
            kFSEventStreamCreateFlagFileEvents |
            kFSEventStreamCreateFlagNoDefer
        )

        stream = FSEventStreamCreate(
            kCFAllocatorDefault,
            { _, info, numEvents, eventPaths, _, _ in
                guard let info else { return }
                let watcher = Unmanaged<FileWatcher>.fromOpaque(info).takeUnretainedValue()
                // With kFSEventStreamCreateFlagUseCFTypes the eventPaths arg is
                // a CFArray (of CFString) passed as UnsafeMutableRawPointer.
                let nsArray = Unmanaged<NSArray>.fromOpaque(eventPaths).takeUnretainedValue()
                guard let paths = nsArray as? [String] else { return }
                let changed = Array(paths.prefix(numEvents))
                watcher.callback(changed)
            },
            &ctx,
            paths as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            latency,
            flags
        )

        guard let stream else { return }
        FSEventStreamSetDispatchQueue(stream, queue)
        FSEventStreamStart(stream)
    }

    func stop() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    deinit { stop() }
}
