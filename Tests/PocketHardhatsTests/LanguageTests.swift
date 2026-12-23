import AppKit
import XCTest
@testable import PocketHardhats

// Intercept the preference methods used by CrewStore. No application defaults are written.
// Each restart test reconstructs both the preferences and the store from saved values.
private final class MemoryDefaults: UserDefaults {
    var values: [String: String] = [:]

    override func string(forKey key: String) -> String? { values[key] }
    override func object(forKey key: String) -> Any? { values[key] }
    override func set(_ value: Any?, forKey key: String) { values[key] = value as? String }
    override func removeObject(forKey key: String) { values.removeValue(forKey: key) }
}

final class LanguageTests: XCTestCase {
    private func assertTranslated(_ english: String, _ chinese: String,
                                  file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNotNil(english.range(of: #"[A-Za-z]"#, options: .regularExpression), english, file: file, line: line)
        XCTAssertNil(english.range(of: #"\p{Han}"#, options: .regularExpression), english, file: file, line: line)
        XCTAssertNotNil(chinese.range(of: #"\p{Han}"#, options: .regularExpression), chinese, file: file, line: line)
    }

    @MainActor
    func testEnglishFallbackAndPreferenceRestorationWithoutUsingStandardDefaults() async {
        let key = "PocketHardhats.language"
        let initial = MemoryDefaults()
        let first = CrewStore(project: nil, defaults: initial)
        XCTAssertEqual(first.language, .english)
        first.setLanguage(.simplifiedChinese)
        XCTAssertEqual(first.language, .simplifiedChinese)
        XCTAssertEqual(initial.values[key], "zh-Hans")
        let next = MemoryDefaults()
        next.values = initial.values
        let restarted = CrewStore(project: nil, defaults: next)
        XCTAssertEqual(restarted.language, .simplifiedChinese)
        restarted.setLanguage(.english)
        XCTAssertEqual(next.values[key], "en")
        XCTAssertEqual(CrewStore(project: nil, defaults: next).language, .english)
        next.values[key] = "unsupported-locale"
        XCTAssertEqual(CrewStore(project: nil, defaults: next).language, .english)
    }

    @MainActor
    func testLanguageRoundTripPreservesFixedNamesCollapseAndPause() async throws {
        let store = CrewStore(project: nil, defaults: nil, language: .english,
                              initialSnapshot: PreviewSamples.snapshot(4))
        store.paused = true
        let project = try XCTUnwrap(store.snapshot.groups.first)
        store.toggle(project.id)
        let collapsedSize = store.size
        store.setLanguage(.simplifiedChinese)
        XCTAssertEqual(store.size, collapsedSize)
        XCTAssertEqual(store.collapsed.count, 1)
        XCTAssertTrue(store.paused)
        store.setLanguage(.english)
        XCTAssertTrue(store.collapsed.contains(project.id))

        store.toggle(project.id)
        let session = try XCTUnwrap(store.snapshot.groups.first?.sessions.first)
        XCTAssertEqual(session.workers.count, 4)
        store.toggleSession(session.id)
        let first = store.snapshot
        let compactSize = store.size
        store.setLanguage(.simplifiedChinese)
        XCTAssertTrue(store.collapsedSessions.contains(session.id))
        XCTAssertEqual(store.size, compactSize)
        XCTAssertEqual(store.snapshot, first)
        XCTAssertEqual(store.snapshot.workers.map { $0.displayName(in: store.language) }, first.workers.map(\.name))
        XCTAssertEqual(store.snapshot.workers.map(\.activity), first.workers.map(\.activity))
        XCTAssertEqual(store.snapshot.workers.map(\.seed), first.workers.map(\.seed))
        store.setLanguage(.english)
        XCTAssertEqual(store.snapshot, first)
        XCTAssertTrue(store.paused)
    }

    func testEveryOfflineSampleAndWorkerStateHasBothLanguages() throws {
        for state in Activity.allCases {
            let worker = Worker(id: "worker", project: "/fixture", name: "Workbench", activity: state)
            assertTranslated(state.label(in: .english), state.label(in: .simplifiedChinese))
            XCTAssertEqual(worker.label(in: .english), state.label(in: .english))
            XCTAssertEqual(worker.label(in: .simplifiedChinese), state.label(in: .simplifiedChinese))
        }
        XCTAssertEqual(Activity.waiting.label(in: .english), "Needs input")
        XCTAssertEqual(Activity.waiting.label(in: .simplifiedChinese), "等你回复")
        for scene in 0...4 {
            let en = PreviewSamples.snapshot(scene)
            let zh = PreviewSamples.snapshot(scene, language: .simplifiedChinese)
            XCTAssertEqual(en.workers.map(\.id), zh.workers.map(\.id))
            XCTAssertEqual(en.workers.map(\.activity), zh.workers.map(\.activity))
            for (a, b) in zip(en.workers, zh.workers) {
                assertTranslated(a.displayName(in: .english), b.displayName(in: .simplifiedChinese))
                assertTranslated(a.project, b.project)
            }
        }
    }

    func testUserChosenNamesAreAlwaysVerbatim() {
        for text in ["口袋工地", "月光车站", "会话 abcdef", "Session abcdef", "Fix 🧱 100% / 进度", "Needs input"] {
            let worker = Worker(id: "id-abcdef", project: "/path/项目", name: text, activity: .waiting)
            for language in CrewLanguage.allCases {
                XCTAssertEqual(worker.displayName(in: language), text)
            }
        }
    }

    func testMenuCountsAndAvailabilityMessagesAreLocalized() {
        XCTAssertEqual(CrewLanguage.english.source, "Local")
        XCTAssertEqual(CrewLanguage.simplifiedChinese.source, "本机")
        XCTAssertEqual(CrewLanguage.english.waiting(1), "1 waiting")
        XCTAssertEqual(CrewLanguage.simplifiedChinese.waiting(1), "1 等你")
        assertTranslated(CrewLanguage.english.running(30), CrewLanguage.simplifiedChinese.running(30))
        let messages: [SourceMessage] = [.loading, .empty, .indexUnavailable, .historyUnavailable,
                                         .busy, .questions, .noQuestions]
        for message in messages {
            let snapshot = Snapshot(workers: [], message: message)
            assertTranslated(snapshot.note(in: .english), snapshot.note(in: .simplifiedChinese))
        }
        let busy = Snapshot(workers: [], message: .indexUnavailable, health: .busy)
        for language in CrewLanguage.allCases {
            XCTAssertEqual(busy.note(in: language), SourceMessage.busy.text(in: language))
        }
    }

    @MainActor
    func testSettingsWindowResizesForLocalizedDockErrorWithoutBeingPresented() async throws {
        _ = NSApplication.shared
        let store = CrewStore(project: nil, defaults: nil)
        let preferences = SystemPreferences(defaults: nil, currentDock: { false }, changeDock: { _ in false })
        let controller = SettingsController(store: store, preferences: preferences)
        let window = try XCTUnwrap(controller.window)
        let content = try XCTUnwrap(window.contentViewController?.view)
        let normalHeight = content.bounds.height
        XCTAssertFalse(window.isVisible)
        XCTAssertEqual(window.title, "Settings")
        XCTAssertEqual(CrewLanguage.allCases.map(\.nativeName), ["English", "简体中文"])
        preferences.setDock(true)
        XCTAssertTrue(preferences.dockFailed)
        for language in [CrewLanguage.english, .simplifiedChinese, .english] {
            store.setLanguage(language)
            let expected = language == .english ? "Settings" : "设置"
            for _ in 0..<30 {
                try await Task.sleep(for: .milliseconds(10))
                content.layoutSubtreeIfNeeded()
                if window.title == expected && content.bounds.height > normalHeight &&
                   abs(content.bounds.height - content.fittingSize.height) <= 1 { break }
            }
            XCTAssertEqual(window.title, expected)
            XCTAssertTrue(controller.window === window)
            XCTAssertFalse(window.isVisible)
            XCTAssertEqual(content.bounds.width, 440)
            XCTAssertGreaterThan(content.bounds.height, normalHeight)
            XCTAssertEqual(content.bounds.height, content.fittingSize.height, accuracy: 1)
        }
        preferences.setDock(false)
        XCTAssertFalse(preferences.dockFailed)
        for _ in 0..<30 where content.bounds.height != normalHeight {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(content.bounds.height, normalHeight, accuracy: 1)
    }
}
