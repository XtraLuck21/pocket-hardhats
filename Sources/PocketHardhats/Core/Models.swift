import Foundation

/// The app's own preference, independent of the macOS display language.
enum CrewLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    static let defaultsKey = "PocketHardhats.language"
    var appName: String { text("Pocket Hardhats", "口袋工地") }
    var nativeName: String { self == .english ? "English" : "简体中文" }
    func text(_ english: String, _ chinese: String) -> String {
        self == .english ? english : chinese
    }
    var source: String { text("Local", "本机") }
    func waiting(_ count: Int) -> String { text("\(count) waiting", "\(count) 等你") }
    func ready(_ count: Int) -> String { text("\(count) ready", "\(count) 待查看") }
    func running(_ count: Int) -> String { text("\(count) running", "\(count) 人运行中") }
}

/// Use the original 96-style encoding so existing preferences keep their colors.
struct WorkerLook: Equatable {
    var helmet: Int
    var face: Int
    var uniform: Int

    init(style: Int) {
        helmet = style % 8
        face = (style / 8 + helmet) % 4
        uniform = style / 32
    }

    var style: Int { uniform * 32 + (face + 8 - helmet) % 4 * 8 + helmet }

    mutating func shuffle() {
        helmet = (helmet + Int.random(in: 1..<8)) % 8
        face = (face + Int.random(in: 1..<4)) % 4
        uniform = (uniform + Int.random(in: 1..<3)) % 3
    }
}

/// A visual assignment never implies a particular kind of Codex work.
enum Occupation: String, CaseIterable, Codable, Sendable {
    case digger, bricklayer, carpenter, drafter, inspector, hauler

    func label(in language: CrewLanguage) -> String {
        switch self {
        case .digger: language.text("Digger", "挖掘工")
        case .bricklayer: language.text("Bricklayer", "砌砖工")
        case .carpenter: language.text("Carpenter", "木工")
        case .drafter: language.text("Drafter", "制图员")
        case .inspector: language.text("Inspector", "检查员")
        case .hauler: language.text("Hauler", "搬运工")
        }
    }
}

enum Activity: String, CaseIterable, Sendable {
    case researching, implementing, testing, waiting, idle, error, unknown
    case running, thinking, generating

    var label: String { label(in: .english) }
    func label(in language: CrewLanguage) -> String {
        switch self {
        case .researching: language.text("Researching", "查资料")
        case .implementing: language.text("Building", "修改文件")
        case .testing: language.text("Testing", "测试中")
        case .waiting: language.text("Needs input", "等你回复")
        case .idle: language.text("Ended", "已结束")
        case .error: language.text("Error", "出错了")
        case .unknown: language.text("Unknown", "未知")
        case .running: language.text("Running", "运行中")
        case .thinking: language.text("Thinking", "思考中")
        case .generating: language.text("Writing", "输出中")
        }
    }

    var working: Bool {
        switch self {
        case .running, .thinking, .generating, .implementing, .researching, .testing: true
        default: false
        }
    }
}

struct CodexProject: Equatable, Sendable {
    let id: String
    let name: String
}

struct Worker: Identifiable, Equatable, Sendable {
    let id: String
    let project: String
    let name: String
    var activity: Activity
    var isRunning: Bool = false
    var parentID: String? = nil
    var agentPath: String? = nil
    var recentPhase: Activity? = nil
    var usesFallbackName = false
    var agentRole: String? = nil
    var subagentSource = false
    var turnStartedAt: TimeInterval? = nil
    var turnEndedAt: TimeInterval? = nil
    var waitingSince: TimeInterval? = nil
    var isReady = false
    var readyToken: String? = nil
    var codexProject: CodexProject? = nil

    // Keep the original working directory for inspection and scoped probes.
    // Group by the stable identifier, never by a mutable or duplicated label.
    var projectKey: String { codexProject.map { "codex:\($0.id)" } ?? project }

    /// A turn spans the full wall-clock interval, including any wait for input.
    func durationText(at now: TimeInterval, in language: CrewLanguage) -> String? {
        guard let start = turnStartedAt, start > 0, now.isFinite else { return nil }
        if active {
            guard turnEndedAt == nil else { return nil }
            return Self.interval(now - start, language)
        }
        guard activity == .idle || activity == .error, let end = turnEndedAt,
              end <= now else { return nil }
        return Self.interval(end - start, language)
    }

    func waitingText(at now: TimeInterval, in language: CrewLanguage) -> String? {
        guard activity == .waiting, let start = turnStartedAt, start > 0,
              turnEndedAt == nil, let asked = waitingSince, asked >= start else { return nil }
        return Self.interval(now - asked, language)
    }

    private static func interval(_ delta: TimeInterval, _ language: CrewLanguage) -> String? {
        guard delta >= 0, delta < Double(Int.max) else { return nil }
        let t = Int(delta)
        if t < 60 { return language.text("\(t)s", "\(t) 秒") }
        let suffix = String(format: "%02d", (t < 3600 ? t : t / 60) % 60)
        if t < 3600 { return language.text("\(t/60)m \(suffix)s", "\(t/60) 分 \(suffix) 秒") }
        return language.text("\(t/3600)h \(suffix)m", "\(t/3600) 小时 \(suffix) 分")
    }

    var seed: Int {
        // Swift's built-in hash changes between launches.
        let value = id.utf8.reduce(UInt64(14695981039346656037)) { ($0 ^ UInt64($1)) &* 1099511628211 }
        return Int(value % 1_000_000)
    }

    var label: String { label(in: .english) }
    func label(in language: CrewLanguage) -> String {
        if ready { return language.text("Ready", "待查看") }
        return (activity == .unknown && isRunning ? Activity.running : activity).label(in: language)
    }
    func displayName(in language: CrewLanguage) -> String {
        usesFallbackName ? language.text("Session ", "会话 ") + id.suffix(6) : name
    }

    /// Only exact role metadata or the final path component can identify a
    /// specialty. Names, ancestors and current tool activity are not roles.
    private func roleTitle(_ raw: String?, in language: CrewLanguage) -> String? {
        guard let raw else { return nil }
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "design", "designer": return language.text("Designer", "设计师")
        case "engineer", "software_engineer": return language.text("Engineer", "工程师")
        case "coder", "programmer": return language.text("Coder", "程序员")
        case "developer": return language.text("Developer", "开发者")
        case "qa", "qa_engineer", "qa engineer", "tester": return language.text("QA", "测试工程师")
        case "reviewer", "code_reviewer": return language.text("Reviewer", "审查员")
        case "researcher": return language.text("Researcher", "研究员")
        case "explorer": return language.text("Explorer", "探索员")
        case "planner": return language.text("Planner", "规划员")
        case "writer": return language.text("Writer", "撰稿人")
        default: return nil
        }
    }

    func subagentRole(in language: CrewLanguage) -> String {
        let leaf = agentPath?.split(separator: "/").last.map(String.init)
        return roleTitle(agentRole, in: language) ?? roleTitle(leaf, in: language)
            ?? language.text("Subagent", "子代理")
    }

    static func isSubagent(parent: String?, path: String?, source: Bool) -> Bool {
        source || !(parent ?? "").isEmpty || (path ?? "").split(separator: "/").count > 1
    }

    var isSubagent: Bool {
        Self.isSubagent(parent: parentID, path: agentPath, source: subagentSource)
    }

    func subagentSubtitle(in language: CrewLanguage) -> String? {
        isSubagent ? subagentRole(in: language) : nil
    }

    // Only the main conversation can ask the user to act. Apply this invariant
    // to every snapshot, including injected fixtures and offline previews.
    var forDisplay: Worker {
        guard isSubagent else { return self }
        var row = self
        row.isReady = false
        row.readyToken = nil
        row.recentPhase = nil
        row.waitingSince = nil
        if active {
            row.activity = .running
            row.isRunning = true
        } else if activity == .error {
            row.activity = .idle
        }
        return row
    }

    var active: Bool { isRunning || activity.working || activity == .waiting }
    var ready: Bool { isReady && activity == .idle && !active && !isSubagent }
    var priority: Int {
        if activity == .waiting { return 0 }
        if ready { return 1 }
        if active { return 2 }
        return 3
    }

    // A project or session takes its place from its highest-ranked member.
    // Only top-level starts move running work.
    private var orderTime: TimeInterval {
        let time: TimeInterval?
        if activity == .waiting {
            time = waitingSince
        } else if active {
            time = isSubagent ? nil : turnStartedAt
        } else {
            time = turnEndedAt
        }
        guard let time, time.isFinite, time > 0 else { return 0 }
        return time
    }

    static func precedes(_ lhs: Worker, _ rhs: Worker) -> Bool {
        // Thread update order changes on every output. Resolve ties independently
        // of query order, including when the source has no usable timestamp.
        (lhs.priority, -lhs.orderTime, lhs.projectKey, lhs.id)
            < (rhs.priority, -rhs.orderTime, rhs.projectKey, rhs.id)
    }
}

struct CrewSession: Identifiable {
    let id: String
    let workers: [Worker]
    var isActive: Bool { workers.contains(where: \.active) }
    var readyCount: Int { workers.filter(\.ready).count }
    var waiting: Int { workers.filter { $0.activity == .waiting }.count }
    var activeCount: Int { workers.filter(\.active).count }
}

struct CrewGroup: Identifiable {
    let project: String
    let workers: [Worker]
    var id: String { workers.first?.projectKey ?? project }
    var directories: [String] { Set(workers.map(\.project)).sorted() }
    var directoryHelp: String { directories.joined(separator: "\n") }
    var title: String { title(in: .english) }
    func title(in language: CrewLanguage) -> String {
        if let label = workers.first?.codexProject?.name, !label.isEmpty { return label }
        let last = (project as NSString).lastPathComponent
        return last.isEmpty ? language.text("Untitled project", "未命名项目") : last
    }
    var readyCount: Int { workers.filter(\.ready).count }
    var waiting: Int { workers.filter { $0.activity == .waiting }.count }

    func header(in language: CrewLanguage, among groups: [CrewGroup]) -> String {
        let label = title(in: language)
        guard groups.contains(where: { $0.id != id && $0.title(in: language) == label }) else { return label }
        guard workers.first?.codexProject != nil else { return project }
        let path = directories.first ?? project
        let folder = (path as NSString).lastPathComponent
        let peers = groups.filter {
            $0.title(in: language) == label &&
                (($0.directories.first ?? $0.project) as NSString).lastPathComponent == folder
        }
        if peers.count == 1 { return label + " · " + folder }
        let shared = peers.filter { $0.directories.first == path }.map(\.id).sorted()
        if shared.count > 1, let index = shared.firstIndex(of: id) {
            return label + " · " + folder + " (\(index + 1))"
        }
        return label + " · " + path
    }

    // Resolve only edges within this project. Never invent a parent for a missing thread.
    var sessions: [CrewSession] {
        let index = Dictionary(workers.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        func root(_ worker: Worker) -> String {
            var node = worker
            var visited = Set<String>()
            while let parent = node.parentID, let next = index[parent] {
                guard visited.insert(node.id).inserted else { return worker.id }
                node = next
            }
            return node.id
        }
        var order: [String] = []
        var families: [String: [Worker]] = [:]
        for worker in workers.sorted(by: Worker.precedes) {
            let id = root(worker)
            if families[id] == nil { order.append(id) }
            families[id, default: []].append(worker)
        }
        return order.compactMap { id in
            guard let head = index[id], let family = families[id] else { return nil }
            // Events can update thread recency multiple times a second. Keep siblings
            // stationary within a priority band so the target of a click stays put.
            let children = family.filter { $0.id != id }.sorted {
                ($0.priority, $0.id) < ($1.priority, $1.id)
            }
            return CrewSession(id: id, workers: [head] + children)
        }
    }
}

enum SourceHealth: Sendable {
    case ready, indexUnavailable, historyUnavailable, busy
}

enum SourceMessage: Equatable, Sendable {
    case loading, empty, indexUnavailable, historyUnavailable, busy, questions, noQuestions
    case custom(String)

    func text(in language: CrewLanguage) -> String {
        switch self {
        case .loading: language.text("Loading local sessions…", "正在读取本机会话…")
        case .empty: language.text("No unarchived sessions found", "暂无未归档的本机会话")
        case .indexUnavailable: language.text("Can’t read local Codex sessions", "无法读取 Codex 本机会话")
        case .historyUnavailable: language.text("Activity history unavailable", "无法读取活动记录 · 状态未知")
        case .busy: language.text("Codex data is busy", "本机数据暂时繁忙")
        case .questions: language.text("Detects structured questions only. Approval requests are not shown.",
                                       "仅识别结构化提问，不含审批")
        case .noQuestions: language.text("This version cannot detect questions.", "此版本无法识别提问")
        case .custom(let string): string
        }
    }
}

struct Snapshot: Equatable, Sendable {
    var workers: [Worker]
    private let message: SourceMessage
    var health: SourceHealth = .ready
    init(workers: [Worker], message: SourceMessage, health: SourceHealth = .ready) {
        self.workers = workers.map(\.forDisplay)
        self.message = message
        self.health = health
    }
    init(workers: [Worker], note: String, health: SourceHealth = .ready) {
        self.init(workers: workers, message: .custom(note), health: health)
    }
    var note: String { note(in: .english) }
    func note(in language: CrewLanguage) -> String {
        (health == .busy ? SourceMessage.busy : message).text(in: language)
    }
    var groups: [CrewGroup] {
        var seen = Set<String>()
        let ordered = workers.sorted(by: Worker.precedes)
        let grouped = Dictionary(grouping: ordered, by: \.projectKey)
        return ordered.compactMap {
            guard seen.insert($0.projectKey).inserted, let members = grouped[$0.projectKey] else { return nil }
            return CrewGroup(project: $0.project, workers: members)
        }
    }
    var readyCount: Int { workers.filter(\.ready).count }
    var waiting: Int { workers.filter { $0.activity == .waiting }.count }
    func menuAttention(in language: CrewLanguage) -> String? {
        let questions = waiting
        if questions > 0 { return language.waiting(questions) }
        let unread = readyCount
        return unread > 0 ? language.ready(unread) : nil
    }

    var primary: Worker? { workers.min(by: Worker.precedes) }
}

/// Fixed examples for offline screenshots and smoke tests.
enum PreviewSamples {
    private static let scenes: [[Activity]] = [
        [.implementing, .waiting, .researching, .idle],
        [.testing, .implementing, .idle, .researching],
        [.error, .testing, .waiting, .unknown],
        [.idle, .idle, .idle, .idle],
        [.running, .running, .running, .idle],
        [.thinking, .generating, .running, .idle]
    ]

    static func snapshot(_ scene: Int, language: CrewLanguage = .english, includeReady: Bool = false) -> Snapshot {
        let states = scenes.indices.contains(scene) ? scenes[scene] : scenes[0]
        let team = scene == 4
        let roles: [String?] = [nil, "designer", "engineer", "qa"]
        let names: [String] = switch language {
        case .english:
            team ? ["Build the platform", "Pip", "Blue", "Bean"]
                 : ["Build the platform", "Set departure time", "Find a ferry route", "Design tickets"]
        case .simplifiedChinese:
            team ? ["搭建月台", "小麦", "阿蓝", "豆丁"] : ["搭建月台", "调整发车时间", "查找航线", "绘制车票"]
        }
        let station = language.text("Moonlight Station", "月光车站")
        let island = language.text("Island Journal", "海岛旅行记")
        return Snapshot(workers: names.indices.map { i in
            let role = team ? roles[i] : nil
            return Worker(id: "preview-\(i)", project: team || i < 2 ? station : island,
                          name: names[i], activity: states[i], isRunning: states[i].working,
                          parentID: role == nil ? nil : "preview-0",
                          agentPath: role.map { "/root/" + $0 }, agentRole: role,
                          isReady: includeReady && states[i] == .idle)
        }, message: .questions)
    }
}
