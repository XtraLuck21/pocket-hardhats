import AppKit
import XCTest
@testable import PocketHardhats

/// Keep every preference read, write and policy transition in memory.
private final class DockDefaults: UserDefaults {
    var flags: [String: Bool] = [:]
    var writes = 0
    override func bool(forKey key: String) -> Bool { flags[key] ?? false }
    override func set(_ value: Bool, forKey key: String) {
        flags[key] = value
        writes += 1
    }
}

@MainActor
private final class DockFixture {
    var requests: [Bool] = []
    var visible = false
    var refuseDock = false
    let defaults = DockDefaults()

    func make(isolated: Bool = false) -> SystemPreferences {
        SystemPreferences(defaults: isolated ? nil : defaults, currentDock: { self.visible }) { enabled in
            self.requests.append(enabled)
            guard !self.refuseDock else { return false }
            self.visible = enabled
            return true
        }
    }
}

@MainActor
final class SystemPreferencesTests: XCTestCase {
    func testFirstLaunchDoesNotWriteAndDockChoiceSurvivesRestart() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        settings.applyInitialDock()
        XCTAssertFalse(settings.showInDock)
        XCTAssertEqual(fixture.defaults.writes, 0)
        XCTAssertTrue(fixture.requests.isEmpty)
        settings.setDock(true)
        XCTAssertEqual(fixture.defaults.flags["PocketHardhats.showInDock"], true)
        fixture.visible = false
        let restarted = fixture.make()
        restarted.applyInitialDock()
        XCTAssertTrue(fixture.visible && restarted.showInDock)
        XCTAssertEqual(fixture.defaults.writes, 1)
        restarted.setDock(false)
        XCTAssertFalse(fixture.visible)
        XCTAssertFalse(fixture.make().showInDock)
        XCTAssertEqual(fixture.requests, [true, true, false])
    }

    func testDockFailureReflectsActualPolicyWithoutPersistingFailedChoice() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        fixture.refuseDock = true
        settings.setDock(true)
        XCTAssertTrue(settings.dockFailed)
        XCTAssertFalse(settings.showInDock)
        XCTAssertEqual(fixture.defaults.writes, 0)
        fixture.refuseDock = false
        settings.setDock(true)
        XCTAssertTrue(settings.showInDock)
        XCTAssertFalse(settings.dockFailed)
        fixture.refuseDock = true
        settings.setDock(false)
        XCTAssertTrue(settings.dockFailed && settings.showInDock)
        fixture.visible = false
        let restarted = fixture.make()
        restarted.applyInitialDock()
        XCTAssertTrue(restarted.dockFailed)
        XCTAssertFalse(restarted.showInDock)
        XCTAssertEqual(fixture.defaults.writes, 1)
        XCTAssertEqual(fixture.defaults.flags["PocketHardhats.showInDock"], true)
    }

    func testRepeatedDockCyclesOnlyRequestNecessaryPolicyChanges() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        for _ in 0..<3 {
            for enabled in [true, false] {
                settings.setDock(enabled)
                settings.setDock(enabled)
                XCTAssertEqual(settings.showInDock, enabled)
                XCTAssertEqual(fixture.visible, enabled)
                XCTAssertFalse(settings.dockFailed)
            }
        }
        XCTAssertEqual(fixture.requests, [true, false, true, false, true, false])
        XCTAssertEqual(fixture.defaults.flags["PocketHardhats.showInDock"], false)
    }

    func testIsolatedDockChangesDoNotAlterSavedPreference() async {
        let fixture = DockFixture()
        fixture.defaults.flags["PocketHardhats.showInDock"] = true
        let isolated = fixture.make(isolated: true)
        XCTAssertFalse(isolated.showInDock)
        isolated.setDock(true)
        isolated.setDock(false)
        XCTAssertEqual(fixture.requests, [true, false])
        XCTAssertEqual(fixture.defaults.writes, 0)
        XCTAssertTrue(fixture.make().showInDock)
    }

    func testPolicyChangeCallbackRunsOnlyForActualUserChanges() async {
        let fixture = DockFixture()
        fixture.defaults.flags["PocketHardhats.showInDock"] = true
        let settings = fixture.make()
        var changes: [Bool] = []
        settings.willChangeDock = { enabled in
            XCTAssertNotEqual(fixture.visible, enabled)
            changes.append(enabled)
        }
        settings.applyInitialDock()
        XCTAssertTrue(fixture.visible)
        XCTAssertTrue(changes.isEmpty)
        settings.setDock(true)
        settings.setDock(false)
        settings.setDock(false)
        settings.setDock(true)
        XCTAssertEqual(changes, [false, true])
    }

    func testHidingDockDoesNotPresentClosedSettings() async throws {
        _ = NSApplication.shared
        let fixture = DockFixture()
        let settings = fixture.make(isolated: true)
        let store = CrewStore(project: nil, defaults: nil)
        let controller = SettingsController(store: store, preferences: settings)
        let window = try XCTUnwrap(controller.window)
        XCTAssertFalse(window.isVisible)
        settings.setDock(true)
        settings.setDock(false)
        XCTAssertEqual(fixture.requests, [true, false])
        XCTAssertTrue(controller.window === window)
        XCTAssertFalse(window.isVisible)
    }

    func testImmediateHideDoesNotWaitForWindowClose() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        settings.setDock(true)
        settings.setDock(false)
        XCTAssertFalse(settings.showInDock || fixture.visible || settings.dockFailed)
        XCTAssertEqual(fixture.requests, [true, false])
        XCTAssertEqual(fixture.defaults.flags[SystemPreferences.dockKey], false)
    }

    func testRapidReversalIsFinalWithoutDelayedWork() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        settings.setDock(true)
        for _ in 0..<3 {
            settings.setDock(false)
            XCTAssertFalse(fixture.visible)
            settings.setDock(true)
        }
        await Task.yield()
        XCTAssertTrue(settings.showInDock && fixture.visible && fixture.make().showInDock)
        XCTAssertEqual(fixture.requests, [true, false, true, false, true, false, true])
    }

    func testReopenUsesImmediateChoice() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        settings.setDock(true)
        settings.setDock(false)
        let restarted = fixture.make()
        restarted.applyInitialDock()
        XCTAssertFalse(restarted.showInDock || fixture.visible)
        XCTAssertEqual(fixture.requests, [true, false])
    }

    func testFailedImmediateHideRestoresSwitchAndAllowsRetry() async {
        let fixture = DockFixture()
        let settings = fixture.make()
        settings.setDock(true)
        fixture.refuseDock = true
        settings.setDock(false)
        XCTAssertTrue(settings.showInDock && fixture.visible && settings.dockFailed)
        XCTAssertTrue(fixture.make().showInDock)
        fixture.refuseDock = false
        settings.setDock(false)
        XCTAssertFalse(settings.showInDock || fixture.visible || settings.dockFailed || fixture.make().showInDock)
    }
}
