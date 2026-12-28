import SwiftUI
import CryptoKit

@MainActor
final class CrewStore: ObservableObject {
    @Published private(set) var snapshot: Snapshot
    @Published private(set) var collapsed: Set<String> = []
    @Published private(set) var collapsedSessions: Set<String> = []
    @Published private(set) var showingHistory = false
    @Published private(set) var language: CrewLanguage
    @Published private(set) var characterStyle: CharacterStyle
    private let defaults: UserDefaults?
    @Published var paused = false
    @Published var reduced = false
    @Published var navigationFailed = false
    private var opening = false
    private var receipts: ReadyReceipts
    var launchSession: @MainActor (URL) async -> Bool = CodexLauncher.open
    var onOpened: (() -> Void)?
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
        characterStyle = defaults?.string(forKey: CharacterStyle.defaultsKey)
            .flatMap(CharacterStyle.init(rawValue:)) ?? .people
        self.defaults = defaults
        self.home = home
        // An injected snapshot is permanent. Never resolve or watch a Codex database for it.
        local = initialSnapshot == nil ? LocalProvider(home: home, project: project) : nil
        let receipts = ReadyReceipts(defaults: defaults)
        self.receipts = receipts
        snapshot = receipts.applying(to: initialSnapshot ?? Self.loading)
        if let data = defaults?.data(forKey: Self.crewKey),
           let saved = try? JSONDecoder().decode([String: Assignment].self, from: data) {
            assignments = saved
        }
        assign(snapshot.workers)
    }


    private struct Assignment: Codable {
        let automatic: Occupation
        var selected: Occupation?
        var style: Int?
        var animal: Animal?
        var animalHelmet: AnimalHelmet?
    }

    private static let crewKey = "PocketHardhats.assignments.v1"
    private var assignments: [String: Assignment] = [:]
    private var keys: [String: String] = [:]

    private func key(_ worker: Worker) -> String {
        if let cached = keys[worker.id] { return cached }
        let digest = Data(SHA256.hash(data: Data(worker.id.utf8))).base64EncodedString()
        keys[worker.id] = digest
        return digest
    }

    private func saveCrew() {
        guard let defaults, let data = try? JSONEncoder().encode(assignments) else { return }
        defaults.set(data, forKey: Self.crewKey)
    }

    // Balance new workers against their active peers. Never reassign an existing worker.
    private func assign(_ workers: [Worker]) {
        var changed = false
        for group in Dictionary(grouping: workers, by: \.projectKey).values {
            var counts: [Occupation: Int] = [:]
            for live in [true, false] {
                let cohort = group.filter { $0.active == live }
                for member in cohort where assignments[key(member)] != nil {
                    counts[occupation(for: member), default: 0] += 1
                }
                for member in cohort.sorted(by: { $0.id < $1.id }) where assignments[key(member)] == nil {
                    let all = Occupation.allCases
                    let minimum = all.map { counts[$0, default: 0] }.min() ?? 0
                    let choices = all.filter { counts[$0, default: 0] == minimum }
                    let job = choices[member.seed % choices.count]
                    assignments[key(member)] = Assignment(automatic: job)
                    counts[job, default: 0] += 1
                    changed = true
                }
            }
        }
        if changed { saveCrew() }
    }

    func automaticOccupation(for worker: Worker) -> Occupation {
        assignments[key(worker)]?.automatic ?? Occupation.allCases[worker.seed % Occupation.allCases.count]
    }

    func manualOccupation(for worker: Worker) -> Occupation? { assignments[key(worker)]?.selected }

    func occupation(for worker: Worker) -> Occupation {
        manualOccupation(for: worker) ?? automaticOccupation(for: worker)
    }

    func appearance(for worker: Worker) -> Int {
        if let style = assignments[key(worker)]?.style, (0..<96).contains(style) { return style }
        return worker.seed % 96
    }

    private func customize(_ worker: Worker, edit: (inout Assignment) -> Void) {
        let id = key(worker)
        guard var value = assignments[id] else { return }
        edit(&value)
        objectWillChange.send()
        assignments[id] = value
        saveCrew()
    }

    func setOccupation(_ occupation: Occupation?, for worker: Worker) {
        customize(worker) { $0.selected = occupation }
    }

    func setAppearance(_ style: Int?, for worker: Worker) {
        guard style.map({ (0..<96).contains($0) }) ?? true else { return }
        customize(worker) { $0.style = style }
    }

    func setCharacterStyle(_ style: CharacterStyle) {
        guard characterStyle != style else { return }
        characterStyle = style
        defaults?.set(style.rawValue, forKey: CharacterStyle.defaultsKey)
        onChange?()
    }

    func animalLook(for worker: Worker) -> AnimalLook? {
        guard characterStyle == .animals else { return nil }
        let assignment = assignments[key(worker)]
        let species = assignment?.animal ?? Animal(original: automaticOccupation(for: worker))
        return AnimalLook(species, helmet: assignment?.animalHelmet)
    }

    func setAnimal(_ animal: Animal, for worker: Worker) {
        customize(worker) { $0.animal = animal }
    }

    func animalHelmetOverride(for worker: Worker) -> AnimalHelmet? {
        assignments[key(worker)]?.animalHelmet
    }

    func setAnimalHelmet(_ helmet: AnimalHelmet, for worker: Worker) {
        customize(worker) { $0.animalHelmet = helmet }
    }

    func resetAnimal(_ worker: Worker) {
        customize(worker) { $0.animal = nil; $0.animalHelmet = nil }
    }

    func shuffle(_ worker: Worker) {
        let current = occupation(for: worker)
        let next = Occupation.allCases.filter { $0 != current }.randomElement()
        if let look = animalLook(for: worker) {
            customize(worker) {
                $0.selected = next
                $0.animal = Animal.allCases.filter { $0 != look.animal }.randomElement()
                $0.animalHelmet = AnimalHelmet.allCases.filter { $0 != look.helmet }.randomElement()
            }
            return
        }
        var look = WorkerLook(style: appearance(for: worker))
        look.shuffle()
        customize(worker) {
            $0.selected = next
            $0.style = look.style
        }
    }

    func resetWorker(_ worker: Worker) {
        customize(worker) {
            $0.selected = nil
            if characterStyle == .animals {
                $0.animal = nil
                $0.animalHelmet = nil
            } else {
                $0.style = nil
            }
        }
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
            setSnapshot(result)
            if pending { pending = false; refresh() }
        }
    }

    func openSession(_ link: SessionLink) async {
        guard !opening else { return }
        opening = true
        defer { opening = false }
        navigationFailed = false
        guard await launchSession(link.url) else {
            navigationFailed = true
            return
        }
        receipts.acknowledge(link.tokens, defaults: defaults)
        setSnapshot(snapshot)
        onOpened?()
    }

    func setSnapshot(_ source: Snapshot) {
        let next = receipts.applying(to: source)
        guard next != snapshot else { return }
        let waiting = Set(snapshot.workers.filter { $0.activity == .waiting }.map(\.id))
        let ready = Set(snapshot.workers.filter(\.ready).map { $0.readyToken ?? $0.id })
        for group in next.groups {
            for session in group.sessions where session.workers.contains(where: {
                ($0.activity == .waiting && !waiting.contains($0.id)) || ($0.ready && !ready.contains($0.readyToken ?? $0.id))
            }) {
                collapsed.remove(group.id)
                collapsedSessions.remove(session.id)
            }
        }
        collapsed.formIntersection(next.workers.map(\.projectKey))
        collapsedSessions.formIntersection(next.workers.map(\.id))
        assign(next.workers)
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
            let members = group.sessions.filter { $0.isActive || $0.readyCount > 0 }.flatMap(\.workers)
            return members.isEmpty ? nil : CrewGroup(project: group.project, workers: members)
        }
    }

    var listHeight: CGFloat {
        let groups = visibleGroups
        guard !groups.isEmpty else { return 174 }
        var height: CGFloat = 0
        for group in groups {
            height += 34
            guard !collapsed.contains(group.id) else { continue }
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
