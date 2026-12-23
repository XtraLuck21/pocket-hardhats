import AppKit
import Combine

@MainActor
final class SystemPreferences: ObservableObject {
    @Published private(set) var showInDock: Bool
    @Published private(set) var dockFailed = false
    var willChangeDock: ((Bool) -> Void)?

    static let dockKey = "PocketHardhats.showInDock"
    private let defaults: UserDefaults?
    private let currentDock: () -> Bool
    private let changeDock: (Bool) -> Bool

    convenience init(isolated: Bool) {
        self.init(defaults: isolated ? nil : .standard,
                  currentDock: { NSApp?.activationPolicy() == .regular },
                  changeDock: { NSApp?.setActivationPolicy($0 ? .regular : .accessory) == true })
    }

    init(defaults: UserDefaults?, currentDock: @escaping () -> Bool,
         changeDock: @escaping (Bool) -> Bool) {
        self.defaults = defaults
        self.currentDock = currentDock
        self.changeDock = changeDock
        showInDock = defaults?.bool(forKey: Self.dockKey) ?? false
    }

    func applyInitialDock() {
        applyDock(showInDock, persist: false)
    }

    func setDock(_ enabled: Bool) {
        applyDock(enabled, persist: true)
    }

    private func applyDock(_ enabled: Bool, persist: Bool) {
        if currentDock() != enabled {
            if persist { willChangeDock?(enabled) }
            guard changeDock(enabled) else {
                showInDock = currentDock()
                dockFailed = true
                return
            }
        }
        showInDock = enabled
        dockFailed = false
        if persist { defaults?.set(enabled, forKey: Self.dockKey) }
    }
}
