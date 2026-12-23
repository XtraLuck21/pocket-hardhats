import AppKit
import Combine

enum AppearanceChoice: String, CaseIterable, Hashable, Sendable {
    case system, light, dark

    func label(in language: CrewLanguage) -> String {
        switch self {
        case .system: language.text("System", "跟随系统")
        case .light: language.text("Light", "浅色")
        case .dark: language.text("Dark", "深色")
        }
    }
}

@MainActor
final class AppearancePreference: ObservableObject {
    nonisolated static let key = "PocketHardhats.appearance"

    @Published private(set) var choice: AppearanceChoice
    private let defaults: UserDefaults?
    private weak var application: NSApplication?

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        choice = defaults?.string(forKey: Self.key).flatMap(AppearanceChoice.init(rawValue:)) ?? .system
    }

    func apply(to app: NSApplication) {
        application = app
        updateAppearance()
    }

    func select(_ choice: AppearanceChoice) {
        guard choice != self.choice else { return }
        self.choice = choice
        defaults?.set(choice.rawValue, forKey: Self.key)
        updateAppearance()
    }

    private func updateAppearance() {
        guard let application else { return }
        // Clear the override so future changes in macOS propagate automatically.
        switch choice {
        case .system: application.appearance = nil
        case .light: application.appearance = NSAppearance(named: .aqua)
        case .dark: application.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
