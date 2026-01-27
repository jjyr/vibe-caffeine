import Foundation
import CoreServices

final class FileMonitor {
    private var stream: FSEventStreamRef?
    private let queue = DispatchQueue(label: "com.vibe-caffeine.FileMonitor")

    var onActivity: (() -> Void)?
    var debugLogging = false

    func watch(directories: [URL]) {
        let paths = directories.map { $0.path } as CFArray

        if debugLogging {
            print("[FileMonitor] Watching paths: \(directories.map { $0.path })")
        }

        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )

        let callback: FSEventStreamCallback = { (
            stream, contextInfo, numEvents, eventPaths, eventFlags, eventIds
        ) in
            guard let contextInfo = contextInfo else { return }
            let monitor = Unmanaged<FileMonitor>.fromOpaque(contextInfo).takeUnretainedValue()

            let paths = Unmanaged<CFArray>.fromOpaque(eventPaths).takeUnretainedValue() as! [String]

            if monitor.debugLogging {
                print("[FileMonitor] Detected \(numEvents) events in: \(paths)")
            }

            DispatchQueue.main.async {
                monitor.onActivity?()
            }
        }

        stream = FSEventStreamCreate(
            nil,
            callback,
            &context,
            paths,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            1.0,  // 1 second latency
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes)
        )

        if let stream = stream {
            FSEventStreamSetDispatchQueue(stream, queue)
            FSEventStreamStart(stream)
            if debugLogging {
                print("[FileMonitor] FSEventStream started")
            }
        }
    }

    func stop() {
        if let stream = stream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            self.stream = nil
        }
    }

    deinit { stop() }
}
