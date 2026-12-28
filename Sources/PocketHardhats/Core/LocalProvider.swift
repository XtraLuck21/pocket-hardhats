import Darwin
import Foundation
import SQLite3

/// A bounded, read-only snapshot. Do not fall back to titles, previews, logs,
/// command lines or rollout files when this private schema changes. The only JSON
/// checks are the structured question flags below, evaluated inside SQLite.
struct LocalProvider: Sendable {
    private let home: URL
    private let project: String?

    static var defaultHome: URL {
        if let custom = ProcessInfo.processInfo.environment["CODEX_HOME"], custom.hasPrefix("/") {
            return URL(fileURLWithPath: custom, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
    }

    init(home: URL = LocalProvider.defaultHome, project: String? = nil) {
        // macOS aliases /tmp and /var through /private. Resolve the selected
        // directory once; never follow a symlink in the database filename.
        if let path = realpath(home.path, nil) {
            self.home = URL(fileURLWithPath: String(cString: path), isDirectory: true)
            free(path)
        } else {
            self.home = home
        }
        self.project = project
    }

    // Per-provider cache, never shared across homes or projects. Only IDs and retry
    // deadlines are retained, and membership and status are checked anew before publication.
    private let discovery = Discovery()

    func read(at tick: ContinuousClock.Instant = .now) -> Snapshot {
        do {
            let index = try ReadOnlyDB(home.appendingPathComponent("state_5.sqlite"))
            let sessions = try SessionIndex(index, project: project)
            let recent = try sessions.recent()
            let snapshot: Snapshot
            if recent.isEmpty {
                snapshot = Snapshot(workers: [], message: .empty)
            } else {
                do {
                    snapshot = try readHistory(sessions, recent: recent, at: tick)
                } catch {
                    snapshot = Snapshot(workers: recent, message: .historyUnavailable,
                                        health: error as? ReadFailure == .busy ? .busy : .historyUnavailable)
                }
            }
            try index.validate()
            return snapshot
        } catch {
            return Snapshot(workers: [], message: .indexUnavailable,
                            health: error as? ReadFailure == .busy ? .busy : .indexUnavailable)
        }
    }

    private func readHistory(_ sessions: SessionIndex, recent: [Worker],
                             at tick: ContinuousClock.Instant) throws -> Snapshot {
        let history = try ReadOnlyDB(home.appendingPathComponent("thread_history_1.sqlite"))
        // Only look up the last item for an open turn. These two lookups use
        // existing per-thread and per-turn indexes, never a full history scan.
        // Async questions survive subsequent tool calls. Only examine agent metadata
        // after the last user item in this turn. Never retrieve text or question options.
        let hasQuestions = history.hasColumn("thread_items", "item_json")
        let question = hasQuestions ? """
            CASE WHEN ?2 = 'main' AND t.status = 'inProgress' AND t.completed_at IS NULL THEN (
                SELECT q.created_at_ms FROM thread_items q
                WHERE q.thread_id=t.thread_id AND q.turn_id=t.turn_id
                  AND q.rollout_ordinal > COALESCE((
                      SELECT u.rollout_ordinal FROM thread_items u
                      WHERE u.thread_id=t.thread_id AND u.turn_id=t.turn_id
                        AND u.item_type='userMessage'
                      ORDER BY u.rollout_ordinal DESC LIMIT 1
                  ), -1)
                  AND q.item_type='agentMessage'
                  AND CASE WHEN json_valid(q.item_json) THEN
                      json_extract(q.item_json,'$.delivery') = 'async'
                      AND json_array_length(q.item_json,'$.questions') > 0
                      AND json_type(q.item_json,'$.questions[0].title') = 'text'
                      ELSE 0 END
                ORDER BY q.rollout_ordinal DESC LIMIT 1
            ) END
            """ : "NULL"
        let rows = try history.prepare("""
            SELECT t.status, t.started_at, t.completed_at,
                   i.item_type, i.created_at_ms, i.started_at_ms, i.completed_at_ms, \(question), t.turn_id
            FROM thread_turns t
            LEFT JOIN thread_items i ON i.rowid = CASE WHEN t.status = 'inProgress' THEN (
                SELECT rowid FROM thread_items
                WHERE thread_id = t.thread_id AND turn_id = t.turn_id
                ORDER BY rollout_ordinal DESC LIMIT 1
            ) END
            WHERE t.thread_id = ?1
            ORDER BY t.rollout_ordinal DESC LIMIT 1
            """)
        let receipts = try? ReadReceipts(index: sessions.index, history: history)
        let now = Date().timeIntervalSince1970
        let (tracked, retryUntil, full) = discovery.previous(at: tick)
        let priorIDs = Set(tracked)
        var retries: [String: ContinuousClock.Instant] = [:]
        func activity(_ id: String, child: Bool, checkReceipt: Bool = true) throws -> Evidence {
            // Keep the heartbeat timestamps for all workers. Skip question JSON,
            // receipt reads and completion retries for subagents.
            if hasQuestions { try rows.bind(child ? "child" : "main", at: 2) }
            var key = try sessions.historyID(for: id)
            try rows.bind(key)
            guard try rows.next() else { return Evidence(.unknown) }
            let includeTurn = !child && checkReceipt && (receipts != nil || retryUntil[id] != nil)
            var current = rows.activity(now: now, includeTurn: includeTurn)
            // Ordinals are local to a history. Compare the latest turn times,
            // never let a stale open turn override a later terminal record.
            if key != id, let start = rows.timestamp(1) {
                try rows.bind(id)
                if try rows.next(), let originalStart = rows.timestamp(1), originalStart > start {
                    key = id
                    current = rows.activity(now: now, includeTurn: includeTurn)
                }
            }
            if !child, checkReceipt, let receipts, let turn = current.completedTurn {
                current.isReady = (try? receipts.isUnread(thread: id, historyKey: key, turn: turn)) == true
            }
            // History and receipts commit separately. Only retry previously
            // active threads with a valid completion. A retry grants neither
            // visibility nor unread status and never renews its own deadline.
            if current.completedTurn != nil, !current.isReady, let deadline = retryUntil[id],
               retries.count < SessionIndex.limit {
                retries[id] = deadline
            }
            return current
        }
        var workers = try recent.map { worker in try activity(worker.id, child: worker.isSubagent).apply(to: worker) }
        var seen = Set(workers.map(\.id))
        if workers.count == SessionIndex.limit {
            let candidates = try sessions.candidates(since: full ? nil : Int64(now) - 600)
            for (id, child) in candidates where seen.insert(id).inserted {
                // Older sessions can transition from active to unread. Never
                // query receipts for every historical thread in a full scan.
                let evidence = try activity(id, child: child, checkReceipt: priorIDs.contains(id))
                // Only resolve path and display name for visible workers.
                if evidence.active || evidence.isReady, let worker = try sessions.fetch(id) {
                    workers.append(evidence.apply(to: worker))
                }
            }
            for id in tracked where seen.insert(id).inserted {
                // Re-check eligibility of old cached IDs before reading history.
                guard let worker = try sessions.fetch(id) else { continue }
                let evidence = try activity(id, child: worker.isSubagent)
                if evidence.active || evidence.isReady { workers.append(evidence.apply(to: worker)) }
            }
        }
        // Walk both directions: an active child can have an older supervisor,
        // siblings and finished descendants. Never synthesize a missing parent.
        if recent.count == SessionIndex.limit, let children = sessions.children {
            var included = Dictionary(uniqueKeysWithValues: workers.map { ($0.id, $0) })
            var visited = Set<String>()
            var pending = workers.filter { $0.active || $0.isReady }
            while let worker = pending.popLast() {
                guard visited.insert(worker.id).inserted else { continue }
                try children.bind(worker.id)
                var neighbors = [worker.parentID].compactMap { $0 }
                while try children.next() {
                    if let id = children.text(0) { neighbors.append(id) }
                }
                for id in neighbors where !visited.contains(id) {
                    if let known = included[id] {
                        if known.projectKey == worker.projectKey { pending.append(known) }
                    } else if let member = try sessions.fetch(id), member.projectKey == worker.projectKey {
                        let next = try activity(id, child: member.isSubagent).apply(to: member)
                        included[id] = next
                        workers.append(next)
                        pending.append(next)
                    }
                }
            }
        }
        try history.validate()
        try sessions.index.validate()
        let active = workers.filter(\.active).map(\.id)
        let ready = workers.filter { $0.isReady && priorIDs.contains($0.id) }.map(\.id)
        discovery.record(active: active, ready: ready, retries: retries, full: full, at: tick)
        return Snapshot(workers: workers, message: hasQuestions ? .questions : .noQuestions)
    }
}

private final class Discovery: @unchecked Sendable {
    private let lock = NSLock()
    private var lastScan: ContinuousClock.Instant?
    private var active: [String] = []
    private var ready: [String] = []
    private var retries: [String: ContinuousClock.Instant] = [:]

    func previous(at tick: ContinuousClock.Instant) -> (ids: [String], retryUntil: [String: ContinuousClock.Instant], full: Bool) {
        lock.withLock {
            let full = lastScan.map { $0.duration(to: tick) >= .seconds(60) } ?? true
            var deadlines = retries.filter { $0.value > tick }
            let tracked = active + ready + deadlines.keys
            let expiry = tick.advanced(by: .seconds(30))
            for id in active { deadlines[id] = expiry }
            return (tracked, deadlines, full)
        }
    }

    func record(active: [String], ready: [String], retries: [String: ContinuousClock.Instant],
                full: Bool, at tick: ContinuousClock.Instant) {
        lock.withLock {
            self.active = active
            self.ready = ready
            self.retries = retries
            if full { lastScan = tick }
        }
    }
}

/// A fresh directory for each read transaction keeps project renames in sync.
/// Older Codex databases can lack any of these tables or columns.
private struct ProjectDirectory {
    private var byID: [String: CodexProject] = [:]
    private var roots: [String: Set<String>] = [:]

    init(_ index: ReadOnlyDB) {
        guard let projects = try? index.prepare("SELECT id, name FROM projects") else { return }
        do {
            while try projects.next() {
                guard let id = projects.identifier(0), let name = projects.text(1) else { continue }
                let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !label.isEmpty else { continue }
                byID[id] = CodexProject(id: id, name: label)
            }
        } catch {
            byID.removeAll()
            return
        }
        guard !byID.isEmpty, let paths = try? index.prepare("SELECT project_id, path FROM project_roots") else { return }
        do {
            while try paths.next() {
                guard let id = paths.identifier(0), let path = paths.text(1), path.hasPrefix("/") else { continue }
                roots[Self.key(path), default: []].insert(id)
            }
        } catch {
            // A partial index could make a shared root appear unique.
            roots.removeAll()
        }
    }

    private static func key(_ path: String) -> String {
        var path = path
        while path.count > 1 && path.hasSuffix("/") { path.removeLast() }
        return path
    }

    func resolve(id: String?, cwd: String) -> CodexProject? {
        if let id, !id.isEmpty { return byID[id] }
        guard let matches = roots[Self.key(cwd)], matches.count == 1, let only = matches.first else { return nil }
        return byID[only]
    }
}

private struct SessionIndex {
    static let limit = 30
    let index: ReadOnlyDB
    private let project: String?
    private let filter: String
    private let directory: ProjectDirectory
    private let columns: String
    private let candidateColumns: String
    private let lookup: Rows
    private let rollout: Rows?
    private let owner: Rows?
    let children: Rows?

    init(_ index: ReadOnlyDB, project: String?) throws {
        self.index = index
        directory = ProjectDirectory(index)
        self.project = project
        // Prefer the updated_at index to the low-selectivity archived index.
        let scope = project == nil ? "+archived = 0" : "archived = 0 AND cwd = ?1"
        let internalFilter = index.hasColumn("threads", "thread_source")
            ? "AND thread_source IS NOT 'guardian_review'" : ""
        filter = "\(scope) AND cwd <> '' AND id <> '' \(internalFilter)"
        // Some sessions use <thread UUID>_<history UUID>.jsonl. Only request
        // the filename tail, never open the rollout or expose its directory.
        if index.hasColumn("threads", "rollout_path") {
            rollout = try index.prepare("SELECT substr(rollout_path, -83) FROM threads WHERE id = ?")
            owner = try index.prepare("SELECT 1 FROM threads WHERE id = ? LIMIT 1")
        } else {
            rollout = nil
            owner = nil
        }
        let edges = index.hasColumn("thread_spawn_edges", "parent_thread_id")
            && index.hasColumn("thread_spawn_edges", "child_thread_id")
        let parent = edges
            ? "(SELECT parent_thread_id FROM thread_spawn_edges WHERE child_thread_id = threads.id LIMIT 1)" : "NULL"
        let path = index.hasColumn("threads", "agent_path") ? "agent_path" : "NULL"
        let role = index.hasColumn("threads", "agent_role") ? "agent_role" : "NULL"
        let subagent = index.hasColumn("threads", "thread_source") ? "thread_source = 'subagent'" : "0"
        let projectID = index.hasColumn("threads", "project_id") ? "project_id" : "NULL"
        candidateColumns = "id, \(parent), \(path), \(subagent)"
        columns = "id, cwd, name, agent_nickname, \(parent), \(path), \(role), \(subagent), \(projectID)"
        lookup = try index.prepare("SELECT \(columns) FROM threads WHERE \(filter) AND id = ?2")
        if let project { try lookup.bind(project) }
        // The two ends of a spawn edge may use different roots. fetch()
        // checks any explicit cwd scope before resolving project identity.
        // CROSS JOIN keeps the parent edge index first. Otherwise the planner
        // may enumerate every session in the directory for every child.
        children = edges ? try index.prepare("""
            SELECT e.child_thread_id FROM thread_spawn_edges e
            CROSS JOIN threads t ON e.child_thread_id = t.id
            WHERE e.parent_thread_id = ?1 AND t.archived = 0 \(internalFilter)
            ORDER BY t.updated_at DESC, t.id ASC
            """) : nil
    }

    func historyID(for id: String) throws -> String {
        guard let rollout, let owner else { return id }
        try rollout.bind(id)
        guard try rollout.next(), var suffix = rollout.text(0) else { return id }
        if suffix.hasSuffix(".zst") { suffix.removeLast(4) }
        guard suffix.hasSuffix(".jsonl") else { return id }
        suffix.removeLast(6)
        guard suffix.hasSuffix(id + "_" + String(suffix.suffix(36))) else { return id }
        let key = String(suffix.suffix(36))
        guard UUID(uuidString: id) != nil, UUID(uuidString: key) != nil,
              key != id else { return id }
        // A different indexed session (even archived) owns its own history.
        try owner.bind(key)
        return try owner.next() ? id : key
    }

    func recent() throws -> [Worker] {
        let rows = try index.prepare("""
            SELECT \(columns) FROM threads WHERE \(filter)
            ORDER BY updated_at DESC, id ASC LIMIT \(Self.limit)
            """)
        if let project { try rows.bind(project) }
        var workers: [Worker] = []
        var seen = Set<String>()
        while try rows.next() {
            if let worker = rows.worker(in: directory), seen.insert(worker.id).inserted { workers.append(worker) }
        }
        return workers
    }

    func candidates(since cutoff: Int64?) throws -> [(String, Bool)] {
        let range = cutoff.map { "AND updated_at >= \($0)" } ?? ""
        let rows = try index.prepare("""
            SELECT \(candidateColumns) FROM threads WHERE \(filter) \(range)
            ORDER BY updated_at DESC, id ASC
            """)
        if let project { try rows.bind(project) }
        var candidates: [(String, Bool)] = []
        while try rows.next() {
            guard let id = rows.text(0) else { continue }
            let child = Worker.isSubagent(parent: rows.text(1), path: rows.text(2), source: rows.isTrue(3))
            candidates.append((id, child))
        }
        return candidates
    }

    func fetch(_ id: String) throws -> Worker? {
        try lookup.bind(id, at: 2)
        return try lookup.next() ? lookup.worker(in: directory) : nil
    }
}

/// Optional, read-only receipt lookups. A missing or incompatible table
/// simply leaves unread status unconfirmed. Both queries use primary keys.
private struct ReadReceipts {
    private let receipt: Rows
    private let earlier: Rows

    init(index: ReadOnlyDB, history: ReadOnlyDB) throws {
        receipt = try index.prepare("""
            SELECT first_unread_turn, last_published_turn
            FROM thread_read_receipts WHERE thread_id = ? LIMIT 2
            """)
        earlier = try history.prepare("""
            SELECT 1 FROM thread_turns first JOIN thread_turns last
              ON last.thread_id = first.thread_id
            WHERE first.thread_id = ?1 AND first.turn_id = ?2 AND last.turn_id = ?3
              AND first.status = 'completed'
              AND typeof(first.rollout_ordinal) = 'integer' AND typeof(last.rollout_ordinal) = 'integer'
              AND first.rollout_ordinal >= 0 AND first.rollout_ordinal < last.rollout_ordinal
              AND typeof(first.started_at) = 'integer' AND typeof(first.completed_at) = 'integer'
              AND first.started_at > 0 AND first.started_at <= first.completed_at
              AND first.started_at <= last.started_at AND first.completed_at <= last.completed_at
            LIMIT 2
            """)
    }

    func isUnread(thread: String, historyKey: String, turn: String) throws -> Bool {
        try receipt.bind(thread)
        guard try receipt.next(), let first = receipt.identifier(0),
              receipt.identifier(1) == turn, try !receipt.next() else { return false }
        if first == turn { return true }
        // A range may span several turns. Never compare turn ordinals across
        // threads or borrow a marker from the other side of a split history.
        try earlier.bind(historyKey)
        try earlier.bind(first, at: 2)
        try earlier.bind(turn, at: 3)
        guard try earlier.next() else { return false }
        return try !earlier.next()
    }
}

private struct Evidence {
    let activity: Activity
    let recent: Activity?
    let startedAt: TimeInterval?
    let endedAt: TimeInterval?
    let waitingSince: TimeInterval?
    let completedTurn: String?
    var isReady = false
    var active: Bool { activity.working || activity == .waiting }

    init(_ activity: Activity, startedAt: TimeInterval? = nil, endedAt: TimeInterval? = nil,
         waitingSince: TimeInterval? = nil, recent: Activity? = nil, completedTurn: String? = nil) {
        self.activity = activity
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.waitingSince = waitingSince
        self.recent = recent
        self.completedTurn = completedTurn
    }

    func apply(to worker: Worker) -> Worker {
        var result = worker
        result.activity = activity
        result.isRunning = activity.working
        result.recentPhase = recent
        result.turnStartedAt = startedAt
        result.turnEndedAt = endedAt
        result.waitingSince = waitingSince
        result.isReady = isReady
        if isReady, let completedTurn {
            result.readyToken = ReadyReceipts.token(thread: worker.id, turn: completedTurn)
        }
        return result
    }
}

private enum ReadFailure: Error {
    case unavailable, busy

    init(sqlite result: Int32) {
        self = [SQLITE_BUSY, SQLITE_LOCKED].contains(result & 255) ? .busy : .unavailable
    }
}

/// Guard the transition between inspecting a SQLite header and SQLite opening
/// the file. A read lock in SQLite's SHARED range prevents mode changes and
/// last-writer WAL teardown. It does not prevent a new WAL or a checkpoint.
private final class DatabaseFile {
    let file: URL
    private let handle: FileHandle
    private let original: stat
    let coldWAL: Bool

    init(_ file: URL) throws {
        self.file = file
        let fd = open(file.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else { throw ReadFailure.unavailable }
        handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
            throw ReadFailure.unavailable
        }
        var lock = flock()
        lock.l_type = Int16(F_RDLCK)
        lock.l_whence = Int16(SEEK_SET)
        lock.l_start = 0x40000002
        lock.l_len = 510
        guard fcntl(fd, F_OFD_SETLK, &lock) == 0 else { throw ReadFailure.busy }
        guard let data = try handle.read(upToCount: 100), data.count == 100,
              data.prefix(16) == Data("SQLite format 3\0".utf8),
              data[18] == data[19], [1, 2].contains(data[18]) else { throw ReadFailure.unavailable }

        original = info
        let sidecars = try Self.sidecarCount(file)
        switch (data[18], sidecars) {
        case (1, 0), (2, 2):
            coldWAL = false
        case (2, 0):
            // A cleanly checkpointed DB has a valid page count in the header.
            // Do not trust a truncated file or stale version-valid-for field.
            let raw = Int64(data[16]) * 256 + Int64(data[17])
            let size = raw == 1 ? 65_536 : raw
            let pages = data[28..<32].reduce(Int64(0)) { $0 * 256 + Int64($1) }
            guard size >= 512, size.nonzeroBitCount == 1, pages > 0,
                  size * pages == info.st_size, data[24..<28] == data[92..<96] else {
                throw ReadFailure.unavailable
            }
            coldWAL = true
        default: throw ReadFailure.busy
        }
        try validate()
    }

    private static func sidecarCount(_ file: URL) throws -> Int {
        var count = 0
        for suffix in ["-wal", "-shm", "-journal"] {
            var info = stat()
            if lstat(file.path + suffix, &info) == 0 {
                guard info.st_mode & S_IFMT == S_IFREG else { throw ReadFailure.unavailable }
                if suffix == "-journal" {
                    if info.st_size > 0 { throw ReadFailure.busy }
                } else {
                    count += 1
                }
            } else if errno != ENOENT { throw ReadFailure.unavailable }
        }
        return count
    }

    func validate() throws {
        var info = stat()
        guard lstat(file.path, &info) == 0, info.st_dev == original.st_dev,
              info.st_ino == original.st_ino else { throw ReadFailure.busy }
        if coldWAL {
            guard try Self.sidecarCount(file) == 0, info.st_size == original.st_size,
                  info.st_mtimespec.tv_sec == original.st_mtimespec.tv_sec,
                  info.st_mtimespec.tv_nsec == original.st_mtimespec.tv_nsec,
                  info.st_ctimespec.tv_sec == original.st_ctimespec.tv_sec,
                  info.st_ctimespec.tv_nsec == original.st_ctimespec.tv_nsec else {
                throw ReadFailure.busy
            }
        }
    }
}

private final class ReadOnlyDB {
    private let db: OpaquePointer
    private let source: DatabaseFile

    init(_ url: URL) throws {
        let source = try DatabaseFile(url)
        self.source = source
        // Only use SQLite's no-sidecar path for a verified standalone WAL
        // database. Discard all queried rows if it changes before publication.
        let path = source.coldWAL ? url.absoluteString + "?mode=ro&immutable=1" : url.path
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_NOFOLLOW | (source.coldWAL ? SQLITE_OPEN_URI : 0)
        var connection: OpaquePointer?
        let result = sqlite3_open_v2(path, &connection, flags, nil)
        guard result == SQLITE_OK, let connection else {
            sqlite3_close(connection)
            throw ReadFailure(sqlite: result)
        }
        db = connection
        sqlite3_busy_timeout(db, 75)
        let settings = "PRAGMA query_only=ON; PRAGMA trusted_schema=OFF; PRAGMA temp_store=MEMORY; BEGIN"
        let setup = sqlite3_exec(db, settings, nil, nil, nil)
        guard setup == SQLITE_OK else { throw ReadFailure(sqlite: setup) }
    }

    deinit { sqlite3_close_v2(db) }

    func validate() throws { try source.validate() }

    func hasColumn(_ table: String, _ column: String) -> Bool {
        sqlite3_table_column_metadata(db, "main", table, column, nil, nil, nil, nil, nil) == SQLITE_OK
    }

    func prepare(_ sql: String) throws -> Rows {
        var statement: OpaquePointer?
        let result = sqlite3_prepare_v2(db, sql, -1, &statement, nil)
        guard result == SQLITE_OK, let statement else { throw ReadFailure(sqlite: result) }
        return Rows(statement)
    }
}

private final class Rows {
    private let statement: OpaquePointer

    init(_ statement: OpaquePointer) { self.statement = statement }
    deinit { sqlite3_finalize(statement) }

    func bind(_ value: String, at index: Int32 = 1) throws {
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        guard sqlite3_reset(statement) == SQLITE_OK,
              sqlite3_bind_text(statement, index, value, -1, transient) == SQLITE_OK else {
            throw ReadFailure.unavailable
        }
    }

    func next() throws -> Bool {
        let result = sqlite3_step(statement)
        switch result {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        default: throw ReadFailure(sqlite: result)
        }
    }

    func text(_ index: Int32) -> String? {
        guard sqlite3_column_type(statement, index) == SQLITE_TEXT,
              let bytes = sqlite3_column_text(statement, index) else { return nil }
        return String(validatingCString: UnsafeRawPointer(bytes).assumingMemoryBound(to: CChar.self))
    }

    func identifier(_ index: Int32) -> String? {
        guard let value = text(index), !value.isEmpty,
              value.utf8.count == Int(sqlite3_column_bytes(statement, index)),
              value.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }
        return value
    }

    func timestamp(_ index: Int32) -> TimeInterval? {
        guard sqlite3_column_type(statement, index) == SQLITE_INTEGER else { return nil }
        return Double(sqlite3_column_int64(statement, index)) / (index >= 4 ? 1_000 : 1)
    }

    func isTrue(_ index: Int32) -> Bool { sqlite3_column_int(statement, index) == 1 }

    func worker(in directory: ProjectDirectory) -> Worker? {
        guard let id = text(0), let path = text(1) else { return nil }
        let label = [text(2), text(3)].compactMap {
            $0?.trimmingCharacters(in: .whitespacesAndNewlines)
        }.first { !$0.isEmpty }
        let parent = text(4).flatMap { $0.isEmpty || $0 == id ? nil : $0 }
        return Worker(id: id, project: path, name: label ?? "Session \(id.suffix(6))",
                      activity: .unknown, parentID: parent, agentPath: text(5), usesFallbackName: label == nil,
                      agentRole: text(6), subagentSource: text(4) == id || isTrue(7),
                      codexProject: directory.resolve(id: text(8), cwd: path))
    }

    func activity(now: TimeInterval, includeTurn: Bool) -> Evidence {
        let unknown = Evidence(.unknown)
        guard let start = timestamp(1), start > 0, start <= now else { return unknown }
        switch text(0) {
        case "completed", "interrupted", "failed":
            guard let end = timestamp(2), end >= start, end <= now else { return unknown }
            let status = text(0)
            return Evidence(status == "failed" ? .error : .idle, startedAt: start, endedAt: end,
                            completedTurn: includeTurn && status == "completed" ? identifier(8) : nil)
        case "inProgress":
            guard sqlite3_column_type(statement, 2) == SQLITE_NULL else { return unknown }
            // Fresh evidence must belong to this turn. A rename or pin in the
            // thread index is not evidence of a running turn.
            let latest = [start, timestamp(4), timestamp(5), timestamp(6)].compactMap { $0 }.max() ?? start
            guard latest <= now else { return unknown }
            // Allow an explicit outstanding question to outlive the normal ten-minute
            // heartbeat. Expire unconfirmed abandoned turns after a day.
            if let asked = timestamp(7), asked >= start, asked <= now,
               now - max(asked, latest) <= 86_400 {
                return Evidence(.waiting, startedAt: start, waitingSince: asked)
            }
            guard now - latest <= 600 else { return unknown }
            let running = Evidence(.running, startedAt: start)
            guard let began = timestamp(5), began >= start else { return running }
            let unfinished = sqlite3_column_type(statement, 6) == SQLITE_NULL
            switch text(3) {
            case "reasoning", "agentMessage":
                let phase: Activity = text(3) == "reasoning" ? .thinking : .generating
                if unfinished { return now - began <= 15 ? Evidence(phase, startedAt: start) : running }
                guard let end = timestamp(6), end >= began, now - end <= 15 else { return running }
                return Evidence(.running, startedAt: start, recent: phase)
            case "webSearch" where unfinished && now - began <= 600: return Evidence(.researching, startedAt: start)
            case "fileChange" where unfinished && now - began <= 600: return Evidence(.implementing, startedAt: start)
            default: return running
            }
        default: return unknown
        }
    }
}
