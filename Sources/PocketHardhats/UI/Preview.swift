import SwiftUI
import ImageIO
import UniformTypeIdentifiers

/// Render only fixed samples. Never refresh a provider or export local session metadata.
@MainActor
enum Preview {
    static func write(_ path: String, language: CrewLanguage = .english) throws {
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        func sample(_ scene: Int, history: Bool = false) -> CrewStore {
            let snapshot = PreviewSamples.snapshot(scene, language: language)
            let store = CrewStore(project: nil, home: folder, defaults: nil, language: language, initialSnapshot: snapshot)
            if history { store.toggleHistory() }
            return store
        }

        let instant = 1_700_000_000.0
        func crew(team: Bool) -> CrewStore {
            let names = team ? [("Build the station", "搭建月台"), ("Pip", "小麦"), ("Blue", "阿蓝"), ("Bean", "豆丁"), ("Check the timetable", "检查发车时刻表")]
                             : [("Choose a route", "确认行车路线"), ("Draw the map", "绘制站点地图"), ("Build the platform", "搭建月台"), ("Make tickets", "制作电子车票"), ("Check the lights", "检查站台灯光")]
            let roles: [String?] = [nil, "designer", "engineer", "qa", nil]
            let states: [Activity] = team ? [.running, .waiting, .running, .idle, .running]
                                          : [.waiting, .idle, .running, .running, .idle]
            let jobs: [Occupation] = [.digger, .bricklayer, .carpenter, .drafter, .hauler]
            let styles = [0, 25, 20, 42, 67]
            let workers = names.indices.map { i -> Worker in
                let role = team ? roles[i] : nil
                let duration: Double = [192, 98, 39, 74, 77][i]
                let end = states[i] == .idle ? instant - 8 : nil
                return Worker(id: "sample-\(i)", project: language.text("Moonlight Station", "月光车站"),
                              name: language.text(names[i].0, names[i].1), activity: states[i],
                              isRunning: states[i].working, parentID: role == nil ? nil : "sample-0",
                              agentRole: role, turnStartedAt: (end ?? instant) - duration,
                              turnEndedAt: end, waitingSince: states[i] == .waiting ? instant - 12 : nil,
                              isReady: states[i] == .idle && i != 4)
            }
            let store = CrewStore(project: nil, home: folder, defaults: nil, language: language,
                                  initialSnapshot: Snapshot(workers: workers, message: .questions))
            for (i, worker) in workers.enumerated() {
                store.setOccupation(jobs[i], for: worker)
                store.setAppearance(styles[i], for: worker)
            }
            store.turnClock.now = instant
            if !team { store.toggleHistory() }
            return store
        }

        let overview = crew(team: false)
        for dark in [false, true] {
            let appearance = AppearancePreference(defaults: nil)
            if dark { appearance.select(.dark) }
            let controller = SettingsController(store: overview, preferences: SystemPreferences(isolated: true), appearance: appearance)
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

        let team = crew(team: true)
        try render("team", team)
        try render("team-dark", team, .dark)
        try animate("team", team)
        try animate("team-dark", team, .dark)
        if let parent = team.visibleGroups.first?.sessions.first { team.toggleSession(parent.id) }
        try render("team-compact", team)
    }
}
