import AppKit
import XCTest
@testable import PocketHardhats

@MainActor
final class SettingsWindowTests: XCTestCase {
    func testSettingsCanTakeKeysWithoutRequiringApplicationActivation() async throws {
        _ = NSApplication.shared
        let controller = SettingsController(store: CrewStore(project: nil, defaults: nil))
        let window = try XCTUnwrap(controller.window)
        XCTAssertTrue(window is NSPanel)
        XCTAssertTrue(window.styleMask.contains(.nonactivatingPanel))
        XCTAssertTrue(window.canBecomeKey)
        XCTAssertTrue(window.canBecomeMain)
        XCTAssertFalse(window.hidesOnDeactivate)
        XCTAssertEqual(window.level, .normal)
        XCTAssertTrue(window.canHide)
    }

    func testClosingLeavesReusableWindowAndNoDelayedPresentation() async throws {
        _ = NSApplication.shared
        let store = CrewStore(project: nil, defaults: nil)
        let controller = SettingsController(store: store)
        let window = try XCTUnwrap(controller.window)
        XCTAssertFalse(window.isReleasedWhenClosed)
        XCTAssertTrue(window.styleMask.contains(.closable))
        window.close()
        store.setLanguage(.simplifiedChinese)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertTrue(controller.window === window)
        XCTAssertFalse(window.isVisible)
        XCTAssertEqual(window.title, "设置")
    }
}
