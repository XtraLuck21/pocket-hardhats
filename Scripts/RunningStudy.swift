// Offline animation study. From the repo root, run:
// cat Sources/PocketHardhats/Core/Models.swift Sources/PocketHardhats/Art/CrewArt.swift Scripts/RunningStudy.swift | swift -
import AppKit
import ImageIO
import UniformTypeIdentifiers

private enum RunningStudy {
    static let width = 1320
    static let height = 826
    static let steps = 24  // 4 seconds per pose at the app's 6 fps
    static let poses: [Activity] = [.researching, .implementing, .running, .testing]
    static let count = poses.count * steps
    static let green: UInt32 = 0x087160
    static let ink: UInt32 = 0x242933
    static let grey: UInt32 = 0x556367

    static func color(_ rgb: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    static func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> CGRect {
        CGRect(x: x, y: height - y - h, width: w, height: h)
    }

    static func canvas() -> CGContext {
        let c = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .none
        return c
    }

    static func backdrop(_ workers: [Worker]) -> CGImage {
        let c = canvas()
        func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ rgb: UInt32, _ radius: CGFloat = 0) {
            c.setFillColor(color(rgb).cgColor)
            c.addPath(CGPath(roundedRect: rect(x,y,w,h), cornerWidth: radius, cornerHeight: radius, transform: nil))
            c.fillPath()
        }
        func label(_ text: String, _ x: Int, _ y: Int, _ size: CGFloat, _ rgb: UInt32, _ weight: NSFont.Weight = .regular) {
            let label = NSAttributedString(string: text, attributes: [
                .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color(rgb)
            ])
            c.textPosition = CGPoint(x: x, y: height - y)
            CTLineDraw(CTLineCreateWithAttributedString(label), c)
        }
        box(0,0,width,height,0xe7efef)
        c.draw(CrewArt.hardhat, in: rect(56,50,64,32))
        label("Rotating poses", 139, 81, 43, ink, .bold)
        label("Pocket Hardhats   /   Offline study", 868, 77, 26, grey, .medium)
        label("All four sessions stay in the Running state. The props are decorative and don’t indicate task type.", 56, 138, 26, grey)
        for column in 0...1 {
            let x = 44 + column * 632
            box(x,179,600,604,0xf8f8f4,32)
            let current = column == 0
            box(x+31,208,85,46,current ? 0xe6e8e6 : 0xd2eee7,12)
            label(current ? "App" : "Idea", x+47, 240, 23, current ? grey : green, .semibold)
            label(current ? "All jogging" : "Rotation", x+132,243,32,ink,.bold)
            label(current ? "Same pose" : "Switch every 4 sec", x + (current ? 453 : 378),239,22,grey)
            box(x+30,277,540,2,0xdedfdc)
            for (i,worker) in workers.enumerated() {
                let row = 283 + i * 120
                label(worker.name,x+157,row+70,30,ink,.semibold)
                label(worker.activity.label(in: .english),x+460,row+70,25,green,.medium)
            }
        }
        return c.makeImage()!
    }

    static func write() {
        // Preserve the original research palette by keeping the archived seeds.
        let workers = PreviewSamples.snapshot(4).workers.enumerated().map { index, original in
            Worker(id: "demo-\(index)", project: original.project, name: original.name,
                   activity: .running, isRunning: true)
        }
        precondition(workers.count == 4)
        let background = backdrop(workers)
        let file = URL(fileURLWithPath: "Docs/Previews/running-study.gif")
        let gif = CGImageDestinationCreateWithURL(file as CFURL, UTType.gif.identifier as CFString, count, nil)!
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for tick in 0..<count {
            autoreleasepool {
                let c = canvas()
                c.draw(background, in: rect(0,0,width,height))
                for (i,worker) in workers.enumerated() {
                    // Both columns use the same clock and stable worker appearance.
                    let frame = tick + 1 + worker.seed % 5
                    let phase = (tick + i * steps / 4) / steps
                    let proposal = poses[(i + phase) % poses.count]
                    for (column,pose) in [worker.activity,proposal].enumerated() {
                        let sprite = CrewArt.workerImage(activity: pose, seed: worker.seed, frame: frame)
                        c.draw(sprite, in: rect(74 + column*632,287 + i*120,112,112))
                    }
                }
                let delay = tick % 3 == 1 ? 0.16 : 0.17
                CGImageDestinationAddImage(gif,c.makeImage()!,
                    [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary)
            }
        }
        precondition(CGImageDestinationFinalize(gif))
    }
}

RunningStudy.write()
