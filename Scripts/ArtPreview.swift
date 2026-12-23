// Rebuild with the command in Docs/ART.md. This file is outside the app target.
import AppKit
import ImageIO
import UniformTypeIdentifiers

@main
enum ArtPreview {
    static let activities = Activity.allCases
    static let seeds = [0, 9, 2, 12, 3, 5, 6, 47, 0, 38]
    static let width = activities.count * 180, height = 372
    static let path = URL(fileURLWithPath: ".build/art")
    static let output = URL(fileURLWithPath: "Docs/Previews/art-workers.gif")

    static func save(_ image: CGImage, _ name: String) {
        let url = path.appendingPathComponent(name + ".png")
        let target = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(target, image, nil)
        precondition(CGImageDestinationFinalize(target))
    }

    static func main() throws {
        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
        save(CrewArt.hardhat, "hardhat")
        let gif = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString, 12, nil)!
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for t in 0..<12 {
            let c = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.interpolationQuality = .none
            for dark in [false, true] {
                let y = dark ? 0 : height / 2
                let textColor: NSColor = dark ? .white : .black
                c.setFillColor((dark ? NSColor(srgbRed: 0.15, green: 0.16, blue: 0.19, alpha: 1)
                                     : NSColor(srgbRed: 0.97, green: 0.97, blue: 0.95, alpha: 1)).cgColor)
                c.fill(CGRect(x: 0, y: y, width: width, height: height / 2))
                for (i, activity) in activities.enumerated() {
                    let x = 90 + i * 180
                    let worker = CrewArt.workerImage(activity: activity, seed: seeds[i % seeds.count], frame: t, dark: dark)
                    let menu = CrewArt.menuImage(activity: activity, frame: t)
                        .cgImage(forProposedRect: nil, context: nil, hints: nil)!
                    if !dark {
                        save(worker, "w\(i)-\(t)")
                        save(menu, "m\(i)-\(t)")
                    } else {
                        save(worker, "d\(i)-\(t)")
                    }
                    c.draw(worker, in: CGRect(x: x - 56, y: y + 58, width: 112, height: 112))
                    let label = NSAttributedString(string: activity.label, attributes: [
                        .font: NSFont.systemFont(ofSize: 20, weight: .medium), .foregroundColor: textColor
                    ])
                    let line = CTLineCreateWithAttributedString(label)
                    let lineWidth = Int(CTLineGetTypographicBounds(line, nil, nil, nil))
                    let left = x - (lineWidth + 42) / 2
                    c.saveGState()
                    c.clip(to: CGRect(x: left, y: y + 16, width: 36, height: 36), mask: menu)
                    c.setFillColor(textColor.cgColor)
                    c.fill(CGRect(x: left, y: y + 16, width: 36, height: 36))
                    c.restoreGState()
                    c.textPosition = CGPoint(x: left + 42, y: y + 27)
                    CTLineDraw(line, c)
                }
            }
            let frame = c.makeImage()!
            if t == 0 { save(frame, "contact") }
            let duration = t % 3 == 1 ? 0.16 : 0.17
            CGImageDestinationAddImage(gif, frame,
                [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: duration]] as CFDictionary)
        }
        precondition(CGImageDestinationFinalize(gif))
        print(output.path)
    }
}
