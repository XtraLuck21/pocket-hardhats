import AppKit
import XCTest
@testable import PocketHardhats

final class OccupationArtTests: XCTestCase {
    private func raw(_ image: CGImage) throws -> Data {
        try XCTUnwrap(image.dataProvider?.data) as Data
    }

    func testTradesAreOnlyVisibleDuringGenericRunning() throws {
        for activity in Activity.allCases {
            let original = try raw(CrewArt.workerImage(activity: activity, seed: 12, frame: 0))
            var variants: Set<Data> = [original]
            for occupation in Occupation.allCases {
                variants.insert(try raw(CrewArt.workerImage(activity: activity, seed: 12,
                                                            frame: 0, occupation: occupation)))
            }
            XCTAssertEqual(variants.count, activity == .running ? 7 : 1, "\(activity)")
        }
    }

    func testEveryTradeMovesThenPausesWithoutLosingIdentity() throws {
        for occupation in Occupation.allCases {
            for dark in [false, true] {
                func pose(_ seed: Int, _ frame: Int) throws -> Data {
                    let image = CrewArt.workerImage(activity: .running, seed: seed, frame: frame,
                                                    dark: dark, occupation: occupation)
                    XCTAssertEqual(image.width, 28)
                    XCTAssertEqual(image.height, 28)
                    XCTAssertFalse(image.shouldInterpolate)
                    return try raw(image)
                }
                let frames = try (0..<CrewArt.occupationFrames).map { try pose(9, $0) }
                XCTAssertEqual(frames[0], try pose(9, 48))
                XCTAssertEqual(frames[0], try pose(9, 144))
                XCTAssertGreaterThanOrEqual(Set(frames.prefix(18)).count, 7, "\(occupation)")
                XCTAssertGreaterThan(Set(frames.suffix(12)).count, 2, "\(occupation)")
                let workers = try (0..<96).map { try pose($0, 0) }
                XCTAssertEqual(Set(workers).count, 96, "\(occupation)")
            }
        }
    }

    @MainActor
    func testReadyHasItsOwnFlagAndMenuMarkerEvenWhenPaused() async throws {
        func marker(_ state: Activity, ready: Bool = false) throws -> Data {
            let icon = CrewArt.menuImage(activity: state, frame: 0, ready: ready)
            XCTAssertTrue(icon.isTemplate)
            XCTAssertEqual(icon.size, NSSize(width: 18, height: 18))
            return try raw(XCTUnwrap(icon.cgImage(forProposedRect: nil, context: nil, hints: nil)))
        }
        let check = try marker(.idle, ready: true)
        for state in Activity.allCases {
            XCTAssertNotEqual(check, try marker(state))
        }
        for dark in [false, true] {
            let flag = try raw(CrewArt.workerImage(activity: .idle, seed: 7, frame: 0, dark: dark, ready: true))
            for state in [Activity.waiting, .idle, .unknown, .error] {
                XCTAssertNotEqual(flag, try raw(CrewArt.workerImage(activity: state, seed: 7, frame: 0, dark: dark)))
            }
            XCTAssertEqual(flag, try raw(CrewArt.workerImage(activity: .idle, seed: 7, frame: 12,
                                                             dark: dark, occupation: .drafter, ready: true)))
        }
    }
}
