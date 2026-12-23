import SwiftUI

@MainActor
final class CrewStore: ObservableObject {
    @Published private(set) var snapshot: Snapshot
    @Published private(set) var collapsed: Set<String> = []
    @Published private(set) var collapsedSessions: Set<String> = []
    @Published private(set) var showingHistory = false
    @Published private(set) var language: CrewLanguage
    private let defaults: UserDefaults?
    @Published var paused = false
    @Published var reduced = false
    private let local: LocalProvider?
    private var inFlight = false
    private var pending = false
    private let home: URL
    private lazy var watcher = ActivityWatcher(home: home) { [weak self] in self?.refresh() }
    var onChange: (() -> Void)?
    let turnClock = TurnClock()
    var moving: Bool { !paused && !reduced }

    init(project: String?, home: URL = LocalProvider.defaultHome,
         defaults: UserDefaults? = .standard, language: CrewLanguage? = nil,
         initialSnapshot: Snapshot? = nil) {
        let chosen = language ?? defaults?.string(forKey: CrewLanguage.defaultsKey)
            .flatMap(CrewLanguage.init(rawValue:)) ?? .english
        self.language = chosen
        self.defaults = defaults
        self.home = home
        // An injected snapshot is permanent. Never resolve or watch a Codex database for it.
        local = initialSnapshot == nil ? LocalProvider(home: home, project: project) : nil
        snapshot = initialSnapshot ?? Self.loading
    }

    private static let loading = Snapshot(workers: [], message: .loading)

    func setLanguage(_ next: CrewLanguage) {
        guard next != language else { return }
        language = next
        defaults?.set(next.rawValue, forKey: CrewLanguage.defaultsKey)
        onChange?()
    }

    func refresh() {
        guard let local else { return }
        guard !inFlight else { pending = true; return }
        watcher.start()
        inFlight = true
        Task { [local] in
            let result = await Task.detached(priority: .utility) { local.read() }.value
            inFlight = false
            if result != snapshot { setSnapshot(result) }
            if pending { pending = false; refresh() }
        }
    }

    private func setSnapshot(_ next: Snapshot) {
        let waiting = Set(snapshot.workers.filter { $0.activity == .waiting }.map(\.id))
        for group in next.groups {
            for session in group.sessions where session.workers.contains(where: { $0.activity == .waiting && !waiting.contains($0.id) }) {
                collapsed.remove(group.id)
                collapsedSessions.remove(session.id)
            }
        }
        collapsed.formIntersection(next.workers.map(\.project))
        collapsedSessions.formIntersection(next.workers.map(\.id))
        snapshot = next
        onChange?()
    }

    func toggle(_ project: String) {
        if !collapsed.insert(project).inserted { collapsed.remove(project) }
        onChange?()
    }

    func toggleSession(_ id: String) {
        if !collapsedSessions.insert(id).inserted { collapsedSessions.remove(id) }
        onChange?()
    }

    func toggleHistory() {
        showingHistory.toggle()
        collapsed.removeAll()
        collapsedSessions.removeAll()
        onChange?()
    }

    var visibleGroups: [CrewGroup] {
        let groups = snapshot.groups
        if showingHistory { return groups }
        return groups.compactMap { group in
            let members = group.sessions.filter(\.isActive).flatMap(\.workers)
            return members.isEmpty ? nil : CrewGroup(project: group.id, workers: members)
        }
    }

    var listHeight: CGFloat {
        let groups = visibleGroups
        guard !groups.isEmpty else { return 174 }
        var height: CGFloat = 0
        for group in groups {
            height += 34
            guard !collapsed.contains(group.project) else { continue }
            height += 6
            for session in group.sessions {
                let count = collapsedSessions.contains(session.id) ? 1 : session.workers.count
                height += CGFloat(count) * 64
            }
        }
        return height
    }

    var visibleHeight: CGFloat { min(398, listHeight) }
    var size: CGSize { CGSize(width: 360, height: 54 + visibleHeight + 48) }
}

final class AnimationClock: ObservableObject {
    @Published var frame = 0
}

/// Shared by time labels only. The clock never polls SQLite or drives animation.
@MainActor
final class TurnClock: ObservableObject {
    @Published var now = Date().timeIntervalSince1970
    private var timer: Timer?

    func run(_ needed: Bool) {
        guard needed else {
            timer?.invalidate()
            timer = nil
            return
        }
        guard timer == nil else { return }
        now = Date().timeIntervalSince1970
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.now = Date().timeIntervalSince1970 }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    deinit { timer?.invalidate() }
}
