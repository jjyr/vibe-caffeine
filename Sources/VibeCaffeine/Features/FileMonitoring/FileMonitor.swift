import Foundation

final class FileMonitor {
    private var sources: [DispatchSourceFileSystemObject] = []
    private var fileDescriptors: [CInt] = []
    private let queue = DispatchQueue(label: "com.vibe-caffeine.FileMonitor")

    var onActivity: (() -> Void)?

    func watch(directories: [URL]) {
        for url in directories {
            guard let fd = openDirectory(url) else { continue }
            fileDescriptors.append(fd)

            let source = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fd,
                eventMask: [.write, .extend],
                queue: queue
            )

            source.setEventHandler { [weak self] in
                DispatchQueue.main.async {
                    self?.onActivity?()
                }
            }

            source.setCancelHandler {
                close(fd)
            }

            source.resume()
            sources.append(source)
        }
    }

    private func openDirectory(_ url: URL) -> CInt? {
        let fd = open(url.path, O_EVTONLY)
        return fd != -1 ? fd : nil
    }

    func stop() {
        sources.forEach { $0.cancel() }
        sources.removeAll()
        fileDescriptors.removeAll()
    }

    deinit { stop() }
}
