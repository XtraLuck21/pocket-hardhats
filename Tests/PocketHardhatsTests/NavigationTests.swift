import Foundation
import XCTest
@testable import PocketHardhats

@MainActor
final class NavigationTests: XCTestCase {
    private func worker(parent: Worker? = nil, project: String = "/site", turn: String? = "first") -> Worker {
        var row = Worker(id: UUID().uuidString.lowercased(), project: project, name: "Same title",
                         activity: turn == nil ? .running : .idle, isRunning: turn == nil,
                         parentID: parent?.id, subagentSource: parent != nil, isReady: turn != nil)
        row.readyToken = turn.map { ReadyReceipts.token(thread: row.id, turn: $0) }
        return row
    }

    private func request(_ model: CrewStore, _ target: Worker) throws -> SessionLink {
        let session = try XCTUnwrap(model.snapshot.groups.flatMap(\.sessions)
            .first { $0.workers.contains(where: { $0.id == target.id }) })
        return try XCTUnwrap(SessionLink(session: session, clicked: target.id))
    }

    func testMainClickDismissesOnlyThatMainTurn() async throws {
        let root = worker(), child = worker(parent: root), nested = worker(parent: child)
        let second = worker(), other = worker(project: "/other/site")
        let raw = Snapshot(workers: [nested, other, child, root, second], note: "")
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: raw)
        store.toggleSession(root.id)
        store.launchSession = { _ in true }
        await store.openSession(try request(store, root))
        XCTAssertEqual(Set(store.snapshot.workers.filter(\.ready).map(\.id)), [second.id, other.id])
        XCTAssertEqual(store.snapshot.menuAttention(in: .english), CrewLanguage.english.ready(2))
        store.setSnapshot(raw)
        XCTAssertEqual(store.snapshot.readyCount, 2)
        store.toggleHistory()
        XCTAssertEqual(store.visibleGroups.flatMap(\.workers).count, 5)
        XCTAssertEqual(try request(store, nested).url.absoluteString, "codex://threads/\(root.id)")
    }

    func testNestedClickNeverAcknowledgesParentOrWritesAChildReceipt() async throws {
        let root = worker(), child = worker(parent: root), nested = worker(parent: child)
        let raw = Snapshot(workers: [root, child, nested], note: "")
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = CrewStore(project: nil, defaults: defaults, initialSnapshot: raw)
        var urls: [URL] = []
        store.launchSession = { urls.append($0); return true }
        await store.openSession(try request(store, nested))
        XCTAssertEqual(urls.map(\.absoluteString), ["codex://threads/\(root.id)"])
        XCTAssertNil(defaults.stringArray(forKey: ReadyReceipts.key))
        XCTAssertEqual(store.snapshot.readyCount, 1)
        await store.openSession(try request(store, root))
        XCTAssertEqual(defaults.stringArray(forKey: ReadyReceipts.key), [try XCTUnwrap(root.readyToken)])
        let reopened = CrewStore(project: nil, defaults: defaults, initialSnapshot: raw)
        XCTAssertEqual(reopened.snapshot.workers.filter(\.ready).map(\.id), [])
    }

    func testNewResultArrivingDuringLaunchSurvivesAndExpands() async throws {
        let root = worker(), child = worker(parent: root)
        let initial = Snapshot(workers: [root, child], note: "")
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: initial)
        var next = root
        next.readyToken = ReadyReceipts.token(thread: root.id, turn: "second")
        let refreshed = Snapshot(workers: [next, child], note: "")
        store.toggleSession(root.id)
        store.launchSession = { [unowned store] _ in store.setSnapshot(refreshed); return true }
        await store.openSession(try request(store, root))
        XCTAssertFalse(store.collapsedSessions.contains(root.id))
        XCTAssertEqual(store.snapshot.workers.filter(\.ready).map(\.id), [root.id])
        store.setSnapshot(refreshed)
        XCTAssertEqual(store.snapshot.readyCount, 1)
    }

    func testPendingQuestionsAndRunningTasksAreNotAcknowledged() async throws {
        var root = worker(turn: nil)
        root.activity = .waiting
        root.waitingSince = 100
        let child = worker(parent: root, turn: nil)
        let initial = Snapshot(workers: [root, child], note: "")
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: initial)
        store.launchSession = { _ in true }
        await store.openSession(try request(store, child))
        await store.openSession(try request(store, root))
        XCTAssertEqual(store.snapshot, initial)
        XCTAssertEqual(store.snapshot.menuAttention(in: .english), CrewLanguage.english.waiting(1))
    }

    func testEveryChildPhaseUsesOnlyLifecycleEvidence() async {
        let root = worker()
        for phase in Activity.allCases {
            var child = worker(parent: root)
            child.activity = phase
            child.waitingSince = 10
            child.recentPhase = .thinking
            let row = Snapshot(workers: [child], note: "").workers[0]
            XCTAssertEqual(row.activity, phase == .unknown ? .unknown : (child.active ? .running : .idle))
            XCTAssertFalse(row.isReady)
            XCTAssertNil(row.readyToken)
            XCTAssertNil(row.waitingSince)
            XCTAssertNil(row.recentPhase)
        }
    }

    func testFailedLaunchPreservesReadyAndRetryDoesNotReenter() async throws {
        let root = worker()
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: Snapshot(workers: [root], note: ""))
        var closes = 0
        store.onOpened = { closes += 1 }
        let link = try request(store, root)
        store.launchSession = { _ in false }
        await store.openSession(link)
        XCTAssertTrue(store.navigationFailed)
        XCTAssertEqual(store.snapshot.readyCount, 1)
        XCTAssertEqual(closes, 0)
        var launches = 0
        store.launchSession = { [unowned store] _ in
            launches += 1
            if launches == 1 { await store.openSession(link) }
            return true
        }
        await store.openSession(link)
        XCTAssertFalse(store.navigationFailed)
        XCTAssertEqual(store.snapshot.readyCount, 0)
        XCTAssertEqual(launches, 1)
        XCTAssertEqual(closes, 1)
    }

    func testMalformedDetachedAndCyclicRootsAreInert() async {
        for id in ["new", "x/y", UUID().uuidString + "?query=invalid", ""] {
            let item = Worker(id: id, project: "/site", name: "", activity: .idle)
            XCTAssertNil(SessionLink.destination(for: CrewSession(id: id, workers: [item])))
        }
        let root = worker()
        var orphan = worker(parent: root), sourceOnly = worker()
        sourceOnly.subagentSource = true
        var cycle = worker(parent: orphan)
        orphan.parentID = cycle.id
        cycle.subagentSource = false
        var detached = worker()
        detached.agentPath = "/root/designer"
        let groups = Snapshot(workers: [orphan, cycle, sourceOnly, detached, worker(parent: root)], note: "").groups
        for family in groups.flatMap(\.sessions) { XCTAssertNil(SessionLink.destination(for: family)) }
        let mixed = CrewSession(id: root.id, workers: [root, worker(parent: root, project: "/other")])
        XCTAssertNil(SessionLink(session: mixed, clicked: root.id))
        XCTAssertNil(SessionLink(session: CrewSession(id: root.id, workers: [root]), clicked: orphan.id))
    }
}
