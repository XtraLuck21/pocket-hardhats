import Foundation
import Darwin

/// Observe writes without opening a SQLite connection permanently or pinning its WAL.
/// Event notifications carry no data. The provider rechecks every state from scratch.
@MainActor
final class ActivityWatcher {
    private let home: URL
    private let onChange: () -> Void
    private var sources: [String: DispatchSourceFileSystemObject] = [:]
    private var queued: DispatchWorkItem?
    private var enabled = false
    private var epoch = 0

    init(home: URL, onChange: @escaping () -> Void) {
        self.home = home
        self.onChange = onChange
    }

    func start() {
        enabled = true
        install()
    }

    func stop() {
        enabled = false
        epoch &+= 1
        queued?.cancel()
        queued = nil
        for source in sources.values { source.cancel() }
        sources.removeAll()
    }

    private func install() {
        for name in ["", "state_5.sqlite-wal", "thread_history_1.sqlite-wal"] where sources[name] == nil {
            let path = name.isEmpty ? home.path : home.appendingPathComponent(name).path
            let fd = open(path, O_EVTONLY | O_NOFOLLOW | O_CLOEXEC)
            guard fd >= 0 else { continue }
            var info = stat()
            guard fstat(fd, &info) == 0, (info.st_mode & S_IFMT) == (name.isEmpty ? S_IFDIR : S_IFREG)
            else { close(fd); continue }
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd,
                eventMask: [.write, .extend, .delete, .rename, .revoke], queue: .main)
            let token = epoch
            source.setEventHandler { [weak self] in
                guard let self, self.epoch == token, let watched = self.sources[name] else { return }
                if !watched.data.intersection([.delete, .rename, .revoke]).isEmpty {
                    self.sources.removeValue(forKey: name)?.cancel()
                }
                self.schedule()
            }
            source.setCancelHandler { close(fd) }
            sources[name] = source
            source.resume()
        }
    }

    // Throttle on the leading edge of a burst so sustained activity can't starve updates.
    private func schedule() {
        guard enabled, queued == nil else { return }
        let token = epoch
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.epoch == token, self.enabled else { return }
            self.queued = nil
            self.install()
            self.onChange()
        }
        queued = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(350), execute: work)
    }

    deinit {
        for source in sources.values { source.cancel() }
    }
}
