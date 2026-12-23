import AppKit

// Finder supplies both icons, their labels and hit targets. This is only the backdrop.
@main
enum InstallerArt {
    static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[1])
        for scale in [1, 2] {
            let width = 580, height = 354
            let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width * scale,
                pixelsHigh: height * scale, bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            bitmap.size = NSSize(width: width, height: height)
            let graphics = NSGraphicsContext(bitmapImageRep: bitmap)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = graphics
            let c = graphics.cgContext
            func color(_ hex: Int) -> NSColor {
                NSColor(srgbRed: CGFloat((hex >> 16) & 255)/255, green: CGFloat((hex >> 8) & 255)/255,
                        blue: CGFloat(hex & 255)/255, alpha: 1)
            }
            func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ rgb: Int) {
                c.setFillColor(color(rgb).cgColor)
                c.fill(CGRect(x: x, y: y, width: w, height: h))
            }
            func centered(_ title: String, top: Int, font: NSFont, rgb: Int) {
                let string = NSAttributedString(string: title, attributes: [.font: font, .foregroundColor: color(rgb)])
                let size = string.size()
                string.draw(at: NSPoint(x: ((580-size.width)/2).rounded(), y: CGFloat(height-top)-size.height))
            }
            let sky = NSGradient(starting: color(0xf9f9f4), ending: color(0xd7f1fa))!
            sky.draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: 90)
            for (x,y) in [(12,278),(442,300),(490,223),(-60,206)] {
                rect(x,y,112,9,0xf7fcfd)
                rect(x+23,y+9,60,8,0xf7fcfd)
                rect(x+44,y+17,25,6,0xf7fcfd)
            }
            centered("Install Pocket Hardhats", top: 28, font: .systemFont(ofSize: 25, weight: .bold), rgb: 0x24293a)
            centered("Drag Pocket Hardhats to Applications.", top: 68,
                     font: .systemFont(ofSize: 14, weight: .medium), rgb: 0x3b5260)
            for i in 0..<5 {
                rect(315-i*4,179+i*4,6,6,0x167668)
                rect(315-i*4,179-i*4,6,6,0x167668)
            }
            rect(259,179,58,6,0x167668)
            for i in 0..<31 {
                let h = [23,45,35,47,31,56,19,27,34][i % 9]
                rect(i*20, 16, 19, h, 0xe1ebea)
                for j in 0..<(h/10) {
                    rect(i*20+4,20+j*10,4,5,0xf2f6ef)
                    rect(i*20+11,20+j*10,4,5,0xf2f6ef)
                }
            }
            rect(0,0,580,18,0x3b4452)
            rect(0,16,580,5,0x657989)
            for i in 0..<20 { rect(i*32,6,16,4,0xffcd62) }
            c.interpolationQuality = .none
            for (x,seed,act) in [(36,0,Activity.implementing),(108,2,.running),(406,5,.testing),(478,7,.waiting)] {
                c.draw(CrewArt.workerImage(activity: act, seed: seed, frame: 2), in: CGRect(x:x,y:17,width:56,height:56))
            }
            NSGraphicsContext.restoreGraphicsState()
            let name = scale == 1 ? "Setup.png" : "Setup@2x.png"
            try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
        }
    }
}
