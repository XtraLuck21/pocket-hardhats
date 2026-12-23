import AppKit
import Combine
import XCTest
@testable import PocketHardhats

/// Never use the application's preference domain, including for simulated relaunches.
private final class AppearanceDefaults: UserDefaults {
    var values: [String: Any] = [:]
    private(set) var writtenKeys: [String] = []

    override func string(forKey key: String) -> String? { values[key] as? String }
    override func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    override func object(forKey key: String) -> Any? { values[key] }
    override func set(_ value: Any?, forKey key: String) {
        writtenKeys.append(key)
        values[key] = value
    }
    override func removeObject(forKey key: String) { set(nil, forKey: key) }
}

@MainActor
final class AppearanceTests: XCTestCase {
    func testFirstLaunchFollowsSystemWithoutWriting() async {
        let defaults = AppearanceDefaults()
        XCTAssertEqual(AppearancePreference(defaults: defaults).choice, .system)
        XCTAssertTrue(defaults.writtenKeys.isEmpty)
    }

    func testRelaunchRestoresEachChoiceIncludingReturnToSystem() async {
        var defaults = AppearanceDefaults()
        let choices: [(AppearanceChoice, String)] = [(.dark, "dark"), (.light, "light"), (.system, "system")]
        for (choice, rawValue) in choices {
            let current = AppearancePreference(defaults: defaults)
            current.select(choice)
            XCTAssertEqual(current.choice, choice)
            XCTAssertEqual(defaults.string(forKey: AppearancePreference.key), rawValue)
            let restored = AppearanceDefaults()
            restored.values = defaults.values
            XCTAssertEqual(AppearancePreference(defaults: restored).choice, choice)
            defaults = restored
        }
    }

    func testInvalidSavedValuesFallBackAndAllowRecovery() async {
        for value in ["", "future-theme", 42, ["dark"]] as [Any] {
            let defaults = AppearanceDefaults()
            defaults.values[AppearancePreference.key] = value
            let preference = AppearancePreference(defaults: defaults)
            XCTAssertEqual(preference.choice, .system)
            preference.select(.light)
            XCTAssertEqual(AppearancePreference(defaults: defaults).choice, .light)
        }
    }

    func testIsolatedChoicesNotifyObserversWithoutLeakingBetweenInstances() async {
        let first = AppearancePreference(defaults: nil)
        let second = AppearancePreference(defaults: nil)
        var changed = false
        let token = first.objectWillChange.sink { _ in changed = true }
        defer { token.cancel() }
        first.select(.dark)
        XCTAssertTrue(changed)
        XCTAssertEqual(first.choice, .dark)
        XCTAssertEqual(second.choice, .system)
        second.select(.light)
        XCTAssertEqual(first.choice, .dark)
        XCTAssertEqual(AppearancePreference(defaults: nil).choice, .system)
    }

    func testChangingAppearancePreservesLanguageAndDockPreferences() async {
        let defaults = AppearanceDefaults()
        defaults.values[CrewLanguage.defaultsKey] = "zh-Hans"
        defaults.values[SystemPreferences.dockKey] = true
        let preference = AppearancePreference(defaults: defaults)
        preference.select(.light)
        preference.select(.dark)
        XCTAssertEqual(Set(defaults.writtenKeys), [AppearancePreference.key])
        XCTAssertEqual(defaults.string(forKey: CrewLanguage.defaultsKey), "zh-Hans")
        XCTAssertTrue(defaults.bool(forKey: SystemPreferences.dockKey))
    }

    func testApplyingSavedAppearanceAndReturningToSystemClearsTheOverride() async {
        // This is the XCTest process only. Restore its original appearance before other tests.
        let app = NSApplication.shared
        let original = app.appearance
        defer { app.appearance = original }
        let defaults = AppearanceDefaults()
        defaults.values[AppearancePreference.key] = "dark"
        let preference = AppearancePreference(defaults: defaults)
        preference.apply(to: app)
        XCTAssertEqual(app.appearance?.name, .darkAqua)
        preference.select(.light)
        XCTAssertEqual(app.appearance?.name, .aqua)
        preference.select(.system)
        XCTAssertNil(app.appearance)
    }

    func testAppearanceControlUsesLocalizedChoicesInTheSameOrder() async {
        let choices = AppearanceChoice.allCases
        XCTAssertEqual(choices, [.system, .light, .dark])
        XCTAssertEqual(choices.map { $0.label(in: .english) }, ["System", "Light", "Dark"])
        XCTAssertEqual(choices.map { $0.label(in: .simplifiedChinese) }, ["跟随系统", "浅色", "深色"])
    }
}
