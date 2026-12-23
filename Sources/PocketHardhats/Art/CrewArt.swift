import SwiftUI
import AppKit

struct WorkerSprite: View {
    let activity: Activity
    let seed: Int
    let frame: Int
    let occupation: Occupation?
    let ready: Bool
    @Environment(\.colorScheme) private var scheme

    init(activity: Activity, seed: Int, frame: Int, occupation: Occupation? = nil, ready: Bool = false) {
        self.activity = activity
        self.seed = seed
        self.frame = frame
        self.occupation = occupation
        self.ready = ready
    }

    var body: some View {
        Image(decorative: CrewArt.workerImage(activity: activity, seed: seed, frame: frame, dark: scheme == .dark,
                                              occupation: occupation, ready: ready),
              scale: 1, orientation: .up)
            .interpolation(.none)
            .resizable()
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
    }
}

enum CrewArt {
    static let hardhat: CGImage = {
        let g = Grid(16)
        Painter(style: 0, phase: 0).helmet(0, 0, on: g)
        return g.image.cropping(to: CGRect(x: 0, y: 0, width: 16, height: 8))!
    }()

    private static let cache: NSCache<NSString, CGImage> = {
        let cache = NSCache<NSString, CGImage>()
        cache.countLimit = 384
        return cache
    }()

    static let occupationFrames = 48

    static func workerImage(activity: Activity, seed: Int, frame: Int, dark: Bool = false,
                            occupation: Occupation? = nil, ready: Bool = false) -> CGImage {
        let style = Int(seed.magnitude % 96)
        // A trade is decorative. It never replaces evidence about a specific activity.
        let trade = activity == .running && !ready ? occupation : nil
        let phase = Int(frame.magnitude % UInt(trade == nil ? 12 : occupationFrames))
        let pose = ready ? "ready" : trade?.rawValue ?? activity.rawValue
        let key = "\(style)-\(pose)-\(phase)-\(dark)" as NSString
        if let image = cache.object(forKey: key) { return image }
        let painter = Painter(style: style, phase: phase % 12)
        let image = painter.draw(activity, dark: dark, occupation: trade, frame: phase, ready: ready)
        cache.setObject(image, forKey: key)
        return image
    }

    static func menuImage(activity: Activity, frame: Int, ready: Bool = false) -> NSImage {
        let image = NSImage(cgImage: Painter.menu(activity, Int(frame.magnitude % 12), ready: ready),
                            size: NSSize(width: 18, height: 18))
        image.isTemplate = true
        return image
    }
}

// Opaque sRGB pixels and clear space, with the origin at the top left.
private final class Grid {
    private let size: Int
    private var pixels: [UInt32]

    init(_ size: Int) {
        self.size = size
        pixels = Array(repeating: 0, count: size * size)
    }

    func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: UInt32) {
        precondition(x >= 0 && y >= 0 && x + w <= size && y + h <= size)
        let pixel = (color << 8 | 0xff).bigEndian
        for row in y..<(y + h) {
            for column in x..<(x + w) {
                pixels[row * size + column] = pixel
            }
        }
    }

    func stamp(_ x: Int, _ y: Int, _ rows: [String], _ palette: [UInt32]) {
        for (dy, row) in rows.enumerated() {
            for (dx, c) in row.enumerated() {
                if let index = c.wholeNumberValue {
                    box(x + dx, y + dy, 1, 1, palette[index])
                }
            }
        }
    }

    // Lift only the outermost ink on dark surfaces so eyes and internal details stay dark.
    func liftEdges(_ ink: UInt32) {
        let edge = (ink << 8 | 0xff).bigEndian
        for i in pixels.indices where pixels[i] == edge {
            if i < size || i >= size * (size - 1) || i % size == 0 || i % size == size - 1 ||
                pixels[i - 1] == 0 || pixels[i + 1] == 0 || pixels[i - size] == 0 || pixels[i + size] == 0 {
                pixels[i] = UInt32(0x67617bff).bigEndian
            }
        }
    }

    var image: CGImage {
        let bytes = pixels.withUnsafeBytes { Data($0) }
        return CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: CGDataProvider(data: bytes as CFData)!, decode: nil,
                       shouldInterpolate: false, intent: .defaultIntent)!
    }
}

private final class Painter {
    private let g = Grid(28)
    private let ink: UInt32 = 0x272339
    private let cream: UInt32 = 0xfff4d5
    private let sky: UInt32 = 0x99e4ef
    private let t: Int
    private let hat: [UInt32]
    private let skin: [UInt32]
    private let denim: [UInt32]

    init(style: Int, phase: Int) {
        t = phase
        let helmets: [[UInt32]] = [
            [0xffbb36, 0xffea87, 0xd86a20], [0xff7154, 0xffb37d, 0xb73747],
            [0x47cdb6, 0xa0ffda, 0x197e80], [0xa49aff, 0xe0caff, 0x675baf],
            [0x66abf9, 0xafe6ff, 0x3f5dc3], [0xff91b9, 0xffceda, 0xca4f7c],
            [0xa5d753, 0xe6ff98, 0x5b9539], [0xfff5d8, 0xffffff, 0xbc9887]
        ]
        let faces: [[UInt32]] = [
            [0xffd49c, 0xd98056, 0xff8a66], [0xb9704d, 0x84453b, 0xf88d69],
            [0xffc7ab, 0xdb8365, 0xf88078], [0xe8a268, 0xaa5942, 0xfa7752]
        ]
        let uniforms: [[UInt32]] = [[0x4576b6, 0x29456f], [0x27878d, 0x205064], [0x8064ab, 0x503f74]]
        let look = WorkerLook(style: style)
        hat = helmets[look.helmet]
        skin = faces[look.face]
        denim = uniforms[look.uniform]
    }

    func helmet(_ x: Int, _ y: Int, on canvas: Grid) {
        canvas.stamp(x, y, [
            "......00000.....",
            "...0001121300...",
            "..012211213110..",
            ".0122211211130..",
            ".02111111111330.",
            ".01333333333330.",
            "0111111111111110",
            ".00000000000000."
        ], [ink] + hat)
    }

    private func face(_ x: Int, _ y: Int, _ activity: Activity) {
        g.stamp(x + 1, y + 8, [
            ".044422222220.",
            ".044211111110.",
            "0424211111110.",
            "0211111111110.",
            ".0221331111130",
            "..02111111110.",
            "...000000000.."
        ], [ink] + skin + [0x653933])
        for i in [7, 11] {
            if activity == .idle || t == 10 && activity != .error {
                g.box(x + i, y + 11, 2, 1, ink)
            } else if activity == .error {
                g.stamp(x + i, y + 9, ["0.0", ".0.", "0.0"], [ink])
            } else if activity == .thinking && t < 8 {
                g.box(x + i, y + 9, 1, 2, ink)
            } else {
                g.box(x + i, y + 10, 1, 2, ink)
            }
        }
        if activity == .waiting || activity == .error {
            g.box(x + 9, y + 12, 1, 1, ink)
        } else if activity != .idle {
            g.box(x + 9, y + 12, 2, 1, ink)
        }
        helmet(x, y, on: g)
    }

    private func bib(_ x: Int, _ y: Int) {
        g.stamp(x + 2, y + 14, [
            "..000000000..",
            ".0413333140..",
            "034133331430.",
            "032111111230.",
            "002114414200.",
            ".0221111220..",
            ".0000000000.."
        ], [ink] + denim + [cream, hat[0]])
    }

    private func boot(_ x: Int, _ y: Int) {
        g.stamp(x, y, ["0000.", "01220", "00000"], [ink, 0xd68045, 0x9f5432])
    }

    private func glove(_ x: Int, _ y: Int) {
        g.stamp(x, y, [".00.", "0110", "0220", ".00."], [ink, cream, 0xd0ab83])
    }

    // Running means that the turn is active. No tools or specific work are implied.
    private func hustle() {
        let stride = [3, 2, 1, 0, 0, 2][t % 6]
        let lift = [1, 0, 0, 0, 1, 2][t % 6]
        let y = 2 - lift / 2
        let sweep = [3, 2, 1, 0, -1, -2, -3, -2, -1, 0, 1, 2][t]
        for i in 0...2 {
            let trail = (t + 4 * i) % 12
            g.box(1 + trail / 3, 11 + 3 * i, 5 - trail / 3, 1, 0x509aa6)
        }
        boot(10 - stride, 23 - lift)
        boot(15 + stride, 23 - (stride == 3 ? 1 : 0))
        if lift == 2 { g.box(16, 22, 3, 1, ink) }
        g.box(18, 17, 5, 3, ink)
        g.box(19, 18, 3, 1, denim[0])
        glove(19 + sweep, 17 - abs(sweep) / 2)
        bib(7, y)
        face(8, y, .running)
        g.box(9, 18, 6, 3, ink)
        g.box(10, 19, 4, 1, denim[0])
        glove(11 - sweep, 18 - abs(sweep) / 2)
    }

    private func think(_ y: Int) {
        bib(2, y)
        face(2, y, .thinking)
        glove(3, y + 17)
        g.box(13, y + 14, 4, 5, ink)
        g.box(14, y + 15, 2, 3, denim[0])
        glove(12, y + 12)
        let top = (3...7).contains(t) ? 1 : 2
        g.stamp(18, top, [
            "..00000..",
            ".0111110.",
            "011111110",
            "011111110",
            "011111110",
            ".0222220.",
            "..00000.."
        ], [ink, 0xf4fcff, sky])
        for i in 0...2 {
            let lit = i == t / 4
            g.box(20 + 2 * i, top + (lit ? 2 : 3), 1, lit ? 2 : 1, lit ? 0x1157cb : 0x7392b1)
        }
        g.stamp(18, top + 7, [".00.", ".010", "..0.", "0..."], [ink, sky])
    }

    private func generate(_ y: Int) {
        bib(2, y)
        face(2, y, .generating)
        glove(3, y + 17)
        g.box(14, 18, 6, 4, ink)
        g.box(15, 19, 4, 2, denim[0])
        glove(18, t % 4 == 2 ? 16 : 17)
        g.stamp(16, 5, [
            ".0000000000.",
            "011111111110",
            "011111111110",
            "011111111110",
            "011111111110",
            "011111111110",
            "011111111110",
            "011111111110",
            "022222222220",
            ".0022200000.",
            "..0220......",
            "..000......."
        ], [ink, 0xf0fff2, 0x93dcbf])
        let progress = (t + 9) % 12
        g.box(18, 7, 7, 1, 0x096852)
        g.box(18, 9, min(7, progress + 1), 1, 0x096852)
        if progress >= 7 {
            g.box(18, 11, progress - 6, 1, 0x096852)
        }
    }

    private func carry(_ y: Int) {
        let lift = [0, 0, 1, 2, 1, 0][t % 6]
        let a = 23 - (t < 6 ? lift : 0)
        let b = 23 - (t >= 6 ? lift : 0)
        boot(5 - (a < 23 ? 2 : 0), a)
        boot(11 + (b < 23 ? 2 : 0), b)
        if y == 1 { g.box(a == 23 ? 6 : 11, 22, 3, 1, ink) }
        bib(2, y)
        face(2, y, .implementing)
        for (x, top) in [(13, 13 + y), (15, 17 + y)] {
            g.stamp(x, top, [
                "000000000000",
                "012222222230",
                "023333333330",
                "033333333330",
                "000000000000"
            ], [ink, cream, 0xffac6f, 0xc4503b])
        }
        g.box(7, y + 17, 7, 4, ink)
        g.box(8, y + 18, 5, 2, denim[0])
        glove(12, y + 17)
        glove(20, y + 20)
    }

    private func dig() {
        let blade = [20, 21, 22, 22, 22, 20, 17, 14, 13, 14, 16, 18][t]
        let lean = blade >= 21 ? 1 : 0
        let y = 2 + lean
        boot(4, 23)
        boot(10, 23)
        bib(1 + lean, y)
        face(1 + lean, y, .researching)
        g.stamp(16, 23, [
            "....11.....",
            "..12231.11.",
            "12233333331",
            "33333333333"
        ], [ink, 0xe89d54, 0xbe6c45, 0x864437])
        let grip = 17 + lean + (blade < 17 ? 2 : 0)
        for i in 0...12 {
            let row = grip + (blade - grip) * i / 12
            g.box(8 + i, row, 1, 3, ink)
            g.box(8 + i, row + 1, 1, 1, 0xd48749)
        }
        g.stamp(19, blade - 1, [
            "000000.",
            "0122210",
            "0222330",
            ".03330.",
            "..000.."
        ], [ink, cream, 0xacc9d8, 0x607890])
        glove(7, grip - 1)
        glove(14, grip + (blade - grip) / 2 - 1)
        if (5...8).contains(t) {
            g.box(22, blade - 2, 3, 2, 0xa2613e)
            g.box(23, blade - 3, 2, 1, 0xe89d54)
        }
        if t >= 8 {
            let k = t - 8
            g.box(24 + k / 2, 8 + k * k, 2, 2, 0xba6a42)
            g.box(22 + k, 7 + k * k, 1, 1, 0xe89d54)
        }
    }

    private func inspect(_ y: Int) {
        let x = [12, 12, 13, 14, 16, 17, 17, 16, 15, 13, 12, 12][t]
        let top = [9, 9, 9, 10, 11, 12, 12, 12, 11, 10, 9, 9][t]
        bib(2, y)
        face(2, y, .testing)
        glove(3, y + 17)
        g.box(12, 19, 4, 3, ink)
        g.box(12, 20, 3, 1, denim[0])
        g.stamp(x - 2, top, [
            ".....0000...",
            "....011110..",
            "...01222210.",
            "..0123322210",
            "..0123222210",
            "..0122022210",
            "..0122222210",
            "...01222210.",
            "..00011110..",
            ".040.0000...",
            "040.........",
            ".0.........."
        ], [ink, 0x5983a2, sky, 0xffffff, 0xc98153])
        glove(x - 3, top + 9)
    }

    private func wave(_ y: Int) {
        let top = [2, 1, 1, 2, 3, 4, 4, 4, 4, 4, 3, 3][t]
        bib(2, y)
        face(2, y, .waiting)
        glove(3, y + 17)
        g.box(21, top + 9, 3, 9, ink)
        g.box(22, top + 9, 1, 8, 0xbb643d)
        g.box(14, 17, 5, 4, ink)
        g.box(15, 18, 3, 2, denim[0])
        for i in 0...4 {
            let row = 17 - (5 - top) * i / 4
            g.box(18 + i, row, 1, 4, ink)
            g.box(18 + i, row + 1, 1, 2, denim[0])
        }
        glove(20, top + 12)
        g.stamp(17, top, [
            ".00000000.",
            "0111111110",
            "0111221110",
            "0111221110",
            "0111221110",
            "0111221110",
            "0111111110",
            "0111221110",
            "0111221110",
            "0333333330",
            ".00000000."
        ], [ink, 0xffefae, 0xc34828, 0xffb43e])
    }

    private func nap() {
        let y = t < 7 ? 4 : 5
        g.stamp(3, 20, [
            "00000000000",
            "01222222210",
            "02332223320",
            "02223332220",
            "02332223320",
            "00000000000"
        ], [ink, 0xffd18a, 0xb96740, 0x784034])
        bib(3, 3)
        face(3, y, .idle)
        boot(11, 23)
        boot(16, 23)
        glove(5, 20)
        // Coffee cup resting on the boots, with two little curls of steam.
        g.stamp(14, 17, [
            "0000000..",
            "012222100",
            "011113010",
            "011113000",
            "0333330..",
            ".00000..."
        ], [ink, cream, 0x663331, 0xe99342])
        glove(11, 19)
        for phase in [t, (t + 6) % 12] {
            g.box(20 + phase / 4, 15 - phase, 2, 2, 0x8b94af)
            g.box(21 + phase / 4, 14 - phase, 1, 1, 0x8b94af)
        }
    }

    private func puzzled(_ y: Int) {
        let shake = [0, 0, 0, -1, 1, -1, 1, 0, 0, 0, 0, 0][t]
        bib(3, y)
        face(3 + shake, y, .error)
        glove(4, y + 17)
        g.box(15, 17, 5, 4, ink)
        g.box(16, 18, 3, 2, denim[0])
        glove(17 + shake, 15)
        g.stamp(20, t < 6 ? 1 : 3, [
            ".00000.",
            "0111110",
            "0110110",
            ".00.110",
            "..0110.",
            "..010..",
            "..000..",
            "..010..",
            "..000.."
        ], [ink, 0xff7856])
        if t < 7 {
            g.stamp(1, 9 + t, [".1.", "111", "121", ".2."], [ink, sky, 0x3882b0])
        }
    }

    func draw(_ activity: Activity, dark: Bool, occupation: Occupation?, frame: Int, ready: Bool) -> CGImage {
        if ready {
            finish()
        } else if let occupation {
            work(occupation, frame: frame)
        } else {
            signal(activity)
        }
        if dark { g.liftEdges(ink) }
        return g.image
    }

    private func signal(_ activity: Activity) {
        let y = (t == 6 || t == 7) ? 3 : 2
        switch activity {
        case .running: hustle()
        case .researching: dig()
        case .implementing: carry(t % 6 == 3 ? 1 : 2)
        case .idle: nap()
        default:
            let x = activity == .unknown ? 6 : 4
            boot(x + 1, 23)
            boot(x + 7, 23)
            switch activity {
            case .thinking: think(y)
            case .generating: generate(y)
            case .waiting: wave(y)
            case .testing: inspect(y)
            case .error: puzzled(y)
            default:
                bib(5, y)
                face(5, y, activity)
                glove(6, y + 17)
                glove(17, y + 17)
            }
        }
    }

    // A separate 1-bit motif keeps the hard hat legible on translucent menu bars.
    static func menu(_ source: Activity, _ t: Int, ready: Bool) -> CGImage {
        let g = Grid(18)
        let activity: Activity = ready ? .waiting : source
        let active = [.implementing, .researching, .testing, .running].contains(activity)
        let y = active && t % 6 < 3 ? 1 : 2
        let x = activity == .unknown ? 2 : 0
        g.stamp(x, y, [
            ".....0000.....",
            "...000.0000...",
            "..0000.00000..",
            ".00000.000000.",
            ".000000000000.",
            "..............",
            "00000000000000",
            "00000000000000",
            ".00........00.",
            ".00........00.",
            ".00........00.",
            ".00........00.",
            "..00......00..",
            "...00000000...",
            "....000000...."
        ], [0])
        for eye in [5, 8] {
            if t == 10 || activity == .idle {
                g.box(x + eye - 1, y + 11, 2, 1, 0)
            } else {
                g.box(x + eye, y + 9, 1, 3, 0)
            }
        }
        if ready {
            g.stamp(12, (4...7).contains(t) ? 0 : 1,
                    [".....0", "....00", "0..00.", "0000..", ".00..."], [0])
            return g.image
        }
        let offset = t < 4 ? 0 : 1
        switch activity {
        case .running:
            g.stamp(14 + offset, 2, ["0..", "00.", ".00", "00.", "0.."], [0])
        case .thinking:
            for i in 0...2 {
                g.box(15, 2 + i * 4, 2, t / 4 == i ? 3 : 1, 0)
            }
        case .generating:
            g.box(14, 1, 4, 1, 0)
            g.box(14, 3, 4, 1, 0)
            g.box(14, 5, 1 + t / 4, 1, 0)
        case .waiting:
            g.stamp(15, 1 + offset, ["000", "000", "000", "000", "000", "000", ".0.", "...", "...", "000", "000", "000"], [0])
        case .error:
            g.stamp(14, 1 + offset, ["0..0", "0..0", ".00.", "0..0", "0..0"], [0])
        case .idle:
            g.stamp(14, 1, ["0000", "...0", "..0.", ".0..", "0000"], [0])
        case .researching:
            g.stamp(14, 7 + offset, [".00.", ".00.", ".00.", ".00.", "0000", "0000", ".00."], [0])
        case .implementing:
            g.stamp(13, 9 + offset, ["0000.", "0000.", ".....", ".0000", ".0000"], [0])
        case .testing:
            g.stamp(13, 1 + offset, [".000.", "0...0", "0...0", ".000.", "...00"], [0])
        case .unknown: break
        }
        return g.image
    }
}

// Each trade has two 18-tick passes, then a short pause with its tool still in hand.
// These are costumes for Running. The tools never imply a particular Codex operation.
private extension Painter {
    func work(_ trade: Occupation, frame: Int) {
        let beat = frame < 36 ? frame % 18 : 0
        let rest = max(0, frame - 36)
        switch trade {
        case .digger: shovel(beat, rest)
        case .bricklayer: masonry(beat, rest)
        case .carpenter: hammer(beat, rest)
        case .drafter: draft(beat, rest)
        case .inspector: survey(beat, rest)
        case .hauler: cart(beat, rest)
        }
    }

    // Three-pixel articulated handles and sleeves with an unbroken one-pixel edge.
    func link(_ x: Int, _ y: Int, _ endX: Int, _ endY: Int, _ fill: UInt32) {
        let length = max(1, abs(endX - x), abs(endY - y))
        for border in [1, 0] {
            for i in 0...length {
                let col = x + (endX - x) * i / length
                let row = y + (endY - y) * i / length
                g.box(col - border, row - border, border * 2 + 1, border * 2 + 1, border == 1 ? ink : fill)
            }
        }
    }

    func stance(_ lean: Int = 0, _ dip: Int = 0) {
        boot(4, 23)
        boot(10, 23)
        bib(1, 2 + dip)
        face(1 + lean, 2 + dip, .running)
    }

    // Extend the free hand to the brim, then let it fall naturally.
    func adjustHat(_ rest: Int, from x: Int = 3, y: Int = 19) {
        let amount = [0, 1, 3, 6, 9, 11, 11, 10, 9, 5, 2, 0][rest]
        let left = x - (x - 1) * amount / 11
        let top = y - (y - 8) * amount / 11
        link(5, 18, left + 1, top + 2, denim[0])
        glove(left, top)
    }

    func shovel(_ beat: Int, _ rest: Int) {
        let blade = [18, 19, 20, 22, 22, 22, 21, 19, 16, 14, 12, 12, 13, 14, 15, 16, 17, 18][beat]
        let lean = blade >= 20 ? 1 : 0
        stance(lean, lean)
        g.stamp(16, 23, [
            "....11.....", "..12231.11.", "12233333331", "33333333333"
        ], [ink, 0xe89d54, 0xbe6c45, 0x864437])
        let y = 17 + lean + (blade < 16 ? 2 : 0)
        link(7, y, 21, blade, 0xd48749)
        g.stamp(19, blade - 1, [
            "000000.", "0122210", "0222330", "0222330", ".03330.", "..000.."
        ], [ink, cream, 0xacc9d8, 0x607890])
        link(12, 18, 15, y + (blade - y) / 2, denim[0])
        glove(14, y + (blade - y) / 2 - 1)
        if rest > 0 {
            // Wipe the brow from the temple inwards, keeping the shovel balanced.
            let col = [6, 4, 2, 2, 3, 5, 6, 5, 3, 2, 4, 6][rest]
            let row = [16, 14, 12, 10, 9, 9, 9, 9, 10, 12, 14, 16][rest]
            link(5, 18, 3, row + 2, denim[0])
            link(3, row + 2, col + 1, row + 1, denim[0])
            glove(col, row)
            if (3...8).contains(rest) {
                g.stamp(18, 5 + rest, [".0.", "010", ".0."], [0x3786b0, sky])
            }
        } else {
            glove(6, y - 1)
        }
        if (5...10).contains(beat) {
            g.box(21, blade - 2, 4, 2, 0xa2613e)
            g.box(22, blade - 3, 2, 1, 0xe89d54)
        }
        if (11...16).contains(beat) {
            let k = beat - 11
            let top = [7, 6, 7, 10, 15, 21][k]
            g.box(22 + min(4, k), top, 2, 2, 0xba6a42)
            g.box(20 + k, top + 2, 1, 1, 0xe89d54)
        }
    }

    func masonry(_ beat: Int, _ rest: Int) {
        // Bring a brick forward, lower it onto the bed, pat it, advance the course.
        let x = [10, 11, 12, 13, 15, 16, 17, 17, 17, 17, 17, 17, 17, 18, 20, 23, 26, 28][beat]
        let top = [16, 15, 14, 13, 13, 14, 15, 16, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17][beat]
        let reach = (5...13).contains(beat) ? 1 : 0
        stance(reach, (8...10).contains(beat) ? 1 : 0)
        func brick(_ left: Int, _ y: Int) {
            let width = min(11, 28 - left)
            guard width > 0 else { return }
            g.box(left, y, width, 5, ink)
            if width > 1 {
                g.box(left + 1, y + 1, min(9, width - 1), 1, 0xffad70)
                g.box(left + 1, y + 2, min(9, width - 1), 2, 0xc35740)
            }
        }
        brick(15, 21)
        g.box(25, 21, 3, 5, ink)
        g.box(26, 22, 2, 3, 0xd86a4a)
        let grip = [18, 19, 20, 21, 23, 24, 24, 23, 21, 20, 20, 20, 19, 18, 17, 17, 18, 18][beat]
        let hand = [18, 17, 16, 15, 15, 16, 17, 16, 14, 12, 14, 13, 14, 16, 18, 19, 19, 18][beat]
        link(12, 18, grip + 1, hand + 1, denim[0])
        brick(x, top)
        if beat >= 14 { brick(10, 33 - beat) }
        glove(grip, hand)
        let near = [8, 9, 10, 11, 13, 14, 14, 14, 14, 14, 14, 13, 12, 10, 8, 8, 8, 8][beat]
        if rest > 0 {
            adjustHat(rest, from: 8, y: 18)
        } else {
            let h = beat < 14 ? top + 2 : 35 - beat
            link(6, 19, near + 1, h + 1, denim[0])
            glove(near, h)
        }
    }

    func hammer(_ beat: Int, _ rest: Int) {
        // Raise the mallet, drive the nail in two strikes, then line up a new nail.
        let swing = [1, 0, 0, 1, 2, 3, 4, 3, 2, 1, 1, 2, 3, 5, 4, 3, 2, 1][beat]
        let strike = swing >= 4
        stance(strike ? 1 : 0, strike ? 1 : 0)
        adjustHat(rest)
        g.stamp(15, 21, [
            "0000000000000", "0111111111110", "0222232222220", "0333333333330", "0000000000000"
        ], [ink, 0xffcf79, 0xd58943, 0x885033])
        let nail = beat < 6 || beat == 17 ? 17 : beat < 13 || beat == 16 ? 19 : 20
        g.box(23, nail, 1, 21 - nail, ink)
        g.box(22, nail, 3, 1, ink)
        let x = [19, 20, 21, 22, 23, 23][swing]
        let y = [5, 6, 8, 11, 15, 16][swing]
        let grip = 15 + min(3, swing)
        link(12, 18, grip, 16 + swing / 2, denim[0])
        link(grip - 1, 19 + swing / 2, x, y, 0xc37d43)
        let wood: [UInt32] = [ink, 0xffda94, 0xd58943, 0x884428]
        if swing < 2 {
            g.stamp(x - 4, y - 2, [
                "000000000", "011111110", "023222320", "033333330", "000000000"
            ], wood)
        } else if swing < 4 {
            g.stamp(x - 4, y - 4, [
                "..00.....", ".0110....", "012210...", "0322210..", ".0322210.",
                "..0322210", "...03220.", "....030..", ".....0..."
            ], wood)
        } else {
            g.stamp(x - 2, y - 4, [
                "00000", "01230", "01230", "01230", "01230", "01230", "01230", "00000"
            ], wood)
        }
        glove(grip - 2, 15 + swing / 2)
        if beat == 6 || beat == 13 {
            g.box(26, y + 2, 2, 1, 0xf59734)
            g.box(26, y, 1, 1, 0xf59734)
        }
    }

    func draft(_ beat: Int, _ rest: Int) {
        let look = (3...8).contains(rest)
        boot(4, 23)
        boot(10, 23)
        bib(1, 2)
        face(look ? 1 : 2, 2, look ? .thinking : .running)
        g.stamp(10, 16, [
            ".000...........00.", "012100000000001210", "011222222222222110",
            "011233333222222110", "011232223222222110", "011233233333332110",
            "011222222222222110", "012100000000001210", ".000...........00."
        ], [ink, 0x9fe4ff, 0x2165af, 0xf5fcff])
        glove(9, 19)
        let point = [20, 20, 19, 18, 17, 17, 17, 18, 19, 20, 21, 21, 21, 21, 21, 21, 20, 20][beat]
        let lift = rest > 0 ? [0, 1, 2, 3, 4, 4, 4, 4, 3, 2, 1, 0][rest]
                            : [0, 1, 2, 2, 1, 0, 0, 0, 0, 0, 0, 0, -1, -2, -1, 0, 0, 0][beat]
        g.box(18, 19, max(1, point - 17), 1, 0xf5fcff)
        if (12...15).contains(beat) { g.box(21, 19, 1, 2, 0xf5fcff) }
        link(13, 17, point + 2, 15 - lift, denim[0])
        g.stamp(point - 1, 11 - lift, [
            ".....00.", "....0330", "...01230", "..01220.", ".01220..",
            "01220...", "0440....", "040.....", "0......."
        ], [ink, 0xffed91, 0xffa42f, 0xfe7d6b, cream])
        glove(point + 1, 14 - lift)
    }

    func survey(_ beat: Int, _ rest: Int) {
        let tilt = [0, 0, 1, 2, 3, 4, 4, 4, 3, 2, 1, 0][rest]
        let x = [12, 12, 13, 14, 15, 16, 17, 17, 17, 16, 15, 14, 14, 14, 13, 12, 12, 12][beat] + tilt
        let y = [9, 9, 9, 10, 11, 12, 13, 13, 13, 13, 12, 12, 12, 12, 11, 10, 9, 9][beat] - tilt / 2
        let bend = (5...13).contains(beat) ? 1 : 0
        stance(bend, bend)
        glove(3, 19 + bend)
        g.stamp(18, 21, ["0000000000", "0113111310", "0122222210", "0222222220", "0000000000"],
                [ink, 0xffdd85, 0xd69344, 0x8f4c36])
        link(11, 18, x - 1, y + 9, denim[0])
        g.stamp(x - 2, y, [
            ".....0000...", "....011110..", "...01222210.", "..0123322210",
            "..0123222210", "..0122222210", "..0122222210", "...01222210.",
            "..00011110..", ".040.0000...", "040.........", ".0.........."
        ], [ink, 0x5983a2, sky, 0xffffff, 0xc98153])
        if tilt > 0 {
            // Tilt the glass and watch a reflection pass across it.
            let reflection = min(6, 2 + rest / 2)
            g.box(x + reflection, y + 4, 1, 3, 0xffffff)
            g.box(x + reflection - 1, y + 5, 3, 1, 0xffffff)
        } else if (5...13).contains(beat) {
            g.box(x + 4, y + 5, 2, 2, 0x47789c)
            if beat == 7 || beat == 8 { g.box(x + 5, y + 4, 1, 3, cream) }
        } else {
            g.box(x + 4, y + 4, 2, 2, ink)
        }
        glove(x - 3, y + 9)
    }

    func cart(_ beat: Int, _ rest: Int) {
        let step = [0, 1, 2, 2, 1, 0, 0, 1, 0][beat % 9]
        let bump = (7...8).contains(beat) ? 1 : 0
        boot(4 - step, 23 - (beat < 9 ? min(1, step) : 0))
        boot(10 + step, 23 - (beat >= 9 ? min(1, step) : 0))
        let breath = (3...5).contains(rest) || (8...9).contains(rest) ? 1 : 0
        bib(1, 2 + breath)
        face(2 + breath, step == 2 ? 1 : 2 + breath, .running)
        g.stamp(16, 11 - bump, [
            "....00.....", "...01100...", ".00122100..", "01122322100", "00000000000"
        ], [ink, 0xf7bb75, 0xc87936, 0x875440])
        g.stamp(10, 15 - bump, [
            ".....000000000000.", "0000001111111110..", "0222022222222230..",
            "000000222222230...", "......03333330....", ".......000000.....",
            "........0..00.....", ".......0...00....."
        ], [ink, 0xa4f4da, 0x3fb99f, 0x257476])
        g.stamp(20, 20 - bump, [
            "..000..", ".01110.", "0112110", "0110110", "0111110", ".01110.", "..000.."
        ], [ink, 0x8da3b7, 0xb6d7dd])
        let rim = [(0,-2), (1,-1), (2,0), (1,1), (0,2), (-1,1), (-2,0), (-1,-1)]
        let mark = rim[beat * 8 / 9 % 8]
        g.box(23 + mark.0, 23 + mark.1 - bump, 1, 1, cream)
        link(8, 19, 12, 17 - bump, denim[0])
        glove(11, 16 - bump)
        if rest > 0 {
            // Ease one hand off the handle and catch two short breaths.
            let near = [10, 9, 7, 5, 4, 4, 4, 4, 5, 7, 9, 10][rest]
            link(6, 19, near + 1, 18 + breath, denim[0])
            glove(near, 17 + breath)
        }
    }

    func finish() {
        let top = (4...8).contains(t) ? 2 : 1
        stance()
        glove(3, 19)
        link(12, 18, 18, 16 + top, denim[0])
        g.box(17, top, 3, 21, ink)
        g.box(18, top + 1, 1, 19, 0xc07d40)
        g.stamp(17, top, [
            "00000000000", "01111111110", "01111111210", "01111112210",
            "01121122110", "01122221110", "01112211110", "01111111110",
            "03333333330", "00000000000"
        ], [ink, 0x1c9875, 0xffffff, 0x076255])
        glove(17, 14 + top)
    }
}
