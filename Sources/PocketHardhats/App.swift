import SwiftUI
import Combine
import AppKit

@main
@MainActor
enum PocketHardhatsApp {
    static func option(_ name: String) -> String? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: name), args.indices.contains(i+1) else { return nil }
        return args[i+1]
    }

    static func main() {
        // An obsolete sample-only command must never reveal local session names.
        if CommandLine.arguments.contains("--demo") {
            print("This option was removed. Use the animated README preview instead.")
            exit(64)
        }
        let project = option("--project")
        if CommandLine.arguments.contains("--watch") {
            guard let project, project.hasPrefix("/"),
                  let seconds = Int(option("--seconds") ?? "30"), (1...600).contains(seconds) else { exit(64) }
            // Same event source as the menu. Diagnostics print counts only, never names, paths or IDs.
            let store = CrewStore(project: project, defaults: nil)
            store.onChange = { [weak store] in
                guard let data = store?.snapshot else { return }
                let sessions = data.groups.flatMap(\.sessions)
                let running = data.workers.filter(\.isRunning).count
                let idle = data.workers.filter { $0.activity == .idle }.count
                let thought = data.workers.filter { $0.recentPhase == .thinking }.count
                let output = data.workers.filter { $0.recentPhase == .generating }.count
                print("\(Int(Date().timeIntervalSince1970)) health=\(data.health) sessions=\(sessions.count) activeSessions=\(sessions.filter(\.isActive).count) workers=\(data.workers.count) running=\(running) ended=\(idle) recentReasoning=\(thought) recentOutput=\(output) waiting=\(data.waiting)")
                fflush(stdout)
            }
            store.refresh()
            let poll = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak store] _ in
                MainActor.assumeIsolated { store?.refresh() }
            }
            RunLoop.main.run(until: Date().addingTimeInterval(Double(seconds)))
            poll.invalidate()
            exit(store.snapshot.health == .ready && !store.snapshot.workers.isEmpty ? 0 : 1)
        }
        if CommandLine.arguments.contains("--probe-all") {
            // Same unfiltered provider as a normal launch. Aggregate diagnostics only.
            let data = LocalProvider().read()
            let active = data.groups.filter { $0.sessions.contains(where: \.isActive) }
            let sessions = active.flatMap(\.sessions).filter(\.isActive)
            let running = data.workers.filter(\.isRunning).count
            print("health=\(data.health) activeProjects=\(active.count) activeSessions=\(sessions.count) running=\(running)")
            exit(data.health == .ready ? 0 : 1)
        }
        if CommandLine.arguments.contains("--probe") {
            guard let project, project.hasPrefix("/") else { exit(64) }
            let snapshot = LocalProvider(project: project).read()
            print("projects=\(snapshot.groups.count) workers=\(snapshot.workers.count) running=\(snapshot.workers.filter(\.isRunning).count)")
            for activity in Activity.allCases {
                let field = activity == .running ? "genericRunning" : activity.rawValue
                print("\(field)=\(snapshot.workers.filter { $0.activity == activity }.count)")
            }
            print("ready=\(snapshot.readyCount)")
            print(snapshot.note)
            exit(snapshot.workers.isEmpty ? 1 : 0)
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = MenuController()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class MenuController: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let popover = NSPopover()
    private var item: NSStatusItem!
    private let clock = AnimationClock()
    private var store: CrewStore!
    private var preferences: SystemPreferences!
    private var settings: SettingsController?
    private var testRevealURL: URL?
    private var appearance: AppearancePreference!
    private var appearanceObservation: NSKeyValueObservation?
    private var menuLanguage: CrewLanguage?
    private var motion: Timer?
    private var polling: Timer?
    private var menuPhase = 0
    private let smoke = CommandLine.arguments.contains("--smoke-test")
    private let interactiveTest = CommandLine.arguments.contains("--interaction-test")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let language = PocketHardhatsApp.option("--language").flatMap(CrewLanguage.init(rawValue:))
        if let directory = PocketHardhatsApp.option("--preview") {
            do { try Preview.write(directory, language: language ?? .english); exit(0) }
            catch { print("Preview failed: \(error)"); exit(1) }
        }
        if interactiveTest && PocketHardhatsApp.option("--project")?.hasPrefix("/") != true { exit(64) }
        let isolated = smoke || interactiveTest || language != nil
        store = CrewStore(project: PocketHardhatsApp.option("--project"),
                          defaults: isolated ? nil : .standard, language: language,
                          initialSnapshot: smoke ? PreviewSamples.snapshot(0, language: language ?? .english, includeReady: true) : nil)
        appearance = AppearancePreference(defaults: isolated ? nil : .standard)
        appearance.apply(to: NSApp)
        // The status item may sit on a desktop with a differently tinted menu bar.
        // Drive only the popover from the app appearance, leaving the template icon alone.
        appearanceObservation = NSApp.observe(\.effectiveAppearance, options: [.initial, .new]) { [weak self] _, _ in
            Task { @MainActor in self?.popover.appearance = NSApp.effectiveAppearance }
        }
        preferences = SystemPreferences(isolated: isolated)
        preferences.applyInitialDock()
        if CommandLine.arguments.contains("--settings-status") {
            print("appearance=\(appearance.choice.rawValue) dock=\(preferences.showInDock)")
            exit(0)
        }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = item.button else { exit(1) }
        button.target = self
        button.action = #selector(togglePopover)
        button.imagePosition = .imageLeading
        button.font = .systemFont(ofSize: 11, weight: .medium)
        // Keep external focus changes from dismissing the synthetic click target.
        // Normal launches and smoke tests still exercise transient dismissal.
        popover.behavior = interactiveTest ? .applicationDefined : .transient
        popover.delegate = self
        let controller = NSHostingController(rootView: CrewView(store: store, clock: clock, enablesWorkerMenus: !smoke, openSettings: { [weak self] in self?.showSettings() }))
        controller.sizingOptions = []
        popover.contentViewController = controller
        store.onChange = { [weak self] in self?.update() }
        store.onOpened = { [weak self] in self?.popover.performClose(nil) }
        if interactiveTest || smoke { store.launchSession = { _ in false } }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(accessibilityChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        accessibilityChanged()
        store.refresh()
        if interactiveTest {
            Task { await runInteractions(button) }
        } else if smoke {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { self.runSmoke(button) }
        } else {
            DispatchQueue.main.async { self.presentCrew() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // A reopen during Settings activation must not give the popover key focus.
        if settings?.window?.isVisible == true && !popover.isShown {
            settings?.present()
        } else {
            presentCrew()
        }
        return false
    }

    @objc private func showSettings() {
        if popover.isShown { popover.performClose(nil) }
        if settings == nil {
            settings = SettingsController(store: store, preferences: preferences, appearance: appearance) { [weak self] url in
                guard let self else { return }
                if self.interactiveTest || self.smoke { self.testRevealURL = url }
                else { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            }
        }
        settings?.present()
    }

    private func configureMainMenu(_ language: CrewLanguage) {
        guard menuLanguage != language else { return }
        menuLanguage = language
        let menu = NSMenu()
        let head = NSMenuItem()
        menu.addItem(head)
        let app = NSMenu(title: language.appName)
        head.submenu = app
        app.addItem(withTitle: language.text("Settings…", "设置…"), action: #selector(showSettings), keyEquivalent: ",").target = self
        app.addItem(.separator())
        app.addItem(withTitle: language.text("Hide ", "隐藏") + language.appName, action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: language.text("Quit ", "退出") + language.appName, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let windows = NSMenuItem()
        menu.addItem(windows)
        let submenu = NSMenu(title: language.text("Window", "窗口"))
        windows.submenu = submenu
        submenu.addItem(withTitle: language.text("Close", "关闭"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = menu
    }

    private func presentCrew() {
        guard item?.button != nil, !popover.isShown else { return }
        togglePopover()
    }

    @objc private func accessibilityChanged() {
        store.reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ||
            CommandLine.arguments.contains("--reduce-motion")
        update()
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else if let button = item.button {
            store.refresh()
            // Let the popover take key focus without taking the menu bar from
            // the previous app. A later Dock change then needs no handoff.
            popover.appearance = NSApp.effectiveAppearance
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            update()
        }
    }

    func popoverDidClose(_ notification: Notification) { update() }

    private func update() {
        popover.animates = store.moving && !smoke && !interactiveTest
        popover.contentSize = store.size
        let primary = store.snapshot.primary
        let language = store.language
        configureMainMenu(language)
        let mode = language.source
        let running = store.snapshot.workers.filter(\.isRunning).count
        let attention = store.snapshot.menuAttention(in: language)
        let status = attention ?? (primary?.label(in: language) ?? store.snapshot.note(in: language))
        let hint = language.appName + " · " + mode + " · " + status + (running > 0 ? " · " + language.running(running) : "")
        item.button?.title = attention ?? (running > 0 ? String(running) : "")
        item.button?.toolTip = hint
        item.button?.setAccessibilityLabel(hint)
        // Frequent database events must not keep resetting the next animation frame.
        let pollInterval: TimeInterval = popover.isShown ? 3 : 10
        if polling?.timeInterval != pollInterval {
            polling?.invalidate()
            let timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.store.refresh() }
            }
            timer.tolerance = 0.5
            polling = timer
        }
        store.turnClock.run(popover.isShown && store.visibleGroups.contains { group in
            !store.collapsed.contains(group.id) && group.sessions.contains { session in
                let count = store.collapsedSessions.contains(session.id) ? 1 : session.workers.count
                return session.workers.prefix(count).contains { $0.active && $0.turnStartedAt != nil }
            }
        })
        let liveMotion = primary.map { $0.active || $0.activity == .error } ?? false
        let animate = store.moving && (popover.isShown || liveMotion)
        let interval = popover.isShown ? 1.0/6 : 0.5
        if !animate {
            motion?.invalidate()
            motion = nil
            menuPhase = 0
            clock.frame = 0
        } else if motion?.timeInterval != interval {
            motion?.invalidate()
            let timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.tick() }
            }
            timer.tolerance = 0.025
            motion = timer
        }
        drawMenu()
    }

    private func tick() {
        if popover.isShown { clock.frame = clock.frame % CrewArt.occupationFrames + 1 }
        menuPhase = (menuPhase + 1) % 12
        drawMenu()
    }

    private func drawMenu() {
        item.button?.image = CrewArt.menuImage(activity: store.snapshot.primary?.activity ?? .unknown, frame: menuPhase,
                                              ready: store.snapshot.primary?.ready == true)
    }

    private func runInteractions(_ button: NSStatusBarButton) async {
        var destinations: [URL] = []
        store.launchSession = { url in destinations.append(url); return true }
        var lastPoint = CGPoint.zero
        func check(_ condition: Bool, _ label: String) {
            print("\(condition ? "PASS" : "FAIL") \(label)")
            if !condition {
                let view = popover.contentViewController?.view
                print("click=\(lastPoint) shown=\(popover.isShown) key=\(view?.window?.isKeyWindow == true) " +
                      "active=\(NSApp.isActive) view=\(view?.bounds.size ?? .zero) expected=\(store.size) " +
                      "language=\(store.language.rawValue) health=\(store.snapshot.health)")
                exit(1)
            }
        }
        func settle(_ ms: Int = 350) async { try? await Task.sleep(for: .milliseconds(ms)) }
        // Only deliver mouse events to this instance's popover. No AX permissions or global input.
        func click(_ x: CGFloat, _ y: CGFloat, right: Bool = false) async {
            lastPoint = CGPoint(x: x, y: y)
            // Wait for the hosting view to finish resizing after a state transition.
            // Do not retry clicks, which could toggle an already changed control.
            for _ in 0..<40 {
                if let view = popover.contentViewController?.view,
                   view.window?.isVisible == true, view.bounds.size == store.size { break }
                await settle(50)
            }
            guard let view = popover.contentViewController?.view, let window = view.window,
                  window.isVisible, view.bounds.size == store.size else {
                check(false, "popover layout before click")
                return
            }
            if !window.isKeyWindow { window.makeKey() }
            view.layoutSubtreeIfNeeded()
            let pt = view.convert(CGPoint(x: x, y: view.isFlipped ? y : view.bounds.height - y), to: nil)
            // Enqueue the pair together in down/up order, ahead of queued hover events.
            for type: NSEvent.EventType in (right ? [.rightMouseUp, .rightMouseDown] : [.leftMouseUp, .leftMouseDown]) {
                let event = NSEvent.mouseEvent(with: type, location: pt, modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
                NSApp.postEvent(event, atStart: true)
            }
            await settle()
        }
        await settle()
        button.performClick(nil)
        await settle(550)
        for _ in 0..<60 where store.snapshot.workers.isEmpty { await settle(50) }
        check(popover.isShown && button.toolTip?.contains(store.language.source) == true, "local only on launch")
        check(popover.contentViewController?.view.window?.occlusionState.contains(.visible) == true, "popover is not occluded")
        let initialHeight = store.size.height
        await click(84, 70)
        check(store.collapsed.count == 1 && popover.contentSize.height == 136, "mouse collapse")
        await click(84, 70)
        check(store.collapsed.isEmpty && popover.contentSize.height == initialHeight, "mouse expand")
        if let worker = store.visibleGroups.first?.sessions.first?.workers.first {
            let original = store.appearance(for: worker)
            let trade = store.occupation(for: worker)
            var captured: NSMenu?
            let observer = NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)
                .sink { notice in
                    guard let menu = notice.object as? NSMenu, menu.numberOfItems == 5,
                          menu.items.first?.submenu != nil else { return }
                    captured = menu
                    menu.perform(#selector(NSMenu.cancelTrackingWithoutAnimation), with: nil, afterDelay: 0,
                                 inModes: [.eventTracking, .default])
                }
            await click(42, 119, right: true)
            observer.cancel()
            guard let menu = captured, let jobs = menu.items[0].submenu,
                  let looks = menu.items[1].submenu else { check(false, "worker context menu"); return }
            let next = Occupation.allCases.firstIndex(where: { $0 != trade })!
            jobs.performActionForItem(at: 2 + next)
            check(store.occupation(for: worker) == Occupation.allCases[next], "select trade")
            let color = (original + 1) % 8
            looks.performActionForItem(at: color)
            check(store.appearance(for: worker) % 8 == color, "select helmet")
            check(menu.items[2].title == store.language.text("Shuffle", "随机更换"), "localized Shuffle title")
            let previous = WorkerLook(style: store.appearance(for: worker))
            menu.performActionForItem(at: 2)
            let changed = WorkerLook(style: store.appearance(for: worker))
            check(changed.helmet != color && changed.face != previous.face && changed.uniform != previous.uniform
                  && store.occupation(for: worker) != Occupation.allCases[next], "shuffle trade and all colors")
            let style = store.appearance(for: worker)
            jobs.performActionForItem(at: 0)
            check(store.occupation(for: worker) == trade && store.appearance(for: worker) == style, "automatic trade")
            menu.performActionForItem(at: 4)
            check(store.appearance(for: worker) == original && store.collapsedSessions.isEmpty && popover.isShown,
                  "restore worker without collapsing family")
            print("worker menu: trade, helmet, shuffle, automatic and reset passed")
        }
        if !store.reduced {
            await click(293, store.size.height - 24)
            check(!store.moving && clock.frame == 0, "mouse pause")
            await click(293, store.size.height - 24)
            check(store.moving && clock.frame > 0, "mouse resume")
        }
        check(!store.snapshot.workers.isEmpty && store.snapshot.groups.count == 1, "scoped local data")
        if CommandLine.arguments.contains("--expect-input") {
            check(store.snapshot.primary?.activity == .waiting && button.title == store.language.waiting(1), "pending question in menu")
            check(store.visibleGroups.first?.sessions.first?.waiting == 1, "pending session first")
        }
        check(!store.showingHistory && store.visibleGroups.flatMap(\.sessions).allSatisfy({ $0.isActive || $0.readyCount > 0 }), "only active or unread sessions")
        if let first = store.visibleGroups.first?.sessions.first, first.workers.count > 1 {
            let expanded = popover.contentSize.height
            await click(306, 95)
            check(store.collapsedSessions.contains(first.id) && popover.contentSize.height <= expanded, "collapse agents")
            await click(340, 145)
            check(store.collapsedSessions.isEmpty && popover.contentSize.height == expanded, "expand agents")
            check(destinations.isEmpty, "disclosure corners and context menu never navigate")
            check(first.readyCount == 1 && button.title == store.language.ready(1), "fold retains child Ready")
            for (x, y) in [(90, 182), (45, 119), (280, 119)] {
                destinations.removeAll()
                await click(CGFloat(x), CGFloat(y))
                check(destinations.map(\.absoluteString) == ["codex://threads/\(first.id)"] && !popover.isShown,
                      "row opens main conversation once and dismisses popover at \(x),\(y)")
                button.performClick(nil)
                await settle()
                check(store.snapshot.readyCount == 0 && button.title == "3",
                      "acknowledgement survives refresh with all three tasks still running")
            }
        }
        let historyX: CGFloat = CommandLine.arguments.contains("--test-label-gap") ? 36 : 54
        await click(historyX, store.size.height - 24)
        check(store.showingHistory && store.visibleGroups.flatMap(\.workers).count == store.snapshot.workers.count, "show history")
        if store.listHeight > store.visibleHeight {
            check(popover.contentSize.height == 500, "long list height cap")
            if let main = store.visibleGroups.first?.sessions.first, main.workers.count > 1 {
                destinations.removeAll()
                await click(120, 120)
                check(destinations.map(\.absoluteString) == ["codex://threads/\(main.id)"] && !popover.isShown,
                      "Recent opens the same conversation")
                button.performClick(nil)
                await settle()
            }
            await click(80, 70)
            check(store.collapsed.count == 1 && popover.contentSize.height == 136, "collapse long list")
            await click(80, 70)
            check(store.collapsed.isEmpty && popover.contentSize.height == 500, "expand long list")
        }
        await click(historyX, store.size.height - 24)
        check(!store.showingHistory, "return to active sessions")
        check(popover.isShown && store.snapshot.health == .ready, "history preserves local source")
        await click(264, store.size.height - 24)
        guard let window = settings?.window, let content = window.contentViewController?.view else {
            check(false, "gear opens settings")
            return
        }
        check(window.isVisible && !popover.isShown && content.bounds.width == 440, "gear opens settings")
        func pressSetting(_ x: CGFloat, _ y: CGFloat) async {
            // Never bring the window back from the test. Doing so hides activation regressions.
            content.layoutSubtreeIfNeeded()
            let p = content.convert(CGPoint(x: x, y: content.isFlipped ? y : content.bounds.height - y), to: nil)
            for type in [NSEvent.EventType.leftMouseUp, .leftMouseDown] {
                let event = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
                NSApp.postEvent(event, atStart: true)
            }
            await settle(450)
        }
        await pressSetting(370, content.bounds.height - 30)
        check(testRevealURL == Bundle.main.bundleURL && testRevealURL?.lastPathComponent == "Pocket Hardhats.app",
              "Finder button targets running app")
        let startLanguage = store.language
        await pressSetting(startLanguage == .english ? 360 : 276, 112)
        check(store.language != startLanguage && window.title == store.language.text("Settings", "设置"), "click other language")
        await pressSetting(startLanguage == .english ? 276 : 360, 112)
        check(store.language == startLanguage, "click original language")
        check(appearance.choice == .system, "system theme default")
        for (x, choice) in [(370.0, AppearanceChoice.dark), (292.0, .light), (220.0, .system)] {
            await pressSetting(x, 167)
            let desired: NSAppearance.Name? = choice == .system ? nil : (choice == .dark ? .darkAqua : .aqua)
            check(appearance.choice == choice && NSApp.appearance?.name == desired,
                  "click appearance " + choice.rawValue)
            check(window.effectiveAppearance.name == NSApp.effectiveAppearance.name
                  && popover.appearance?.name == NSApp.effectiveAppearance.name
                  && button.image?.isTemplate == true, "window and popover theme")
        }
        let frame = window.frame
        func checkSettings(_ action: String) {
            let ok = settings?.window === window && window.frame == frame && window.isVisible
                && !window.isMiniaturized && window.occlusionState.contains(.visible)
                && window.isKeyWindow && NSApp.isActive && !NSApp.isHidden && !popover.isShown
            if !ok {
                print("visible=\(window.isVisible) key=\(window.isKeyWindow) active=\(NSApp.isActive) " +
                      "hidden=\(NSApp.isHidden) occluded=\(!window.occlusionState.contains(.visible)) frame=\(window.frame)")
            }
            check(ok, "settings remains frontmost after " + action)
        }
        checkSettings("initial presentation")
        for attempt in 1...2 {
            await pressSetting(386, 226)
            check(preferences.showInDock && NSApp.activationPolicy() == .regular && item.isVisible, "show in Dock")
            checkSettings("show \(attempt)")
            // Delayed key-window checks alone miss short flashes. Observe loss of
            // focus during the whole click separately from actual visibility.
            let center = NotificationCenter.default
            var focusEvents: [String] = []
            var keyResigned: TimeInterval?
            var longestKeyGap = 0.0
            let regained = center.publisher(for: NSWindow.didBecomeKeyNotification, object: window)
                .sink { _ in
                    if let start = keyResigned {
                        longestKeyGap = max(longestKeyGap, ProcessInfo.processInfo.systemUptime - start)
                        keyResigned = nil
                    }
                }
            let resigned = center.publisher(for: NSWindow.didResignKeyNotification, object: window)
                .merge(with: center.publisher(for: NSApplication.didResignActiveNotification, object: NSApp))
                .sink { note in
                    if note.name == NSWindow.didResignKeyNotification { keyResigned = ProcessInfo.processInfo.systemUptime }
                    focusEvents.append(note.name.rawValue)
                }
            var samples = 0, missed = 0, focusGaps = 0
            let sampler = Task { @MainActor in
                while !Task.isCancelled {
                    samples += 1
                    if !window.isKeyWindow || !NSApp.isActive { focusGaps += 1 }
                    if !window.isVisible || window.frame != frame
                        || !window.occlusionState.contains(.visible) || NSApp.isHidden {
                        missed += 1
                        if missed == 1 {
                            print("Dock interruption visible=\(window.isVisible) sameFrame=\(window.frame == frame) " +
                                  "occluded=\(!window.occlusionState.contains(.visible)) hidden=\(NSApp.isHidden)")
                        }
                    }
                    try? await Task.sleep(for: .milliseconds(8))
                }
            }
            await pressSetting(386, 226)
            check(!preferences.showInDock && NSApp.activationPolicy() == .accessory && item.isVisible, "immediate accessory policy")
            checkSettings("initial hide")
            await settle(700)
            sampler.cancel()
            resigned.cancel()
            regained.cancel()
            print("Dock transition observations=\(samples) gaps=\(missed) focusGaps=\(focusGaps) longestKeyGapMs=\(Int(longestKeyGap * 1000)) focusEvents=\(focusEvents)")
            check(keyResigned == nil && longestKeyGap < 0.05, "no sustained loss of keyboard focus")
            check(samples > 0 && missed == 0, "Settings stays visible throughout the Dock switch")
            check(window.level == .normal && window.canHide, "normal window behavior restored")
            check(!preferences.showInDock && NSApp.activationPolicy() == .accessory && item.isVisible, "Dock hidden before closing Settings")
            checkSettings("Dock off \(attempt)")
            testRevealURL = nil
            await pressSetting(370, content.bounds.height - 30)
            check(testRevealURL == Bundle.main.bundleURL, "settings accepts clicks after hiding Dock")
        }
        window.performClose(nil)
        await settle()
        check(!window.isVisible && NSApp.activationPolicy() == .accessory && item.isVisible, "Dock hidden after Settings closes")
        // Nonactivating panels must still route key equivalents to Settings.
        // Send only to this isolated process, with no system-wide input.
        showSettings()
        _ = applicationShouldHandleReopen(NSApp, hasVisibleWindows: true)
        await settle()
        checkSettings("reopening Settings")
        if let close = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
            context: nil, characters: "w", charactersIgnoringModifiers: "w", isARepeat: false, keyCode: 13) {
            NSApp.sendEvent(close)
        }
        await settle()
        check(!window.isVisible && item.isVisible, "Command-W closes reopened Settings")
        button.performClick(nil)
        await settle()
        check(popover.isShown && !window.isVisible, "crew available after settings")
        button.performClick(nil)
        for _ in 0..<40 where popover.isShown { await settle(50) }
        check(!popover.isShown, "dismiss")
        exit(0)
    }

    private func runSmoke(_ button: NSStatusBarButton) {
        func check(_ condition: Bool, _ name: String) {
            print("\(condition ? "PASS" : "FAIL") \(name)")
            if !condition { exit(1) }
        }
        check(NSApp.activationPolicy() == .accessory, "menu bar only")
        check(button.window != nil && button.image?.isTemplate == true && item.isVisible, "status item")
        button.performClick(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [self] in
            check(popover.isShown && popover.contentViewController?.view.window?.isVisible == true, "open popover")
            check(popover.contentSize.width == 360 && store.snapshot.groups.count == 2, "width and groups")
            let original = store.language
            let other: CrewLanguage = original == .english ? .simplifiedChinese : .english
            let sample = store.snapshot
            check(sample.readyCount == 1 && sample.waiting == 1 && button.title == original.waiting(1)
                  && sample.primary?.activity == .waiting, "waiting takes priority over a concurrent ready result")
            check(!preferences.showInDock, "Dock preference off")
            store.setLanguage(other)
            check(button.toolTip?.hasPrefix(other.appName + " · ") == true, "localized menu brand")
            check(button.title == other.waiting(1) && button.toolTip?.contains(other.waiting(1)) == true
                  && store.snapshot.primary?.name == sample.primary?.name && popover.isShown, "language switch")
            store.setLanguage(original)
            check(button.title == original.waiting(1) && store.snapshot == sample, "language restore")
            check(store.moving ? clock.frame > 0 : clock.frame == 0, "motion preference")
            let project = store.snapshot.groups[0].project
            let height = popover.contentSize.height
            store.toggle(project)
            check(popover.contentSize.height < height, "collapse")
            store.toggle(project)
            check(popover.contentSize.height == height, "expand")
            store.toggleHistory()
            check(store.showingHistory && store.snapshot == sample, "history retains records")
            store.toggleHistory()
            check(store.snapshot.groups.first?.workers.first?.activity == .waiting, "input priority")
            store.paused = true
            update()
            check(clock.frame == 0 && motion?.isValid != true, "pause")
            button.performClick(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
                check(!popover.isShown, "close popover")
                appearance.select(.dark)
                _ = applicationShouldHandleReopen(NSApp, hasVisibleWindows: false)
                check(popover.isShown, "reopen from Finder")
                check(popover.contentViewController?.view.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua,
                      "visible popover uses dark appearance")
                appearance.select(.system)
                _ = applicationShouldHandleReopen(NSApp, hasVisibleWindows: true)
                check(popover.isShown, "reopen keeps panel open")
                showSettings()
                let first = settings?.window
                check(first?.isVisible == true && !popover.isShown, "independent settings window")
                showSettings()
                check(first === settings?.window, "reuse settings window")
                store.setLanguage(other)
                check(first?.title == other.text("Settings", "设置"), "localized window title")
                first?.close()
                check(first?.isVisible == false && item.isVisible, "close keeps status item")
                exit(0)
            }
        }
    }
}
