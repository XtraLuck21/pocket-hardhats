import AppKit

@main
enum AppIcon {
    static func main() throws {
        let target = URL(fileURLWithPath: CommandLine.arguments[1])
        for size in [16, 32, 128, 256, 512] {
            for scale in 1...2 {
                let px = size * scale
                let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: px*4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.scaleBy(x: CGFloat(px)/1024, y: CGFloat(px)/1024)
                let shape = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                                   cornerWidth: 190, cornerHeight: 190, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -CGFloat(px)/64), blur: CGFloat(px)/40)
                c.setFillColor(NSColor.white.cgColor)
                c.addPath(shape)
                c.fillPath()
                c.restoreGState()
                c.addPath(shape)
                c.clip()
                let sky = [CGColor(red: 0.48, green: 0.79, blue: 0.93, alpha: 1),
                           CGColor(red: 0.93, green: 0.97, blue: 0.92, alpha: 1)] as CFArray
                c.drawLinearGradient(CGGradient(colorsSpace: nil, colors: sky, locations: [0, 1])!,
                                     start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 200), options: [.drawsAfterEndLocation])
                c.setFillColor(CGColor(gray: 1, alpha: 0.68))
                for rect in [CGRect(x: 90,y: 516,width: 240,height: 65), CGRect(x: 166,y: 581,width: 102,height: 38),
                             CGRect(x: 742,y: 615,width: 184,height: 52), CGRect(x: 806,y: 667,width: 86,height: 40)] {
                    c.fill(rect)
                }
                c.interpolationQuality = .none
                c.draw(CrewArt.workerImage(activity: .unknown, seed: 0, frame: 0),
                       in: CGRect(x: -48, y: -248, width: 1176, height: 1176))
                c.setStrokeColor(CGColor(gray: 1, alpha: 0.5))
                c.setLineWidth(12)
                c.addPath(shape)
                c.strokePath()
                let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
                let file = "icon_\(size)x\(size)" + (scale == 1 ? "" : "@2x") + ".png"
                try rep.representation(using: .png, properties: [:])!.write(to: target.appendingPathComponent(file))
            }
        }
    }
}
