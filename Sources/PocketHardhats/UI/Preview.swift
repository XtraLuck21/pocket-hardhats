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

        let overview = sample(0, history: true)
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

        func animate(_ name: String, _ store: CrewStore) throws {
            let url = folder.appendingPathComponent(name + ".gif")
            guard let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, 12, nil)
                else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
            // One full two-second cycle. Frame zero freezes all workers, so use
            // 1...12 to preserve CrewView's staggered, per-worker animation.
            for frame in 1...12 {
                let seconds = frame % 3 == 0 ? 0.16 : 0.17
                let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: seconds]]
                CGImageDestinationAddImage(gif, try image(store, scheme: .light, frame: frame), props as CFDictionary)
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

        let team = sample(4)
        try render("team", team)
        try render("team-dark", team, .dark)
        try animate("team", team)
        if let parent = team.visibleGroups.first?.sessions.first { team.toggleSession(parent.id) }
        try render("team-compact", team)
    }
}
