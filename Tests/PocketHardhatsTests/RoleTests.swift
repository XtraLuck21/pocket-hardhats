import Foundation
import SQLite3
import XCTest
@testable import PocketHardhats

final class RoleTests: XCTestCase {
    private func child(_ path: String? = nil, role: String? = nil) -> Worker {
        Worker(id: "child", project: "/fixture", name: "Pip", activity: .running,
               parentID: "session", agentPath: path, agentRole: role)
    }

    func testOnlyRecognizedRoleOrFinalPathComponentIsShown() {
        let examples = [
            ("designer", "Designer", "设计师"), ("engineer", "Engineer", "工程师"),
            ("coder", "Coder", "程序员"), ("qa", "QA", "测试工程师")
        ]
        for (path, english, chinese) in examples {
            let worker = child("/root/other/\(path)")
            XCTAssertEqual(worker.subagentSubtitle(in: .english), english)
            XCTAssertEqual(worker.subagentSubtitle(in: .simplifiedChinese), chinese)
        }
        for path in [nil, "/root", "/root/designer/worker42", "/root/potential_coder"] {
            let worker = child(path, role: "default")
            XCTAssertEqual(worker.subagentSubtitle(in: .english), "Subagent")
            XCTAssertEqual(worker.subagentSubtitle(in: .simplifiedChinese), "子代理")
        }
    }

    func testExplicitRoleAndAttentionPreserveOriginalNameAndIdentity() {
        var worker = child("/root/coder", role: " QA ")
        let seed = worker.seed
        worker.recentPhase = .thinking
        XCTAssertEqual(worker.subagentSubtitle(in: .english), "QA · Just thought")
        worker.activity = .waiting
        XCTAssertEqual(worker.subagentSubtitle(in: .english), "QA · Reply in Codex")
        XCTAssertEqual(worker.subagentSubtitle(in: .simplifiedChinese), "测试工程师 · 请在 Codex 回复")
        XCTAssertEqual(worker.name, "Pip")
        XCTAssertEqual(worker.seed, seed)
    }

    func testRootNeverGetsARoleFromNamePathOrActivity() {
        let main = Worker(id: "session", project: "/fixture", name: "designer",
                          activity: .testing, agentPath: "/root/coder", agentRole: "qa")
        XCTAssertNil(main.subagentSubtitle(in: .english))
        let worker = child("/root/engineer")
        let group = CrewGroup(project: main.project, workers: [worker, main])
        XCTAssertEqual(group.sessions.map(\.id), [main.id])
        XCTAssertEqual(group.sessions.first?.workers.map(\.id), ["session", "child"])
        XCTAssertEqual(group.sessions.first?.workers.first?.displayName(in: .english), "designer")
    }

    func testProviderUsesOptionalRoleAndSourceWithoutInventingParent() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let state = home.appendingPathComponent("state_5.sqlite")
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(state.path, &db), SQLITE_OK)
        defer { sqlite3_close(db) }
        XCTAssertEqual(sqlite3_exec(db, """
            CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,
                                 updated_at INTEGER, archived INTEGER,agent_role TEXT,thread_source TEXT);
            INSERT INTO threads VALUES ('solo','/fixture',NULL,'Milo',1,0,'designer','subagent'),
                                       ('session','/fixture','Original',NULL,2,0,'engineer','user');
            """, nil, nil, nil), SQLITE_OK)
        let snapshot = LocalProvider(home: home, project: "/fixture").read()
        let worker = try XCTUnwrap(snapshot.workers.first { $0.id == "solo" })
        XCTAssertNil(worker.parentID)
        XCTAssertEqual(worker.name, "Milo")
        XCTAssertEqual(worker.subagentSubtitle(in: .english), "Designer")
        XCTAssertEqual(snapshot.groups.first?.sessions.count, 2)
        let root = try XCTUnwrap(snapshot.workers.first { $0.id == "session" })
        XCTAssertNil(root.subagentSubtitle(in: .simplifiedChinese))
    }
}
