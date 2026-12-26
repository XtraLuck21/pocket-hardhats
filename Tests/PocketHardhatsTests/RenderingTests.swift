import AppKit
import XCTest
@testable import PocketHardhats

final class RenderingTests: XCTestCase {
    @MainActor
    func testReadmeCrewShowsQuestionsUnreadResultsAndDistinctRunningWorkers() throws {
        for language in CrewLanguage.allCases {
            let crew = Preview.crew(team: true, language: language)
            let rows = crew.visibleGroups.flatMap(\.sessions).flatMap(\.workers)
            XCTAssertEqual(rows.count, 5)
            XCTAssertEqual(Set(rows.map(\.name)).count, rows.count)
            XCTAssertEqual(crew.snapshot.menuAttention(in: language), language.waiting(1))
            XCTAssertEqual(crew.snapshot.readyCount, 1)
            XCTAssertEqual(rows.first?.activity, .waiting)
            let unread = try XCTUnwrap(rows.first(where: \.ready))
            XCTAssertFalse(unread.isSubagent)
            XCTAssertTrue(unread.ready)
            XCTAssertEqual(unread.durationText(at: Preview.instant, in: language),
                           unread.durationText(at: Preview.instant + 7, in: language))
            let working = rows.filter { $0.activity == .running }
            XCTAssertEqual(working.count, 3)
            XCTAssertEqual(Set(working.map { crew.occupation(for: $0) }).count, 3)
            XCTAssertEqual(Set(rows.map { crew.appearance(for: $0) % 8 }).count, rows.count)
            XCTAssertLessThanOrEqual(crew.listHeight, crew.visibleHeight)
        }
    }

    private func pixels(_ activity: Activity, _ seed: Int, _ frame: Int) throws -> Data {
        let image = CrewArt.workerImage(activity: activity, seed: seed, frame: frame)
        XCTAssertEqual(image.width, 28)
        XCTAssertEqual(image.height, 28)
        XCTAssertFalse(image.shouldInterpolate)
        return try XCTUnwrap(image.dataProvider?.data) as Data
    }

    func testWorkerFrameCyclesAndDistinctIdentities() throws {
        for activity in Activity.allCases {
            var identities = Set<Data>()
            for seed in 0..<96 {
                let frames = try (0..<12).map { try pixels(activity, seed, $0) }
                XCTAssertEqual(frames[0], try pixels(activity, seed, 12))
                XCTAssertGreaterThan(Set(frames).count, 1, "\(activity) \(seed) has no motion")
                identities.insert(frames[0])
            }
            XCTAssertEqual(identities.count, 96, "\(activity) loses a worker's identity")
        }
    }

    @MainActor
    func testMenuFramesAreCompactTemplates() async throws {
        for activity in Activity.allCases {
            var frames = Set<Data>()
            for frame in 0..<12 {
                let image = CrewArt.menuImage(activity: activity, frame: frame)
                XCTAssertTrue(image.isTemplate)
                XCTAssertEqual(image.size, NSSize(width: 18, height: 18))
                let bitmap = try XCTUnwrap(image.cgImage(forProposedRect: nil, context: nil, hints: nil))
                frames.insert(try XCTUnwrap(bitmap.dataProvider?.data) as Data)
            }
            if activity != .idle { XCTAssertGreaterThan(frames.count, 1, "\(activity)") }
        }
    }

    @MainActor
    func testCollapseAndMotionPreserveWaitingPriority() async throws {
        let store = CrewStore(project: nil, defaults: nil, initialSnapshot: PreviewSamples.snapshot(0))
        let expanded = store.size
        XCTAssertEqual(expanded.width, 360)
        let project = try XCTUnwrap(store.visibleGroups.first)
        store.toggle(project.project)
        XCTAssertTrue(store.collapsed.contains(project.project))
        XCTAssertLessThan(store.size.height, expanded.height)
        XCTAssertEqual(store.snapshot.primary?.activity, .waiting)
        XCTAssertEqual(store.snapshot.waiting, 1)
        store.toggle(project.project)
        XCTAssertFalse(store.collapsed.contains(project.project))
        XCTAssertEqual(store.size, expanded)
        store.reduced = true
        XCTAssertFalse(store.moving)
        store.paused = true
        store.reduced = false
        XCTAssertFalse(store.moving)
        store.paused = false
        XCTAssertTrue(store.moving)
    }

    func testDarkFramesUseSeparateCacheAndPreserveSilhouettes() throws {
        for activity in Activity.allCases {
            let light = try pixels(activity, 0, 0)
            let image = CrewArt.workerImage(activity: activity, seed: 0, frame: 0, dark: true)
            let dark = try XCTUnwrap(image.dataProvider?.data) as Data
            XCTAssertEqual(light.count, dark.count)
            XCTAssertNotEqual(light, dark)
            XCTAssertEqual(light, try pixels(activity, 0, 0))
            XCTAssertTrue(stride(from: 3, to: light.count, by: 4).allSatisfy { light[$0] == dark[$0] })
        }
    }
}
