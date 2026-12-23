import XCTest
@testable import PocketHardhats

final class CrewTests: XCTestCase {
    func testInputWinsOverErrorsAndActiveWorkAcrossAndWithinCrews() throws {
        let crew = [
            Worker(id: "a", project: "/a/app", name: "Same name", activity: .error),
            Worker(id: "b", project: "/b/app", name: "Same name", activity: .implementing),
            Worker(id: "c", project: "/b/app", name: "Same name", activity: .error),
            Worker(id: "d", project: "/b/app", name: "Same name", activity: .waiting),
            Worker(id: "e", project: "/e/app", name: "🧱", activity: .unknown, isRunning: true)
        ]
        let snapshot = Snapshot(workers: crew, note: "")
        let groups = snapshot.groups
        XCTAssertEqual(groups.count, 3, "Do not merge projects that share a basename")
        XCTAssertEqual(groups.first?.project, "/b/app")
        XCTAssertEqual(groups.first?.workers.first?.id, "d")
        XCTAssertEqual(groups.flatMap(\.workers).map(\.id).sorted(), crew.map(\.id))
        XCTAssertTrue(Snapshot(workers: [], note: "").groups.isEmpty)
    }

    func testIdentityIndependentOfActivityNameAndProject() {
        for id in ["", "🧱口袋工地", String(repeating: "a", count: 1024), UUID().uuidString] {
            let seed = Worker(id: id, project: "/", name: "", activity: .unknown).seed
            XCTAssertGreaterThanOrEqual(seed, 0)
            for activity in Activity.allCases {
                XCTAssertEqual(Worker(id: id, project: "/x", name: "Renamed", activity: activity).seed, seed)
            }
        }
    }

    func testOfflineSamplesCoverAllActivitiesWithoutSharingMutableState() {
        let original = PreviewSamples.snapshot(0)
        let ids = original.workers.map(\.id)
        XCTAssertEqual(ids, ["preview-0", "preview-1", "preview-2", "preview-3"])
        XCTAssertEqual(Set(original.workers.map(\.seed)).count, ids.count)
        var states = Set<Activity>()
        for scene in [4, 2, 3, 0, 1] {
            let snapshot = PreviewSamples.snapshot(scene)
            XCTAssertEqual(snapshot.workers.map(\.id), ids)
            XCTAssertEqual(snapshot.workers.map(\.seed), original.workers.map(\.seed))
            states.formUnion(snapshot.workers.map(\.activity))
        }
        XCTAssertEqual(states, Set(Activity.allCases))
        XCTAssertEqual(PreviewSamples.snapshot(0), original)
    }

    @MainActor
    func testFixedSnapshotUsesNormalActiveAndHistoryFilters() async {
        let ended = PreviewSamples.snapshot(3)
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: ended)
        XCTAssertFalse(store.showingHistory)
        XCTAssertTrue(store.visibleGroups.isEmpty)
        store.toggleHistory()
        XCTAssertEqual(store.visibleGroups.flatMap(\.workers).count, ended.workers.count)
        store.toggleHistory()
        XCTAssertTrue(store.visibleGroups.isEmpty)
        XCTAssertEqual(store.snapshot, ended)

        let team = CrewStore(project: nil, defaults: nil, initialSnapshot: PreviewSamples.snapshot(4))
        XCTAssertEqual(team.visibleGroups.flatMap(\.workers).count, 4)
        XCTAssertEqual(team.visibleGroups.flatMap(\.sessions).first?.activeCount, 3)
    }

    func testNestedAndWaitingAgentsStayWithParentAndWinSessionOrder() throws {
        let workers = [
            Worker(id: "solo", project: "/p", name: "Same name", activity: .running),
            Worker(id: "root", project: "/p", name: "Same name", activity: .idle),
            Worker(id: "leaf", project: "/p", name: "Child 2", activity: .waiting, parentID: "node"),
            Worker(id: "node", project: "/p", name: "Child 1", activity: .idle, parentID: "root")
        ]
        let snapshot = Snapshot(workers: workers, note: "")
        let sessions = snapshot.groups.flatMap(\.sessions)
        XCTAssertEqual(sessions.map(\.id), ["root", "solo"])
        let team = try XCTUnwrap(sessions.first)
        XCTAssertEqual(team.workers.first?.id, "root")
        XCTAssertEqual(team.workers.map(\.id).sorted(), ["leaf", "node", "root"])
        XCTAssertEqual(team.waiting, 1)
        XCTAssertTrue(team.isActive)
        XCTAssertEqual(snapshot.primary?.id, "leaf")
    }

    func testBadParentLinksDoNotLoopDropWorkersOrMergeProjects() {
        let workers = [
            Worker(id: "a", project: "/p", name: "", activity: .idle, parentID: "b"),
            Worker(id: "b", project: "/p", name: "", activity: .idle, parentID: "a"),
            Worker(id: "c", project: "/q", name: "", activity: .idle, parentID: "a"),
            Worker(id: "d", project: "/q", name: "", activity: .idle, parentID: "missing"),
            Worker(id: "e", project: "/q", name: "", activity: .idle, parentID: "e")
        ]
        let sessions = Snapshot(workers: workers, note: "").groups.flatMap(\.sessions)
        XCTAssertEqual(sessions.flatMap(\.workers).map(\.id).sorted(), workers.map(\.id))
        XCTAssertEqual(sessions.first { $0.id == "c" }?.workers.map(\.id), ["c"])
        XCTAssertEqual(sessions.first { $0.id == "d" }?.workers.map(\.id), ["d"])
    }

    func testPreviewTeamHasMainAndThreeDistinctSubagents() throws {
        let snapshot = PreviewSamples.snapshot(4)
        let sessions = snapshot.groups.flatMap(\.sessions)
        XCTAssertEqual(sessions.first?.id, "preview-0")
        XCTAssertEqual(snapshot.workers.dropFirst().compactMap(\.agentRole), ["designer", "engineer", "qa"])
        XCTAssertEqual(sessions.count, 1)
        let session = try XCTUnwrap(sessions.first)
        XCTAssertEqual(session.activeCount, 3)
        XCTAssertEqual(session.workers.first?.id, session.id)
        XCTAssertEqual(session.workers.count, 4)
        XCTAssertEqual(Set(session.workers.map(\.activity)), [.running, .thinking, .generating, .idle])
        XCTAssertTrue(session.workers.dropFirst().allSatisfy { $0.parentID == session.id })
    }
}
