// Compile with Models.swift and CrewArt.swift. No agent records or app windows are used.
import AppKit
import ImageIO
import UniformTypeIdentifiers

@main
enum OccupationPreview {
    private static let width = 1280
    private static let height = 402
    private static let seeds = [0, 9, 36, 43, 18, 70]
    private static let offsets = [0, 7, 9, 20, 26, 33]
    private static let ink = 0x25243a
    private static let slate = 0x526473

    private static func color(_ rgb: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    private static func frame(_ t: Int) -> CGImage {
        let c = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .none
        func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> CGRect {
            CGRect(x: x, y: height - y - h, width: w, height: h)
        }
        func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ rgb: Int) {
            c.setFillColor(color(rgb).cgColor)
            c.fill(rect(x, y, w, h))
        }
        func label(_ text: String, _ x: Int, _ y: Int, _ size: CGFloat, _ rgb: Int,
                   _ weight: NSFont.Weight, center: Bool = false) {
            let base = NSFont.systemFont(ofSize: size, weight: weight)
            let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
                .font: font, .foregroundColor: color(rgb)
            ]))
            let half = center ? Int(CTLineGetTypographicBounds(line, nil, nil, nil) / 2) : 0
            c.textPosition = CGPoint(x: x - half, y: height - y)
            CTLineDraw(line, c)
        }
        box(0, 0, width, height, 0xfaf8f0)
        c.draw(CrewArt.hardhat, in: rect(58, 37, 48, 24))
        label("Pocket Hardhats", 121, 61, 31, ink, .heavy)
        label("Running  ·  运行中", 1120, 60, 24, 0x086b5d, .semibold, center: true)
        box(56, 92, width - 112, 2, 0xdddcd1)
        box(0, 272, width, height - 272, 0xf0eee5)
        for (index, trade) in Occupation.allCases.enumerated() {
            let x = 140 + 200 * index
            let sprite = CrewArt.workerImage(activity: .running, seed: seeds[index], frame: t + offsets[index],
                                              occupation: trade)
            box(x - 49, 268, 98, 8, 0xdedcd3)
            c.draw(sprite, in: rect(x - 70, 138, 140, 140))
            label(trade.label(in: .english), x, 325, 26, ink, .bold, center: true)
            label(trade.label(in: .simplifiedChinese), x, 360, 21, slate, .medium, center: true)
        }
        return c.makeImage()!
    }

    static func main() throws {
        let output = URL(fileURLWithPath: "Docs/Previews/occupations.gif")
        let count = CrewArt.occupationFrames
        guard let gif = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString,
                                                        count, nil) else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for t in 0..<count {
            let seconds = t % 3 == 2 ? 0.16 : 0.17
            CGImageDestinationAddImage(gif, frame(t),
                [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: seconds]] as CFDictionary)
        }
        guard CGImageDestinationFinalize(gif) else { throw CocoaError(.fileWriteUnknown) }
    }
}
