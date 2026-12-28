import Foundation
import SQLite3
import XCTest
@testable import PocketHardhats

/// Persist across store instances, never across test runs or into the app domain.
private final class CrewV2Defaults: UserDefaults {
    var values: [String: Any] = [:]
    override func object(forKey key: String) -> Any? { values[key] }
    override func string(forKey key: String) -> String? { values[key] as? String }
    override func data(forKey key: String) -> Data? { values[key] as? Data }
    override func dictionary(forKey key: String) -> [String: Any]? { values[key] as? [String: Any] }
    override func integer(forKey key: String) -> Int { values[key] as? Int ?? 0 }
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
    override func set(_ value: Int, forKey key: String) { values[key] = value }
    override func removeObject(forKey key: String) { values[key] = nil }
}

final class CrewV2Tests: XCTestCase {
    private func worker(_ id: String, _ activity: Activity = .running, project: String = "/qa/app") -> Worker {
        Worker(id: id, project: project, name: "Synthetic worker", activity: activity, isRunning: activity.working)
    }

    @MainActor
    private func store(_ workers: [Worker], defaults: UserDefaults? = nil) -> CrewStore {
        CrewStore(project: nil, defaults: defaults, initialSnapshot: Snapshot(workers: workers, note: ""))
    }

    func testElapsedTimeUsesCurrentTurnAndChangesLanguageWithoutChangingTheClock() {
        var row = worker("a")
        row.turnStartedAt = 1_000
        for (offset, english, chinese) in [
            (8.75, "8s", "8 秒"), (59.99, "59s", "59 秒"),
            (60, "1m 00s", "1 分 00 秒"), (192, "3m 12s", "3 分 12 秒"),
            (3_600, "1h 00m", "1 小时 00 分"), (5_039, "1h 23m", "1 小时 23 分"),
            (86_400, "24h 00m", "24 小时 00 分")
        ] {
            XCTAssertEqual(row.durationText(at: 1_000 + offset, in: .english), english)
            XCTAssertEqual(row.durationText(at: 1_000 + offset, in: .simplifiedChinese), chinese)
        }
        XCTAssertNil(row.waitingText(at: 1_008, in: .english))
    }

    func testWaitingHasAnIndependentClock() {
        var row = worker("a", .waiting)
        row.turnStartedAt = 1_000
        row.waitingSince = 1_184
        XCTAssertEqual(row.durationText(at: 1_192, in: .english), "3m 12s")
        XCTAssertEqual(row.waitingText(at: 1_192, in: .english), "8s")
        XCTAssertEqual(row.waitingText(at: 1_193, in: .simplifiedChinese), "9 秒")
        row.waitingSince = nil
        XCTAssertNil(row.waitingText(at: 1_192, in: .english))
    }

    func testEndedTimesStayFrozenAfterReceiptOrFailure() {
        for state in [Activity.idle, .error] {
            var row = worker("a", state)
            row.turnStartedAt = 1_000
            row.turnEndedAt = 1_008
            row.isReady = state == .idle
            XCTAssertEqual(row.durationText(at: 1_012, in: .english), "8s")
            row.isReady = false
            XCTAssertEqual(row.durationText(at: 90_000, in: .english), "8s")
            XCTAssertNil(row.waitingText(at: 90_000, in: .english))
        }
    }

    func testMissingOrReversedClocksCannotInventElapsedTime() {
        var row = worker("a")
        XCTAssertNil(row.durationText(at: 100, in: .english))
        row.turnStartedAt = 50
        for invalid in [Double.nan, .infinity, .greatestFiniteMagnitude] {
            XCTAssertNil(row.durationText(at: invalid, in: .english))
        }
        row.turnStartedAt = 101
        XCTAssertNil(row.durationText(at: 100, in: .english))
        var ended = worker("b", .idle)
        ended.turnStartedAt = 50
        XCTAssertNil(ended.durationText(at: 100, in: .english))
        ended.turnEndedAt = 49
        XCTAssertNil(ended.durationText(at: 100, in: .english))
        var waiting = worker("c", .waiting)
        waiting.turnStartedAt = 50
        waiting.waitingSince = 49
        XCTAssertNil(waiting.waitingText(at: 100, in: .english))
        waiting.waitingSince = 101
        XCTAssertNil(waiting.waitingText(at: 100, in: .english))
    }

    @MainActor
    func testReadyOrdersAfterWaitingButBeforeRunningWithoutInflatingCounts() async throws {
        var done = worker("done", .idle)
        done.isReady = true
        XCTAssertEqual(done.label(in: .english), "Ready")
        XCTAssertEqual(done.label(in: .simplifiedChinese), "待查看")
        let idle = worker("idle", .idle)
        let active = worker("busy")
        let question = worker("question", .waiting)
        let model = store([idle, active, done, question])
        XCTAssertEqual(model.snapshot.primary?.id, question.id)
        XCTAssertEqual(model.snapshot.waiting, 1)
        XCTAssertEqual(model.snapshot.workers.filter(\.isRunning).count, 1)
        let group = try XCTUnwrap(model.visibleGroups.first)
        XCTAssertEqual(group.sessions.map(\.id), [question.id, done.id, active.id])
        XCTAssertFalse(try XCTUnwrap(group.sessions.first { $0.id == done.id }).isActive)
        model.toggleHistory()
        XCTAssertEqual(Set(model.visibleGroups.flatMap(\.workers).map(\.id)), Set([idle.id, active.id, done.id, question.id]))
        model.toggleHistory()
        XCTAssertEqual(model.visibleGroups.first?.sessions.count, 3)
        XCTAssertEqual(store([active, done]).snapshot.primary?.id, done.id)
    }

    @MainActor
    func testChildReceiptCannotPromoteEndedFamily() async throws {
        let parent = worker("parent", .idle)
        var child = worker("c", .idle)
        child.parentID = parent.id
        child.isReady = true
        var sibling = worker("s", .idle)
        sibling.parentID = parent.id
        let model = store([parent, sibling, child])
        XCTAssertTrue(model.visibleGroups.isEmpty)
        XCTAssertEqual(model.snapshot.readyCount, 0)
        model.toggleHistory()
        let group = try XCTUnwrap(model.visibleGroups.first)
        let session = try XCTUnwrap(group.sessions.first)
        XCTAssertEqual(session.workers.map(\.id), ["parent", "c", "s"])
        XCTAssertFalse(session.isActive)
        XCTAssertEqual(session.activeCount, 0)
        XCTAssertEqual(session.waiting, 0)
        child.isReady = false
        XCTAssertTrue(store([parent, sibling, child]).visibleGroups.isEmpty)
    }

    @MainActor
    func testUnreadTransitionReopensCollapsedFamilyAndReceiptClearsOnlyAttention() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(".build-qa/ready-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        func write(_ file: String, _ sql: String) throws {
            var db: OpaquePointer?
            defer { sqlite3_close(db) }
            guard sqlite3_open(root.appendingPathComponent(file).path, &db) == SQLITE_OK,
                  sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
                throw NSError(domain: "CrewFixture", code: Int(sqlite3_errcode(db)))
            }
        }
        try write("state_5.sqlite", """
            CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,updated_at INTEGER,archived INTEGER);
            INSERT INTO threads VALUES ('p','/qa','Parent',NULL,1,0),('c','/qa','Child',NULL,2,0);
            CREATE TABLE thread_spawn_edges(child_thread_id TEXT PRIMARY KEY,parent_thread_id TEXT,status TEXT);
            INSERT INTO thread_spawn_edges VALUES ('c','p','active');
            CREATE TABLE thread_read_receipts(thread_id TEXT PRIMARY KEY,first_unread_turn TEXT,revision TEXT,last_published_turn TEXT);
            """)
        try write("thread_history_1.sqlite", """
            CREATE TABLE thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,status TEXT,started_at INTEGER,completed_at INTEGER);
            CREATE TABLE thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,item_type TEXT,
                created_at_ms INTEGER,started_at_ms INTEGER,completed_at_ms INTEGER);
            INSERT INTO thread_turns VALUES ('p','t',1,'completed',100,110),
                ('c','t',1,'inProgress',strftime('%s','now')-30,NULL);
            """)
        let model = CrewStore(project: "/qa", home: root, defaults: nil)
        func refreshUntil(_ predicate: () -> Bool) async throws {
            model.refresh()
            for _ in 0..<100 {
                if predicate() { return }
                try await Task.sleep(for: .milliseconds(20))
            }
            XCTFail("Synthetic store did not reach expected state")
        }
        try await refreshUntil { model.snapshot.workers.count == 2 }
        let child = try XCTUnwrap(model.snapshot.workers.first { $0.id == "c" })
        model.setOccupation(.hauler, for: child)
        model.toggleSession("p")
        model.toggle("/qa")
        try write("state_5.sqlite", "INSERT INTO thread_read_receipts VALUES ('c','t','1','t')")
        try write("thread_history_1.sqlite", """
            UPDATE thread_turns SET status='completed',completed_at=strftime('%s','now') WHERE thread_id='c'
            """)
        try await refreshUntil { model.snapshot.workers.allSatisfy { $0.activity == .idle } }
        XCTAssertEqual(model.snapshot.readyCount, 0)
        XCTAssertTrue(model.collapsedSessions.contains("p"))
        XCTAssertTrue(model.collapsed.contains("/qa"))
        XCTAssertTrue(model.visibleGroups.isEmpty)
        try write("state_5.sqlite", "INSERT INTO thread_read_receipts VALUES ('p','t','1','t')")
        try await refreshUntil { model.snapshot.readyCount == 1 }
        XCTAssertTrue(model.collapsed.isEmpty)
        XCTAssertTrue(model.collapsedSessions.isEmpty)
        XCTAssertEqual(model.visibleGroups.first?.sessions.first?.id, "p")
        XCTAssertEqual(model.visibleGroups.first?.readyCount, 1)
        XCTAssertEqual(model.snapshot.waiting, 0)
        try write("state_5.sqlite", "UPDATE thread_read_receipts SET first_unread_turn=NULL,revision='2'")
        try await refreshUntil { model.snapshot.readyCount == 0 }
        XCTAssertTrue(model.visibleGroups.isEmpty)
        model.toggleHistory()
        let retained = try XCTUnwrap(model.visibleGroups.first?.workers.first { $0.id == "c" })
        XCTAssertEqual(retained.activity, .idle)
        XCTAssertEqual(model.occupation(for: retained), .hauler)
        XCTAssertFalse(retained.active)
    }

    @MainActor
    func testSixOccupationsPerProjectSurviveReorderingRenamingAndActivityChanges() async {
        let a = (0..<6).map { worker("a-\($0)") }
        let b = (0..<6).map { worker("b-\($0)", project: "/qa/other/app") }
        let rows = a + b
        let model = store(rows)
        let all: Set<Occupation> = [.digger, .bricklayer, .carpenter, .drafter, .inspector, .hauler]
        XCTAssertEqual(Set(Occupation.allCases), all)
        XCTAssertEqual(Set(a.map { model.occupation(for: $0) }), all)
        XCTAssertEqual(Set(b.map { model.occupation(for: $0) }), all)
        let changed = rows.reversed().map {
            Worker(id: $0.id, project: $0.project, name: "Renamed", activity: .waiting)
        }
        let reordered = store(changed)
        reordered.setLanguage(.simplifiedChinese)
        for original in rows {
            XCTAssertEqual(model.occupation(for: original), reordered.occupation(for: original))
            XCTAssertEqual(model.appearance(for: original), reordered.appearance(for: original))
        }
    }

    @MainActor
    func testManualOccupationAndAppearanceStaySeparateAndResetOnlyOneWorker() async throws {
        let defaults = CrewV2Defaults()
        let rows = (0..<6).map { worker("crew-\($0)") }
        let model = store(rows, defaults: defaults)
        let target = rows[0]
        let roles = rows.map { model.occupation(for: $0) }
        let looks = rows.map { model.appearance(for: $0) }
        let custom = try XCTUnwrap(Occupation.allCases.first { $0 != roles[0] })
        model.setOccupation(custom, for: target)
        XCTAssertEqual(model.occupation(for: target), custom)
        XCTAssertEqual(model.appearance(for: target), looks[0])
        model.shuffle(target)
        let shuffled = model.appearance(for: target)
        XCTAssertNotEqual(shuffled, looks[0])
        let shuffledTrade = model.occupation(for: target)
        XCTAssertNotEqual(shuffledTrade, custom)
        XCTAssertEqual(rows.dropFirst().map { model.occupation(for: $0) }, Array(roles.dropFirst()))
        XCTAssertEqual(rows.dropFirst().map { model.appearance(for: $0) }, Array(looks.dropFirst()))

        let relaunched = store(Array(rows.reversed()), defaults: defaults)
        XCTAssertEqual(relaunched.occupation(for: target), shuffledTrade)
        XCTAssertEqual(relaunched.appearance(for: target), shuffled)
        relaunched.setOccupation(nil, for: target)
        XCTAssertEqual(relaunched.occupation(for: target), roles[0])
        XCTAssertEqual(relaunched.appearance(for: target), shuffled)
        relaunched.shuffle(rows[1])
        let peer = relaunched.appearance(for: rows[1])
        relaunched.setOccupation(custom, for: target)
        relaunched.resetWorker(target)
        let final = store(rows, defaults: defaults)
        XCTAssertEqual(final.occupation(for: target), roles[0])
        XCTAssertEqual(final.appearance(for: target), looks[0])
        XCTAssertEqual(final.appearance(for: rows[1]), peer)
        XCTAssertEqual(final.snapshot.workers, rows)
    }

    @MainActor
    func testVisualOccupationCannotChangeTheActualRoleOrAttentionState() async throws {
        let root = worker("root", .idle)
        var child = worker("child", .waiting)
        child.parentID = root.id
        child.agentRole = "designer"
        let model = store([root, child])
        for language in CrewLanguage.allCases {
            model.setLanguage(language)
            let labels = Occupation.allCases.map { $0.label(in: language) }
            XCTAssertEqual(Set(labels).count, Occupation.allCases.count)
            XCTAssertFalse(labels.contains(""))
            for job in Occupation.allCases {
                model.setOccupation(job, for: child)
                let current = try XCTUnwrap(model.snapshot.primary)
                XCTAssertEqual(model.occupation(for: current), job)
                XCTAssertEqual(current.displayName(in: language), child.name)
                XCTAssertEqual(current.subagentSubtitle(in: language), child.subagentSubtitle(in: language))
                XCTAssertEqual(current.activity, .running)
                XCTAssertEqual(model.snapshot.waiting, 0)
            }
        }
    }

    @MainActor
    func testPersistedCustomizationsExcludeRawIdentityAndRecoverFromCorruption() async throws {
        let defaults = CrewV2Defaults()
        let row = worker("sensitive-synthetic-thread", project: "/private/example/project")
        let model = store([row], defaults: defaults)
        model.setOccupation(.hauler, for: row)
        model.shuffle(row)
        let data = try XCTUnwrap(defaults.values.values.compactMap { $0 as? Data }.first)
        let text = String(decoding: data, as: UTF8.self)
        for secret in [row.id, row.name, row.project] {
            XCTAssertFalse(text.contains(secret))
            XCTAssertFalse(defaults.values.keys.contains(where: { $0.contains(secret) }))
        }
        for key in Array(defaults.values.keys) { defaults.set(Data([0xFE]), forKey: key) }
        let recovered = store([row], defaults: defaults)
        XCTAssertNil(recovered.manualOccupation(for: row))
        XCTAssertEqual(recovered.occupation(for: row), recovered.automaticOccupation(for: row))
        recovered.setOccupation(.inspector, for: row)
        XCTAssertEqual(store([row], defaults: defaults).occupation(for: row), .inspector)
    }

    @MainActor
    func testShuffleChangesTradeAndAllColorsAcrossTheEntirePalette() async {
        let row = worker("palette")
        let model = store([row])
        let original = model.appearance(for: row)
        for index in 0..<96 {
            model.setAppearance(index, for: row)
            XCTAssertEqual(model.appearance(for: row), index)
            let job = model.occupation(for: row)
            let previous = WorkerLook(style: index)
            XCTAssertEqual(previous.style, index)
            model.shuffle(row)
            let next = model.appearance(for: row)
            let changed = WorkerLook(style: next)
            XCTAssertNotEqual(model.occupation(for: row), job)
            XCTAssertNotEqual(changed.face, previous.face)
            XCTAssertNotEqual(changed.uniform, previous.uniform)
            XCTAssertEqual(model.snapshot.workers, [row])
            XCTAssertTrue((0..<96).contains(next))
            XCTAssertNotEqual(next % 8, index % 8)
        }
        model.setAppearance(42, for: row)
        for invalid in [-1, 96, Int.max] {
            model.setAppearance(invalid, for: row)
            XCTAssertEqual(model.appearance(for: row), 42)
        }
        model.setAppearance(nil, for: row)
        XCTAssertEqual(model.appearance(for: row), original)
    }

    func testMenuReturnsToUnreadAfterQuestionClears() {
        var unread = worker("result", .idle, project: "/other")
        unread.isReady = true
        var question = worker("question", .waiting)
        for language in CrewLanguage.allCases {
            question.activity = .waiting
            question.isRunning = false
            let mixed = Snapshot(workers: [unread, question], note: "")
            XCTAssertEqual(mixed.menuAttention(in: language), language.waiting(1))
            XCTAssertEqual(mixed.primary?.id, question.id)
            XCTAssertEqual(mixed.readyCount, 1)
            question.activity = .running
            question.isRunning = true
            let replied = Snapshot(workers: [question, unread], note: "")
            XCTAssertEqual(replied.menuAttention(in: language), language.ready(1))
            XCTAssertTrue(replied.primary?.ready == true)
            XCTAssertNil(Snapshot(workers: [question], note: "").menuAttention(in: language))
        }
    }

    @MainActor
    func testIsolatedPreferencesNeverLeakIntoOtherStores() async {
        let row = worker("🧱 #?&")
        let a = store([row])
        let b = store([row])
        let before = b.appearance(for: row)
        a.shuffle(row)
        XCTAssertNotEqual(a.appearance(for: row), before)
        XCTAssertEqual(b.appearance(for: row), before)
        XCTAssertEqual(store([row]).appearance(for: row), before)
        XCTAssertEqual(a.snapshot, b.snapshot)
    }
}

extension CrewV2Tests {
    @MainActor
    func testAnimalDefaultsBalanceAndSurviveTradeAndStatusChanges() async throws {
        let defaults = CrewV2Defaults()
        let cast = (0..<6).map { worker("agent-\($0)") }
        let crew = store(cast, defaults: defaults)
        XCTAssertEqual(crew.characterStyle, .people)
        XCTAssertNil(crew.animalLook(for: cast[0]))
        crew.setCharacterStyle(.animals)
        let original = cast.compactMap { crew.animalLook(for: $0) }
        XCTAssertEqual(Set(original.map(\.animal)), Set(Animal.allCases))
        for w in cast { crew.setOccupation(.hauler, for: w) }
        let refreshed = store(cast.reversed().map { worker($0.id, .waiting) }, defaults: defaults)
        XCTAssertEqual(refreshed.characterStyle, .animals)
        XCTAssertEqual(cast.compactMap { refreshed.animalLook(for: $0) }, original)
        XCTAssertTrue(cast.allSatisfy { refreshed.occupation(for: $0) == .hauler })
        XCTAssertEqual(refreshed.snapshot.waiting, 6)
    }

    @MainActor
    func testAnimalCustomizationPreservesLegacyPreferencesAndSessionPrivacy() async throws {
        let defaults = CrewV2Defaults()
        let w = worker("private-session-name")
        let prior = store([w], defaults: defaults)
        prior.setAppearance(54, for: w)
        prior.setOccupation(.inspector, for: w)
        let old = try XCTUnwrap(defaults.data(forKey: "PocketHardhats.assignments.v1"))
        defaults.set("unsupported", forKey: CharacterStyle.defaultsKey)
        let crew = store([w], defaults: defaults)
        XCTAssertEqual(crew.characterStyle, .people)
        crew.setCharacterStyle(.animals)
        XCTAssertEqual(old, defaults.data(forKey: "PocketHardhats.assignments.v1"))
        let automatic = crew.animalLook(for: w)
        crew.setAnimal(.rabbit, for: w)
        crew.setAnimalHelmet(.rose, for: w)
        let restored = store([w], defaults: defaults)
        XCTAssertEqual(restored.animalLook(for: w), AnimalLook(.rabbit, helmet: .rose))
        XCTAssertEqual(restored.occupation(for: w), .inspector)
        restored.shuffle(w)
        XCTAssertNotEqual(restored.animalLook(for: w)?.animal, .rabbit)
        XCTAssertNotEqual(restored.animalLook(for: w)?.helmet, .rose)
        XCTAssertNotEqual(restored.occupation(for: w), .inspector)
        restored.resetWorker(w)
        XCTAssertEqual(restored.animalLook(for: w), automatic)
        restored.setCharacterStyle(.people)
        XCTAssertEqual(restored.appearance(for: w), 54)
        let data = try XCTUnwrap(defaults.data(forKey: "PocketHardhats.assignments.v1"))
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains(w.id))
    }
}
