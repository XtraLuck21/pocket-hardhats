// Offline animation study. From the repo root, run:
// cat Sources/PocketHardhats/Core/Models.swift Sources/PocketHardhats/Art/CrewArt.swift Scripts/ToolStudy.swift | swift -
import AppKit
import ImageIO
import UniformTypeIdentifiers

private enum ToolStudy {
    static let width = 1320
    static let height = 826
    static let count = 48  // eight seconds at 6 fps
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
        label("Two ways to assign poses", 139, 81, 43, ink, .bold)
        label("Pocket Hardhats   /   Offline study", 868, 77, 26, grey, .medium)
        label("All four sessions stay in the Running state. The props are decorative and don’t indicate task type.", 56, 138, 26, grey)
        for column in 0...1 {
            let x = 44 + column * 632
            box(x,179,600,604,0xf8f8f4,32)
            let current = column == 0
            box(x+31,208,85,46,current ? 0xe6e8e6 : 0xd2eee7,12)
            label(current ? "A" : "B", x+64, 241, 26, current ? grey : green, .semibold)
            label(current ? "Familiar poses" : "New props", x+132,243,32,ink,.bold)
            label(current ? "Fixed poses" : "Neutral tools", x + (current ? 453 : 432),239,22,grey)
            box(x+30,277,540,2,0xdedfdc)
            for (i,worker) in workers.enumerated() {
                let row = 283 + i * 120
                label(worker.name,x+157,row+70,30,ink,.semibold)
                label(worker.activity.label(in: .english),x+460,row+70,25,green,.medium)
            }
        }
        return c.makeImage()!
    }

    // These poses are bound to demo IDs. The renderer does not infer anything about tasks.
    enum Pose { case carry, dig, jog, plans }
    static let assignments: [String: Pose] = [
        "demo-0": .carry, "demo-1": .dig, "demo-2": .jog, "demo-3": .plans
    ]

    static func drawPlan(in c: CGContext, x: Int, y: Int, raised: Bool) {
        // Hand-authored in the same 28 px grid as CrewArt. The drafting lines never change.
        let palette: [UInt32] = [0x272339, 0x367da5, 0x599fc0, 0xd2f9ff, 0xfff4d5, 0xd0ab83]
        // Repose the near hand at the fold instead of leaving the neutral hand visible.
        c.setFillColor(color(0xf8f8f4).cgColor)
        c.fill(rect(x+24, y+76, 16, 16))
        let rows = [
            "....0000000000000.",
            "....0322223222230.",
            "....0323323233230.",
            "....0322223222230.",
            "00000323323233230.",
            "022443232232222300",
            "011553222232222340",
            "000003111131111350",
            "....0000000000000."
        ]
        for (row, encoded) in rows.enumerated() {
            for (column, character) in encoded.enumerated() {
                guard let index = character.wholeNumberValue else { continue }
                c.setFillColor(color(palette[index]).cgColor)
                c.fill(rect(x + (8 + column) * 4, y + (16 + row - (raised ? 1 : 0)) * 4, 4, 4))
            }
        }
    }

    static func proposed(_ worker: Worker, tick: Int, in c: CGContext, x: Int, y: Int) {
        let box = rect(x, y, 112, 112)
        let pose = assignments[worker.id]!
        let sprite: CGImage
        c.saveGState()
        defer { c.restoreGState() }
        // The four tracks have disjoint change points, including across the loop boundary.
        switch pose {
        case .carry:
            // A pair of short steps without bouncing the load or changing the silhouette.
            let phases = [0, 2, 2, 4, 5, 6, 8, 8, 10, 11, 0, 0]
            sprite = CrewArt.workerImage(activity: .implementing, seed: worker.seed,
                                         frame: phases[tick / 2 % phases.count])
        case .dig:
            // Keep the shovel near the ground, skipping the more emphatic dirt toss.
            let phases = [0, 0, 1, 2, 3, 3, 1, 0, 0, 0, 0, 0]
            sprite = CrewArt.workerImage(activity: .researching, seed: worker.seed,
                                         frame: phases[(tick + 8) % 24 / 2])
        case .jog:
            // Hold frames twice as long. Omit speed lines and jump frames on this side only.
            let phases = [1, 2, 3, 4, 6, 6, 7, 8, 9, 10, 0, 0]
            sprite = CrewArt.workerImage(activity: .running, seed: worker.seed,
                                         frame: phases[(tick + 7) % 24 / 2])
            c.clip(to: rect(x + 24, y, 88, 112))
        case .plans:
            let blink = tick == 14 || tick == 38
            sprite = CrewArt.workerImage(activity: .unknown, seed: worker.seed, frame: blink ? 10 : 0)
        }
        c.draw(sprite, in: box)
        if pose == .plans {
            drawPlan(in: c, x: x, y: y, raised: (24..<34).contains(tick))
        }
    }
    // Neutral props use the original resting body. Each worker has one prop for the whole loop.
    enum Prop { case tape, mallet, cart, blueprint }
    static let props: [String: Prop] = [
        "demo-0": .tape, "demo-1": .mallet, "demo-2": .cart, "demo-3": .blueprint
    ]

    static func neutral(_ worker: Worker, tick: Int, in c: CGContext, x: Int, y: Int) {
        let prop = props[worker.id]!
        if prop == .blueprint {
            proposed(worker, tick: tick, in: c, x: x, y: y)
            return
        }
        let colors: [Character:UInt32] = [
            "#":0x272339, "Y":0xffbe2f, "W":0xfff4d5, "G":0xd0ab83, "O":0xce7139,
            "L":0xfbbb76, "D":0x864437, "M":0x9eb7ca, "T":0x4ab8ae, "t":0x26787b,
            "V":0xbcebdd, "B":0x3673a2
        ]
        func stamp(_ x0: Int, _ y0: Int, _ lines: [String]) {
            for (row,line) in lines.enumerated() {
                for (col,id) in line.enumerated() where id != "." {
                    precondition(x0+col < 28 && y0+row < 28)
                    c.setFillColor(color(colors[id]!).cgColor)
                    c.fill(rect(x+(x0+col)*4,y+(y0+row)*4,4,4))
                }
            }
        }
        let t = tick % 24
        let blink = (prop == .tape && tick == 17) || (prop == .mallet && tick == 30)
            || (prop == .cart && tick == 9)
        let dx = prop == .cart || prop == .mallet ? 4 : 2
        let body = CrewArt.workerImage(activity: .unknown, seed: worker.seed, frame: blink ? 10 : 0)
        c.draw(body, in: rect(x - dx*4, y, 112, 112))
        // Replace the neutral glove by the hand gripping each tool.
        c.setFillColor(color(0xf8f8f4).cgColor)
        let handX = prop == .tape ? 6 : 17
        c.fill(rect(x + (handX - dx)*4, y+76, 16, 16))
        switch prop {
        case .tape:
            let extensionLength = (4..<12).contains(t) ? 2 : (2..<16).contains(t) ? 1 : 0
            let n = 8 + extensionLength
            stamp(15,17,["." + String(repeating: ".", count:n) + "#",
                         "#" + String(repeating: "#", count:n) + "#",
                         "#" + String(String(repeating:"Y#",count:5).prefix(n)) + "#",
                         "#" + String(repeating: "Y", count:n) + "#",
                         "#" + String(repeating: "#", count:n) + "#"])
            stamp(7,16,[
                "....#####.",
                "...#WYYYD#",
                "...#Y##YY#",
                "####Y#M#Y#",
                "#BWWY##YD#",
                "#BGGYYYDD#",
                "#########."
            ])
        case .mallet:
            let lift = (1..<5).contains(t) ? 2 : (t == 23 || t == 0 || (5..<8).contains(t)) ? 1 : 0
            stamp(18,6-lift,[
                "##########",
                "#WDLLLLDL#",
                "#LDLOOODO#",
                "#ODOOOODO#",
                "#DDDDDDDD#",
                "##########",
                "....#O#...",
                "....#O#...",
                "....#O#...",
                "....#O#...",
                "....#O#...",
                "....#O#...",
                "....#O#...",
                "....#O#...",
                "....#D#...",
                "....#D#...",
                "....###..."
            ])
            stamp(14,16-lift,[
                ".......##..",
                "......#WW#.",
                ".....##GG#.",
                "######B##..",
                "#BBBBB##...",
                "######....."
            ])
        case .cart:
            let step = (11..<13).contains(t) ? 1 : 0
            stamp(10+step,16,[
                ".....###########",
                "######VVVVVVVV#.",
                "#WW#.#TTTTTTTt#.",
                "#GG###TTTTTTt#..",
                ".##...#tttttt#..",
                ".......######...",
                ".......#..###...",
                "......#..#MMM#..",
                "......#..#M#M#..",
                "......#..#MMM#..",
                "..........###..."
            ])
        case .blueprint: break
        }
    }

    static func write() {
        // Preserve the original research palette by keeping the archived seeds.
        let workers = PreviewSamples.snapshot(4).workers.enumerated().map { index, original in
            Worker(id: "demo-\(index)", project: original.project, name: original.name,
                   activity: .running, isRunning: true)
        }
        precondition(workers.count == 4)
        let background = backdrop(workers)
        let file = URL(fileURLWithPath: "Docs/Previews/tool-study.gif")
        let gif = CGImageDestinationCreateWithURL(file as CFURL, UTType.gif.identifier as CFString, count, nil)!
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for tick in 0..<count {
            autoreleasepool {
                let c = canvas()
                c.draw(background, in: rect(0,0,width,height))
                for (i,worker) in workers.enumerated() {
                    // Both columns use the same clock and stable worker appearance.
                    let y = 287 + i * 120
                    proposed(worker, tick: tick, in: c, x: 74, y: y)
                    neutral(worker, tick: tick, in: c, x: 706, y: y)
                }
                let delay = tick % 3 == 1 ? 0.16 : 0.17
                CGImageDestinationAddImage(gif, c.makeImage()!,
                    [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary)
            }
        }
        precondition(CGImageDestinationFinalize(gif))
    }
}

ToolStudy.write()
