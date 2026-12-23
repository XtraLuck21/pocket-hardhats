import AppKit
import SwiftUI

/// Only intercept contextual clicks. Left-clicks, scrolling and hover still belong to SwiftUI.
struct WorkerMenu: NSViewRepresentable {
    let store: CrewStore
    let worker: Worker

    func makeNSView(context: Context) -> Target { Target() }
    func updateNSView(_ view: Target, context: Context) {
        view.build = { [store, worker] in Self.makeMenu(store, worker) }
    }

    final class Target: NSView {
        var build: (() -> NSMenu)?
        override func hitTest(_ point: NSPoint) -> NSView? {
            guard let event = NSApp.currentEvent, event.type == .rightMouseDown ||
                    (event.type == .leftMouseDown && event.modifierFlags.contains(.control)) else { return nil }
            return super.hitTest(point)
        }
        override func mouseDown(with event: NSEvent) { rightMouseDown(with: event) }
        override func rightMouseDown(with event: NSEvent) {
            guard let menu = build?() else { return }
            NSMenu.popUpContextMenu(menu, with: event, for: self)
        }
    }

    private final class Choice: NSMenuItem {
        var choose: (() -> Void)?
        @objc func applyChoice() { choose?() }
    }

    static func makeMenu(_ store: CrewStore, _ worker: Worker) -> NSMenu {
        let language = store.language
        let root = NSMenu()
        func section(_ title: String) -> NSMenu {
            let child = NSMenu(title: title)
            root.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = child
            return child
        }

        func add(_ menu: NSMenu, _ name: String, checked: Bool = false,
                 job: Occupation? = nil, style: Int? = nil, action: @escaping () -> Void) {
            let choice = Choice(title: name, action: #selector(Choice.applyChoice), keyEquivalent: "")
            choice.choose = action
            choice.target = choice
            choice.state = checked ? .on : .off
            if job != nil || style != nil {
                let image = CrewArt.workerImage(activity: .running, seed: style ?? store.appearance(for: worker),
                                                frame: 0, occupation: job)
                choice.image = NSImage(cgImage: image, size: NSSize(width: 26, height: 26))
            }
            menu.addItem(choice)
        }

        let jobs = section(language.text("Change trade", "更换工种"))
        let selected = store.manualOccupation(for: worker)
        let automatic = store.automaticOccupation(for: worker).label(in: language)
        add(jobs, language.text("Automatic", "自动分配") + " · " + automatic, checked: selected == nil) {
            store.setOccupation(nil, for: worker)
        }
        jobs.addItem(.separator())
        for job in Occupation.allCases {
            add(jobs, job.label(in: language), checked: job == selected, job: job) {
                store.setOccupation(job, for: worker)
            }
        }

        let looks = section(language.text("Change appearance", "更换外观"))
        let current = store.appearance(for: worker)
        let names = [("Amber", "琥珀黄"), ("Coral", "珊瑚红"), ("Mint", "薄荷绿"), ("Lilac", "丁香紫"),
                     ("Sky", "天空蓝"), ("Rose", "蔷薇粉"), ("Lime", "青柠绿"), ("Ivory", "象牙白")]
        for (i, name) in names.enumerated() {
            // Retain the face and uniform when changing only the helmet.
            let face = (current / 8 + current % 8 - i + 8) % 4
            let style = current / 32 * 32 + face * 8 + i
            add(looks, language.text(name.0, name.1), checked: current == style, style: style) {
                store.setAppearance(style, for: worker)
            }
        }
        looks.addItem(.separator())
        add(looks, language.text("Original appearance", "恢复原始外观")) {
            store.setAppearance(nil, for: worker)
        }
        add(root, language.text("Shuffle appearance", "随机更换外观")) { store.shuffleAppearance(for: worker) }
        root.addItem(.separator())
        add(root, language.text("Reset worker", "恢复默认工人")) { store.resetWorker(worker) }
        return root
    }
}
