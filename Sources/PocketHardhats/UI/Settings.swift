import AppKit
import Combine
import SwiftUI

@MainActor
struct SettingsView: View {
    @Environment(\.colorScheme) private var scheme
    private var secondary: Color { .primary.opacity(scheme == .dark ? 0.72 : 0.62) }
    @ObservedObject var store: CrewStore
    @ObservedObject var preferences: SystemPreferences
    @ObservedObject var appearance: AppearancePreference
    let reveal: (URL) -> Void
    private func text(_ en: String, _ zh: String) -> String { store.language.text(en, zh) }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 11) {
                Canvas { context, size in
                    let raw = CrewArt.workerImage(activity: .unknown, seed: 0, frame: 0, dark: scheme == .dark)
                    let image = Image(decorative: raw, scale: 1).interpolation(.none)
                    context.draw(image, in: CGRect(origin: .zero, size: size))
                }.frame(width: 56, height: 56).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.language.appName).font(.system(size: 18, weight: .bold))
                    Text(text("Menu bar companion for Codex", "Codex 菜单栏助手"))
                        .font(.system(size: 12)).foregroundStyle(secondary)
                }
                Spacer()
                if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                    Text("v" + version).font(.system(size: 11, weight: .medium))
                        .foregroundStyle(secondary).padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.primary.opacity(0.055), in: Capsule())
                }
            }
            .padding(.trailing, 4)

            VStack(spacing: 0) {
                HStack(spacing: 11) {
                    symbol("globe")
                    Text(text("Language", "语言")).fontWeight(.medium)
                    Spacer()
                    Picker(text("Language", "语言"), selection: Binding(get: { store.language }, set: { store.setLanguage($0) })) {
                        ForEach(CrewLanguage.allCases, id: \.self) { choice in
                            Text(choice.nativeName).tag(choice)
                        }
                    }
                    .labelsHidden().pickerStyle(.segmented).frame(width: 172)
                }
                .frame(height: 54)
                Divider()
                HStack(spacing: 11) {
                    symbol("circle.lefthalf.filled")
                    Text(text("Appearance", "外观")).fontWeight(.medium)
                    Spacer()
                    Picker(text("Appearance", "外观"), selection: Binding(
                        get: { appearance.choice }, set: { appearance.select($0) })) {
                        ForEach(AppearanceChoice.allCases, id: \.self) { option in
                            Text(option.label(in: store.language)).tag(option)
                        }
                    }
                    .labelsHidden().pickerStyle(.segmented).frame(width: 224)
                    .accessibilityLabel(text("Appearance", "外观"))
                }
                .frame(height: 54)
                Divider()
                setting(icon: "dock.rectangle", title: text("Show in Dock", "在 Dock 中显示"),
                        detail: text("The menu bar icon stays visible.", "顶部菜单栏图标会继续保留。"),
                        enabled: Binding(get: { preferences.showInDock }, set: { preferences.setDock($0) }))
                if preferences.dockFailed {
                    warning(text("Couldn’t change Dock visibility. Try again.", "未能更改 Dock 显示设置，请重试。"))
                }
            }
            .padding(.horizontal, 16)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.09)))
            HStack(spacing: 6) {
                Image(systemName: "folder").foregroundStyle(secondary).accessibilityHidden(true)
                Text(Bundle.main.bundleURL.lastPathComponent).foregroundStyle(secondary).lineLimit(1).truncationMode(.middle)
                Spacer()
                Button(text("Show in Finder", "在 Finder 中显示")) {
                    reveal(Bundle.main.bundleURL)
                }
                .buttonStyle(.bordered).controlSize(.small)
                .help((Bundle.main.bundleURL.path as NSString).abbreviatingWithTildeInPath)
            }
            .font(.system(size: 12))
            .padding(.horizontal, 5)
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 20)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(nsColor: .windowBackgroundColor))
        .environment(\.locale, Locale(identifier: store.language.rawValue))
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 16, weight: .medium)).foregroundStyle(secondary)
            .frame(width: 20).accessibilityHidden(true)
    }

    private func setting(icon: String, title: String, detail: String, enabled: Binding<Bool>) -> some View {
        HStack(spacing: 11) {
            symbol(icon)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).fontWeight(.medium)
                Text(detail).font(.system(size: 12)).foregroundStyle(secondary)
            }
            Spacer(minLength: 4)
            Toggle(title, isOn: enabled).toggleStyle(.switch).labelsHidden()
                .accessibilityLabel(title).accessibilityHint(detail)
        }.frame(minHeight: 64)
    }

    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle")
            .font(.system(size: 12)).foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true).padding(.bottom, 10)
    }
}

/// Own a single, reusable preferences window, independent of the transient status popover.
@MainActor
final class SettingsController: NSWindowController {
    private var subscriptions = Set<AnyCancellable>()
    private var transition: Task<Void, Never>?
    private var restoreLevel: NSWindow.Level?
    private var restoreCanHide = true
    private var activationObserver: AnyCancellable?

    init(store: CrewStore, preferences: SystemPreferences, appearance: AppearancePreference? = nil,
         reveal: @escaping (URL) -> Void = { NSWorkspace.shared.activateFileViewerSelecting([$0]) }) {
        let hosted = NSHostingController(rootView: SettingsView(store: store, preferences: preferences,
                                                                       appearance: appearance ?? AppearancePreference(defaults: nil), reveal: reveal))
        hosted.sizingOptions = [.intrinsicContentSize]
        hosted.view.setFrameSize(hosted.view.fittingSize)
        // A nonactivating panel can take keyboard focus during a Dock policy
        // change, even while macOS is handing activation back to the app.
        let window = NSPanel(contentRect: NSRect(origin: .zero, size: hosted.view.fittingSize),
                              styleMask: [.titled, .closable, .miniaturizable, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.tabbingMode = .disallowed
        window.contentViewController = hosted
        window.setContentSize(hosted.view.fittingSize)
        super.init(window: window)
        store.$language.sink { [weak window] language in
            window?.title = language.text("Settings", "设置")
        }.store(in: &subscriptions)
        preferences.willChangeDock = { [weak self] enabled in
            self?.finishTransition()
            self?.prepareForDockChange(enabled: enabled)
        }
        let notifications = NotificationCenter.default
        notifications.publisher(for: NSWindow.willCloseNotification, object: window)
            .merge(with: notifications.publisher(for: NSWindow.willMiniaturizeNotification, object: window))
            .sink { [weak self] _ in self?.finishTransition() }
            .store(in: &subscriptions)
        preferences.$dockFailed.combineLatest(store.$language)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.resize() }.store(in: &subscriptions)
        resize()
        window.center()
    }

    required init?(coder: NSCoder) { fatalError("Use init(store:preferences:)") }

    private func resize() {
        guard let window, let view = window.contentViewController?.view else { return }
        view.layoutSubtreeIfNeeded()
        let height = ceil(view.fittingSize.height)
        guard height > 0, height != view.bounds.height else { return }
        var frame = window.frame
        let newHeight = window.frameRect(forContentRect: NSRect(x: 0, y: 0, width: 440, height: height)).height
        frame.origin.y += frame.height - newHeight
        frame.size.height = newHeight
        window.setFrame(frame, display: true)
    }

    // During an activation policy switch, AppKit can briefly activate the
    // previous application. Keep this window above it until ordering settles.
    // Never reopen a closed window or run on initial launch.
    private func prepareForDockChange(enabled: Bool) {
        guard let window, window.isVisible, window.isKeyWindow,
              NSApp.isActive, !NSApp.isHidden, !window.isMiniaturized else { return }
        restoreLevel = window.level
        restoreCanHide = window.canHide
        window.canHide = false
        window.level = .floating
        let policy: NSApplication.ActivationPolicy = enabled ? .regular : .accessory
        activationObserver = NotificationCenter.default
            .publisher(for: NSApplication.didResignActiveNotification, object: NSApp)
            .first().sink { [weak self] _ in
                self?.restoreFocusIfNeeded(policy)
            }
        transition = Task { @MainActor [weak self] in
            guard !Task.isCancelled else { return }
            self?.restoreFocusIfNeeded(policy)
            // The window server can apply the policy after the first callback.
            // Check once after a frame, then release the temporary window level.
            do {
                try await Task.sleep(for: .milliseconds(17))
                try Task.checkCancellation()
                self?.restoreFocusIfNeeded(policy)
                try await Task.sleep(for: .milliseconds(103))
            } catch { return }
            guard !Task.isCancelled else { return }
            self?.finishTransition()
            // Returning to normal level can put an inactive app's panel behind
            // its host. Only reorder if the original panel still has focus.
            if let window = self?.window, window.isVisible, window.isKeyWindow,
               !window.isMiniaturized, !NSApp.isHidden {
                window.orderFrontRegardless()
            }
        }
    }

    private func restoreFocusIfNeeded(_ policy: NSApplication.ActivationPolicy) {
        guard restoreLevel != nil, let window, window.isVisible,
              !window.isMiniaturized, !NSApp.isHidden,
              NSApp.activationPolicy() == policy else { return }
        // Reestablish the panel first, before waiting for app activation.
        if !window.isKeyWindow {
            window.orderFrontRegardless()
            window.makeKey()
        }
        if !NSApp.isActive { NSApp.activate(ignoringOtherApps: true) }
    }

    private func finishTransition() {
        transition?.cancel()
        transition = nil
        activationObserver = nil
        if let restoreLevel {
            window?.level = restoreLevel
            window?.canHide = restoreCanHide
            self.restoreLevel = nil
        }
    }

    func present() {
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.orderFrontRegardless()
        window?.makeKey()
        if !NSApp.isActive { NSApp.activate(ignoringOtherApps: true) }
    }

    func snapshot(dark: Bool) throws -> Data {
        guard let window, let view = window.contentViewController?.view else { throw CocoaError(.fileWriteUnknown) }
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        resize()
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw CocoaError(.fileWriteUnknown) }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
        return data
    }
}
