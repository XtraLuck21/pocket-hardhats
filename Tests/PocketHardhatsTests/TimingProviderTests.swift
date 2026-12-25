import Foundation
import SQLite3
import XCTest
@testable import PocketHardhats

/// Synthetic local session and history databases. No active Codex connection.
final class TimingProviderTests: XCTestCase {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent(".build-timing/\(UUID())")
    private var state: URL { root.appendingPathComponent("state_5.sqlite") }
    private var history: URL { root.appendingPathComponent("thread_history_1.sqlite") }
    private lazy var provider = LocalProvider(home: root, project: "/fixture")
    private lazy var now = Int(Date().timeIntervalSince1970)
    private let id = UUID().uuidString.lowercased()
    private let turn = UUID().uuidString.lowercased()

    private func write(_ file: URL, _ sql: String) throws {
        var handle: OpaquePointer?
        defer { sqlite3_close(handle) }
        guard sqlite3_open(file.path, &handle) == SQLITE_OK,
              sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK else {
            throw NSError(domain: "TimingFixture", code: Int(sqlite3_errcode(handle)),
                          userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(handle))])
        }
    }

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try write(state, """
            CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,
                updated_at INTEGER,archived INTEGER,rollout_path TEXT);
            INSERT INTO threads VALUES ('\(id)','/fixture','Test',NULL,\(now),0,NULL);
            """)
        try write(history, """
            CREATE TABLE thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,
                status TEXT,started_at INTEGER,completed_at INTEGER,PRIMARY KEY(thread_id,turn_id));
            CREATE UNIQUE INDEX by_ordinal ON thread_turns(thread_id,rollout_ordinal);
            CREATE TABLE thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,
                item_type TEXT,created_at_ms INTEGER,started_at_ms INTEGER,completed_at_ms INTEGER,item_json TEXT);
            INSERT INTO thread_turns VALUES ('\(id)','\(turn)',10,'inProgress',\(now-120),NULL);
            """)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: root)
    }

    private func worker() throws -> Worker {
        let snapshot = provider.read()
        XCTAssertEqual(snapshot.health, .ready)
        return try XCTUnwrap(snapshot.workers.first { $0.id == id })
    }

    func testTurnClockSurvivesEveryLivePhaseAndIndexRename() throws {
        let tick = (now - 2) * 1000
        let phases: [(String, Activity)] = [
            ("reasoning", .thinking), ("agentMessage", .generating), ("webSearch", .researching),
            ("fileChange", .implementing), ("commandExecution", .running)
        ]
        try write(history, "INSERT INTO thread_items VALUES ('\(id)','\(turn)',11,'tool',\(tick),\(tick),NULL,NULL)")
        try write(state, "UPDATE threads SET name='renamed',updated_at=\(now-1)")
        for (kind, activity) in phases {
            try write(history, "UPDATE thread_items SET item_type='\(kind)'")
            let current = try worker()
            XCTAssertEqual(current.activity, activity)
            XCTAssertEqual(current.turnStartedAt, Double(now - 120))
            XCTAssertNil(current.turnEndedAt)
            XCTAssertNil(current.waitingSince)
            XCTAssertFalse(current.isReady)
        }
        try write(history, "UPDATE thread_items SET item_type='reasoning',completed_at_ms=\(tick+500)")
        XCTAssertEqual(try worker().turnStartedAt, Double(now - 120))
        XCTAssertEqual(try worker().recentPhase, .thinking)
    }

    func testWaitingStartsAtNewestQuestionAndClearsAfterReplyOrNewTurn() throws {
        let tick = now * 1000
        let marker = #"{"delivery":"async","questions":[{"title":"fixture"}]}"#
        try write(history, """
            INSERT INTO thread_items VALUES
              ('\(id)','\(turn)',11,'agentMessage',\(tick-52000),NULL,NULL,'\(marker)'),
              ('\(id)','\(turn)',12,'agentMessage',\(tick-23750),NULL,NULL,'\(marker)'),
              ('\(id)','\(turn)',13,'commandExecution',\(tick-2000),NULL,NULL,NULL);
            """)
        let waiting = try worker()
        XCTAssertEqual(waiting.activity, .waiting)
        XCTAssertEqual(waiting.turnStartedAt, Double(now - 120))
        XCTAssertEqual(waiting.waitingSince, Double(now) - 23.75)
        XCTAssertNil(waiting.turnEndedAt)
        XCTAssertFalse(waiting.isReady)
        try write(history, "INSERT INTO thread_items VALUES ('\(id)','\(turn)',14,'userMessage',\(tick-1000),NULL,NULL,NULL)")
        let resumed = try worker()
        XCTAssertEqual(resumed.turnStartedAt, waiting.turnStartedAt)
        XCTAssertNil(resumed.waitingSince)
        try write(history, "INSERT INTO thread_turns VALUES ('\(id)','next',15,'inProgress',\(now-1),NULL)")
        XCTAssertEqual(try worker().turnStartedAt, Double(now - 1))
        XCTAssertNil(try worker().waitingSince)
    }

    func testTerminalClocksAreFixedAndNoReceiptMeansNoReady() throws {
        for status in ["completed", "interrupted", "failed"] {
            try write(history, "UPDATE thread_turns SET status='\(status)',completed_at=\(now-35)")
            let ended = try worker()
            XCTAssertEqual(ended.activity, status == "failed" ? .error : .idle)
            XCTAssertEqual(ended.turnStartedAt, Double(now - 120))
            XCTAssertEqual(ended.turnEndedAt, Double(now - 35))
            XCTAssertNil(ended.waitingSince)
            XCTAssertFalse(ended.isReady)
        }
    }

    func testInvalidOrStaleTimesDoNotStartTimers() throws {
        for values in [
            "status='completed',started_at=\(now-10),completed_at=\(now-20)",
            "status='completed',started_at=\(now-10),completed_at=\(now+300)",
            "status='failed',started_at=0,completed_at=\(now)",
            "status='interrupted',started_at=\(now-300),completed_at=NULL",
            "status='inProgress',started_at=\(now-7200),completed_at=NULL",
            "status='inProgress',started_at=\(now+300),completed_at=NULL",
            "status='inProgress',started_at=\(now-30),completed_at=\(now)",
            "status='futureStatus',started_at=\(now-30),completed_at=NULL"
        ] {
            try write(history, "UPDATE thread_turns SET \(values)")
            let unknown = try worker()
            XCTAssertEqual(unknown.activity, .unknown)
            XCTAssertNil(unknown.turnStartedAt)
            XCTAssertNil(unknown.turnEndedAt)
            XCTAssertNil(unknown.waitingSince)
            XCTAssertFalse(unknown.isReady)
        }
    }
}

extension TimingProviderTests {
    private func installReceipt() throws {
        try write(state, """
            CREATE TABLE thread_read_receipts(thread_id TEXT PRIMARY KEY,first_unread_turn TEXT,
                revision TEXT NOT NULL,last_published_turn TEXT);
            INSERT INTO thread_read_receipts VALUES ('\(id)','\(turn)','1','\(turn)');
            """)
    }

    private func finish() throws {
        try write(history, "UPDATE thread_turns SET status='completed',completed_at=\(now-20)")
    }

    func testReadyOnlyForValidCompletedLatestTurnAndClearsWhenRead() throws {
        try installReceipt()
        XCTAssertFalse(try worker().isReady)
        try finish()
        let unread = try worker()
        XCTAssertEqual(unread.activity, .idle)
        XCTAssertFalse(unread.active)
        XCTAssertTrue(unread.isReady)
        XCTAssertEqual(unread.readyToken, ReadyReceipts.token(thread: unread.id, turn: turn))
        XCTAssertEqual(unread.turnEndedAt, Double(now - 20))
        try write(state, "UPDATE thread_read_receipts SET first_unread_turn=NULL,revision='2'")
        XCTAssertFalse(try worker().isReady)
        try write(state, "UPDATE thread_read_receipts SET first_unread_turn='\(turn)',revision='3'")
        XCTAssertTrue(try worker().isReady)
        for status in ["failed", "interrupted", "inProgress", "unknown"] {
            try write(history, "UPDATE thread_turns SET status='\(status)'")
            XCTAssertFalse(try worker().isReady)
        }
        try write(history, "UPDATE thread_turns SET status='completed',completed_at=\(now+5)")
        XCTAssertFalse(try worker().isReady)
        try finish()
        try write(history, "INSERT INTO thread_turns VALUES ('\(id)','newer',11,'completed',\(now-10),\(now-1))")
        XCTAssertFalse(try worker().isReady)
    }

    func testMalformedIncompatibleOrAmbiguousReceiptsNeverMarkReadyOrBreakHistory() throws {
        try finish()
        try installReceipt()
        for invalid in ["NULL", "''", "'not-a-turn'", "' \(turn)'", "'\(turn)' || char(0)", "cast('\(turn)' as blob)"] {
            for column in ["first_unread_turn", "last_published_turn", "thread_id"] {
                if column == "thread_id" && invalid == "NULL" { continue }
                try write(state, """
                    UPDATE thread_read_receipts SET thread_id='\(id)',first_unread_turn='\(turn)',last_published_turn='\(turn)';
                    UPDATE thread_read_receipts SET \(column)=\(invalid);
                    """)
                XCTAssertFalse(try worker().isReady, "\(column) = \(invalid)")
            }
        }
        try write(state, """
            DROP TABLE thread_read_receipts;
            CREATE TABLE thread_read_receipts(thread_id TEXT,first_unread_turn TEXT);
            INSERT INTO thread_read_receipts VALUES ('\(id)','\(turn)');
            """)
        XCTAssertEqual(try worker().activity, .idle)
        XCTAssertFalse(try worker().isReady)
        try write(state, """
            ALTER TABLE thread_read_receipts ADD COLUMN last_published_turn TEXT;
            UPDATE thread_read_receipts SET last_published_turn='\(turn)';
            INSERT INTO thread_read_receipts VALUES ('\(id)',NULL,'\(turn)');
            """)
        XCTAssertFalse(try worker().isReady)
    }

    func testOlderUnreadMarkerMustBeAnEarlierValidTurnInSameHistory() throws {
        try finish()
        try installReceipt()
        try write(state, "UPDATE thread_read_receipts SET first_unread_turn='older'")
        try write(history, """
            INSERT INTO thread_turns VALUES ('another','older',1,'completed',\(now-300),\(now-200));
            """)
        XCTAssertFalse(try worker().isReady)
        try write(history, "UPDATE thread_turns SET thread_id='\(id)' WHERE turn_id='older'")
        XCTAssertTrue(try worker().isReady)
        for invalid in [
            "status='interrupted'", "status='failed'", "completed_at=NULL",
            "completed_at=\(now-310)", "completed_at=\(now-1)", "started_at=\(now-50)",
            "rollout_ordinal=-1", "rollout_ordinal='abc'", "rollout_ordinal=NULL"
        ] {
            try write(history, """
                UPDATE thread_turns SET rollout_ordinal=1,status='completed',
                   started_at=\(now-300),completed_at=\(now-200) WHERE turn_id='older';
                UPDATE thread_turns SET \(invalid) WHERE turn_id='older';
                """)
            XCTAssertFalse(try worker().isReady, invalid)
        }
    }

    func testSplitHistoryRequiresReceiptOnCanonicalThreadAndRangeInSelectedHistory() throws {
        try finish()
        try installReceipt()
        let key = UUID().uuidString.lowercased()
        try write(state, "UPDATE threads SET rollout_path='/fixture/rollout-\(id)_\(key).jsonl'")
        try write(history, "UPDATE thread_turns SET thread_id='\(key)'")
        XCTAssertTrue(try worker().isReady)
        try write(state, "UPDATE thread_read_receipts SET thread_id='\(key)'")
        XCTAssertFalse(try worker().isReady)
        try write(state, "UPDATE thread_read_receipts SET thread_id='\(id)',first_unread_turn='older'")
        try write(history, "INSERT INTO thread_turns VALUES ('\(id)','older',1,'completed',\(now-300),\(now-200))")
        XCTAssertFalse(try worker().isReady)
        try write(history, "UPDATE thread_turns SET thread_id='\(key)' WHERE turn_id='older'")
        XCTAssertTrue(try worker().isReady)
    }

    private func moveOutsideRecentLimit() throws {
        try write(state, """
            UPDATE threads SET updated_at=1;
            WITH RECURSIVE seq(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM seq WHERE n<35)
              INSERT INTO threads(id,cwd,name,updated_at,archived)
              SELECT 'filler-'||n,'/fixture','fixture',\(now),0 FROM seq;
            """)
    }

    func testPriorActiveOutsideRecentLimitStaysVisibleUntilReadWithoutScanningOlderReceipts() throws {
        try moveOutsideRecentLimit()
        XCTAssertTrue(try worker().active)
        try finish()
        try installReceipt()
        XCTAssertTrue(try worker().isReady)
        XCTAssertTrue(try worker().isReady)
        let fresh = LocalProvider(home: root, project: "/fixture").read()
        XCTAssertEqual(fresh.workers.count, 30)
        XCTAssertFalse(fresh.workers.contains { $0.id == id })
        try write(state, "UPDATE thread_read_receipts SET first_unread_turn=NULL")
        XCTAssertFalse(provider.read().workers.contains { $0.id == id })
    }
}

extension TimingProviderTests {
    func testLateReceiptRecoversOlderCompletedWorkerWithoutPrematureReady() throws {
        try moveOutsideRecentLimit()
        let start = ContinuousClock.now
        func sample(_ elapsed: Int) -> Worker? {
            provider.read(at: start.advanced(by: .seconds(elapsed))).workers.first { $0.id == id }
        }
        XCTAssertEqual(sample(0)?.active, true)
        try finish()
        XCTAssertNil(sample(1))
        XCTAssertNil(sample(20))
        try installReceipt()
        XCTAssertEqual(sample(30)?.isReady, true)
        XCTAssertEqual(sample(65)?.isReady, true)
        try write(state, "UPDATE thread_read_receipts SET first_unread_turn=NULL")
        XCTAssertNil(sample(66))
        try write(state, "UPDATE thread_read_receipts SET first_unread_turn='\(turn)'")
        XCTAssertNil(sample(67), "Clearing a verified receipt must not start a new retry window")
    }

    func testLateReceiptRetryExpiresAfterThirtySecondsDespiteRepeatedSampling() throws {
        try moveOutsideRecentLimit()
        let start = ContinuousClock.now
        func sample(_ elapsed: Int) -> Worker? {
            provider.read(at: start.advanced(by: .seconds(elapsed))).workers.first { $0.id == id }
        }
        XCTAssertEqual(sample(0)?.active, true)
        try finish()
        XCTAssertNil(sample(1))
        XCTAssertNil(sample(30))
        try installReceipt()
        XCTAssertNil(sample(31))
        XCTAssertNil(sample(65))
    }

    func testLateReceiptRetryBoundsRetainedIDsAndRevalidatesScope() throws {
        try moveOutsideRecentLimit()
        try write(state, """
            WITH RECURSIVE seq(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM seq WHERE n<40)
              INSERT INTO threads(id,cwd,name,updated_at,archived)
              SELECT 'old-'||n,'/fixture','fixture',1,0 FROM seq;
            """)
        try write(history, """
            WITH RECURSIVE seq(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM seq WHERE n<40)
              INSERT INTO thread_turns SELECT 'old-'||n,'\(turn)',1,'inProgress',\(now-120),NULL FROM seq;
            """)
        let start = ContinuousClock.now
        let active = provider.read(at: start).workers.filter(\.active)
        XCTAssertEqual(active.count, 41)
        try finish()
        let pending = provider.read(at: start.advanced(by: .seconds(1)))
        XCTAssertEqual(pending.workers.count, 30)
        XCTAssertFalse(pending.workers.contains(where: \.isReady))
        try installReceipt()
        try write(state, """
            INSERT INTO thread_read_receipts SELECT id,'\(turn)','1','\(turn)' FROM threads WHERE updated_at=1 AND id != '\(id)';
            """)
        let ready = provider.read(at: start.advanced(by: .seconds(2))).workers.filter(\.isReady)
        XCTAssertEqual(ready.count, 30)
        try write(state, "UPDATE threads SET archived=1 WHERE updated_at=1")
        let archived = provider.read(at: start.advanced(by: .seconds(3)))
        XCTAssertEqual(archived.workers.count, 30)
        XCTAssertFalse(archived.workers.contains(where: \.isReady))
    }
}
