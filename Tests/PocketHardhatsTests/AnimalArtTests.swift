import AppKit
import XCTest
@testable import PocketHardhats

final class AnimalArtTests: XCTestCase {
    private func pixels(_ animal: Animal, _ activity: Activity, _ frame: Int, dark: Bool,
                        job: Occupation? = nil, ready: Bool = false, helmet: AnimalHelmet? = nil) throws -> Data {
        let image = CrewArt.characterImage(activity: activity, seed: 0, frame: frame, dark: dark,
            occupation: job, ready: ready, animal: AnimalLook(animal, helmet: helmet))
        XCTAssertEqual(image.width, 28)
        XCTAssertEqual(image.height, 28)
        return try XCTUnwrap(image.dataProvider?.data) as Data
    }

    func testEveryAnimalCanPerformEveryTradeInEitherTheme() throws {
        for dark in [false, true] {
            var poses = Set<Data>()
            for animal in Animal.allCases {
                for job in Occupation.allCases {
                    let frames = try (0..<48).map { try pixels(animal, .running, $0, dark: dark, job: job) }
                    XCTAssertGreaterThan(Set(frames).count, 6, "\(animal) \(job)")
                    XCTAssertEqual(frames[0], try pixels(animal, .running, 48, dark: dark, job: job))
                    XCTAssertTrue(poses.insert(frames[0]).inserted)
                }
            }
        }
    }

    func testAnimalFacesStayStillWhileWorkingAndRaisingSigns() throws {
        for animal in Animal.allCases {
            for dark in [false, true] {
                for activity in [Activity.running, .waiting, .idle] {
                    var faces = Set<Data>()
                    var poses = Set<Data>()
                    for frame in 0..<24 {
                        let working = activity == .running
                        let data = try pixels(animal, activity, frame, dark: dark,
                                              job: .carpenter, ready: activity == .idle)
                        poses.insert(data)
                        // Follow the head through hammer strikes and sign hops. Keep ears,
                        // moving props and the helmet outside the eye and mouth sample.
                        let strike = (6...9).contains(frame % 12) ? 1 : 0
                        let hop = (3...5).contains(frame) ? 1 : 0
                        let x = working ? 16 - strike : (animal == .dog ? 11 : 10)
                        let top = working ? max(animal == .rabbit ? 4 : 2, 2 + 2 * strike)
                                          : (animal == .rabbit ? 6 : 4) - hop
                        let eyeRow = top + (animal == .rabbit ? 8 : 7)
                        let center = x + ([Animal.cat, .bear, .penguin].contains(animal) ? 1 : 0)
                        var face = Data()
                        for offset in 0...4 {
                            let left = offset < 2 ? -3 : -2
                            let right = offset < 2 ? (animal == .bear ? 4 : 3) : 2
                            let start = ((eyeRow + offset) * 28 + center + left) * 4
                            face.append(data[start..<(start + (right - left + 1) * 4)])
                        }
                        faces.insert(face)
                    }
                    XCTAssertEqual(faces.count, 1, "\(animal) \(activity) dark=\(dark)")
                    XCTAssertGreaterThan(poses.count, 1, "\(animal) \(activity) should still move")
                }
            }
        }
    }

    func testRestingAnimalsKeepBothEyesOpen() throws {
        let eye = Data([0x4b, 0x2a, 0x22, 0xff])
        for animal in Animal.allCases {
            let center = [Animal.cat, .bear, .penguin].contains(animal) ? 13 : 12
            let top = animal == .rabbit ? 13 : 12
            for dark in [false, true] {
                let resting = try pixels(animal, .idle, 0, dark: dark)
                for x in [center - 3, center + (animal == .bear ? 4 : 3)] {
                    // An open eye is two pixels tall and one pixel wide.
                    let start = (top * 28 + x) * 4
                    let lower = start + 28 * 4
                    XCTAssertEqual(resting[start..<(start + 4)], eye, "\(animal) dark=\(dark)")
                    XCTAssertEqual(resting[lower..<(lower + 4)], eye)
                    XCTAssertNotEqual(resting[(lower + 4)..<(lower + 8)], eye)
                }
            }
        }
    }

    func testSignsOverrideTradeAndRespectStaticFrames() throws {
        for animal in Animal.allCases {
            for dark in [true, false] {
                let flag = try pixels(animal, .idle, 0, dark: dark, ready: true)
                let question = try pixels(animal, .waiting, 0, dark: dark)
                XCTAssertEqual(question, try pixels(animal, .waiting, 0, dark: dark, job: .digger, ready: true))
                XCTAssertEqual(flag, try pixels(animal, .idle, 0, dark: dark, job: .inspector, ready: true))
                XCTAssertNotEqual(flag, try pixels(animal, .idle, 4, dark: dark, ready: true))
                XCTAssertNotEqual(question, try pixels(animal, .waiting, 4, dark: dark))
                let other = try [Activity.error, .idle, .unknown].map { try pixels(animal, $0, 0, dark: dark) }
                XCTAssertEqual(Set(other + [flag, question]).count, 5)
                XCTAssertEqual(other[1], try pixels(animal, .idle, 21, dark: dark))
                XCTAssertEqual(other[2], try pixels(animal, .unknown, 21, dark: dark))
                let hats = try AnimalHelmet.allCases.map { try pixels(animal, .unknown, 0, dark: dark, helmet: $0) }
                XCTAssertEqual(Set(hats).count, AnimalHelmet.allCases.count)
            }
        }
    }

    @MainActor
    func testAnimalMenusAndLocalization() async throws {
        _ = NSApplication.shared
        for language in CrewLanguage.allCases {
            let store = Preview.crew(team: true, language: language)
            let worker = try XCTUnwrap(store.snapshot.workers.first)
            let before = store.snapshot
            store.setCharacterStyle(.animals)
            let menu = WorkerMenu.makeMenu(store, worker)
            let animals = try XCTUnwrap(menu.items[1].submenu)
            let colors = try XCTUnwrap(menu.items[2].submenu)
            XCTAssertEqual(animals.title, language.text("Change animal", "更换动物"))
            XCTAssertEqual(colors.title, language.text("Helmet color", "安全帽颜色"))
            XCTAssertEqual(animals.items.filter { $0.image != nil }.count, 6)
            XCTAssertEqual(colors.items.filter { $0.image != nil }.count, 8)
            for (index, animal) in Animal.allCases.enumerated() {
                animals.performActionForItem(at: index)
                XCTAssertEqual(store.animalLook(for: worker), AnimalLook(animal))
            }
            colors.performActionForItem(at: 0)
            XCTAssertEqual(store.animalLook(for: worker)?.helmet, .amber)
            XCTAssertEqual(store.snapshot, before)
            store.setCharacterStyle(.people)
            XCTAssertEqual(WorkerMenu.makeMenu(store, worker).items[1].submenu?.title,
                           language.text("Change appearance", "更换外观"))
        }
    }
}
