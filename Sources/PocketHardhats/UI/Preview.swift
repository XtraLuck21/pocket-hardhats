import SwiftUI
import ImageIO
import UniformTypeIdentifiers

/// Render only fixed samples. Never refresh a provider or export local session metadata.
@MainActor
enum Preview {
    static let instant = 1_700_000_000.0

    /// Deterministic casts keep frames, themes and languages aligned.
    static func crew(team: Bool, language: CrewLanguage) -> CrewStore {
        typealias Row = (en: String, zh: String, role: String?, activity: Activity, unread: Bool,
                         trade: Occupation, style: Int, seconds: Double)
        let rows: [Row] = team ? [
            ("Launch Moon Mail", "开设月球邮局", nil, .waiting, false, .digger, 0, 192),
            ("Luna", "露娜", nil, .idle, true, .carpenter, 42, 74),
            ("Bolt", "阿栓", "engineer", .running, false, .bricklayer, 25, 98),
            ("Mochi", "糯米", "qa", .running, false, .inspector, 67, 39),
            ("Plan lunar routes", "规划月面邮路", nil, .running, false, .drafter, 20, 77)
        ] : [
            ("Choose a route", "确认行车路线", nil, .waiting, false, .digger, 0, 192),
            ("Draw the map", "绘制站点地图", nil, .idle, true, .bricklayer, 25, 98),
            ("Build the platform", "搭建月台", nil, .running, false, .carpenter, 20, 39),
            ("Make tickets", "制作电子车票", nil, .running, false, .drafter, 42, 74),
            ("Check the lights", "检查站台灯光", nil, .idle, false, .hauler, 67, 77)
        ]
        let project = team ? language.text("Moon Mail", "月球邮局") : language.text("Moonlight Station", "月光车站")
        let workers = rows.enumerated().map { i, row -> Worker in
            let end = row.activity == .idle ? instant - 8 : nil
            return Worker(id: "sample-\(i)", project: project, name: language.text(row.en, row.zh),
                          activity: row.activity, isRunning: row.activity.working,
                          parentID: row.role == nil ? nil : "sample-0", agentRole: row.role,
                          turnStartedAt: (end ?? instant) - row.seconds, turnEndedAt: end,
                          waitingSince: row.activity == .waiting ? instant - 12 : nil, isReady: row.unread)
        }
        let store = CrewStore(project: nil, defaults: nil, language: language,
                              initialSnapshot: Snapshot(workers: workers, message: .questions))
        for (worker, row) in zip(workers, rows) {
            store.setOccupation(row.trade, for: worker)
            store.setAppearance(row.style, for: worker)
        }
        store.turnClock.now = instant
        if !team { store.toggleHistory() }
        return store
    }

    static func write(_ path: String, language: CrewLanguage = .english) throws {
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        func sample(_ scene: Int, history: Bool = false) -> CrewStore {
            let snapshot = PreviewSamples.snapshot(scene, language: language)
            let store = CrewStore(project: nil, home: folder, defaults: nil, language: language, initialSnapshot: snapshot)
            if history { store.toggleHistory() }
            return store
        }

        let overview = crew(team: false, language: language)
        for dark in [false, true] {
            let appearance = AppearancePreference(defaults: nil)
            if dark { appearance.select(.dark) }
            let controller = SettingsController(store: overview, appearance: appearance)
            let data = try controller.snapshot(dark: dark)
            try data.write(to: folder.appendingPathComponent(dark ? "settings-dark.png" : "settings.png"))
        }

        func image(_ store: CrewStore, scheme: ColorScheme, frame: Int = 0) throws -> CGImage {
            let clock = AnimationClock()
            clock.frame = frame
            let content = CrewView(store: store, clock: clock).environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: content)
            renderer.scale = 2
            guard let cg = renderer.cgImage else { throw CocoaError(.fileWriteUnknown) }
            return cg
        }

        func render(_ name: String, _ store: CrewStore, _ scheme: ColorScheme = .light) throws {
            let bitmap = NSBitmapImageRep(cgImage: try image(store, scheme: scheme))
            guard let bytes = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
            try bytes.write(to: folder.appendingPathComponent(name + ".png"))
        }

        func animate(_ name: String, _ store: CrewStore, _ scheme: ColorScheme = .light) throws {
            let url = folder.appendingPathComponent(name + ".gif")
            guard let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, CrewArt.occupationFrames, nil)
                else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
            defer { store.turnClock.now = instant }
            for frame in 1...CrewArt.occupationFrames {
                store.turnClock.now = instant + Double((frame - 1) / 6)
                let seconds = frame % 3 == 0 ? 0.16 : 0.17
                let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: seconds]]
                CGImageDestinationAddImage(gif, try image(store, scheme: scheme, frame: frame), props as CFDictionary)
            }
            guard CGImageDestinationFinalize(gif) else { throw CocoaError(.fileWriteUnknown) }
        }

        try render("light", overview)
        try render("dark", overview, .dark)
        try animate("crew", overview)
        if let first = overview.visibleGroups.first { overview.toggle(first.id) }
        try render("collapsed", overview)
        try render("working", sample(1))
        try render("attention", sample(2, history: true), .dark)
        try render("idle", sample(3, history: true))

        let team = crew(team: true, language: language)
        try render("team", team)
        try render("team-dark", team, .dark)
        try animate("team", team)
        try animate("team-dark", team, .dark)
        let animals = crew(team: true, language: language)
        animals.setCharacterStyle(.animals)
        for (worker, species) in zip(animals.snapshot.workers, [Animal.cat, .rabbit, .dog, .penguin, .hamster]) {
            animals.setAnimal(species, for: worker)
        }
        try render("animals", animals)
        try render("animals-dark", animals, .dark)
        try animate("animals", animals)
        try animate("animals-dark", animals, .dark)
        let panel = SettingsController(store: animals)
        try panel.snapshot(dark: false).write(to: folder.appendingPathComponent("settings-animals.png"))

        if let parent = team.visibleGroups.first?.sessions.first { team.toggleSession(parent.id) }
        try render("team-compact", team)
    }
}
