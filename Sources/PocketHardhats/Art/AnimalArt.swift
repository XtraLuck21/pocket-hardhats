import CoreGraphics
import Foundation

extension CrewArt {
    static func characterImage(activity: Activity, seed: Int, frame: Int, dark: Bool,
                               occupation: Occupation? = nil, ready: Bool = false, animal: AnimalLook?) -> CGImage {
        guard let animal else {
            return workerImage(activity: activity, seed: seed, frame: frame, dark: dark,
                               occupation: occupation, ready: ready)
        }
        let pose = AnimalPose(activity: activity, occupation: occupation, ready: ready)
        let phase = Int(frame.magnitude % UInt(pose.period))
        let key = "\(animal.animal.rawValue):\(animal.helmet.rawValue):\(pose):\(phase):\(dark)" as NSString
        if let image = animalCache.object(forKey: key) { return image }
        let image = AnimalPainter(animal, pose, phase).draw(dark: dark)
        animalCache.setObject(image, forKey: key)
        return image
    }

    private static let animalCache: NSCache<NSString, CGImage> = {
        let cache = NSCache<NSString, CGImage>()
        cache.countLimit = 384
        return cache
    }()
}

private enum AnimalPose: Equatable {
    case work(Occupation), flag, question, asleep, confused, standing

    init(activity: Activity, occupation: Occupation?, ready: Bool) {
        if activity == .waiting { self = .question }
        else if ready { self = .flag }
        else if activity.working, let occupation { self = .work(occupation) }
        else if activity == .idle { self = .asleep }
        else if activity == .error { self = .confused }
        else { self = .standing }
    }

    var period: Int {
        switch self {
        case .work: 48
        case .standing, .asleep: 1
        default: 24
        }
    }
}

private extension AnimalHelmet {
    var palette: (UInt32, UInt32, UInt32) {
        switch self {
        case .amber: (0xffda7a, 0xde9c45, 0xffefad)
        case .coral: (0xf7ab93, 0xce715c, 0xffd5b8)
        case .sage: (0xbad7a4, 0x7fa171, 0xe6f3c9)
        case .lilac: (0xc9addb, 0x946cb0, 0xf3d9f4)
        case .sky: (0xa1c5e4, 0x668ab4, 0xd7eaff)
        case .rose: (0xf4b4c6, 0xcf7794, 0xffe2ed)
        case .periwinkle: (0xb2b9e3, 0x7984b8, 0xdbe3fc)
        case .ivory: (0xffefc8, 0xd2b584, 0xfffcf4)
        }
    }
}

/// Draw in source pixels. The head and helmet stay attached to the animal, while
/// each trade positions its own feet, paws and props relative to the body.
private final class AnimalPainter {
    typealias Color = UInt32
    private let grid = Grid(28)
    private let animal: Animal
    private let helmet: AnimalHelmet
    private let pose: AnimalPose
    private let f: Int
    private let fur: Color
    private let shade: Color
    private let ink: Color = 0x603d2d, eye: Color = 0x4b2a22, blush: Color = 0xf0957b
    private let cream: Color = 0xffefd9, white: Color = 0xfff6e7, ochre: Color = 0xc88249
    private let honey: Color = 0xf5b960
    private var outlining = false
    private var layerPixels: [(Int, Int, Color)] = []

    init(_ look: AnimalLook, _ pose: AnimalPose, _ frame: Int) {
        animal = look.animal
        helmet = look.helmet
        self.pose = pose
        f = frame
        switch animal {
        case .rabbit: (fur, shade) = (white, 0xf6d9bd)
        case .cat: (fur, shade) = (0xffbc70, 0xe68c46)
        case .dog: (fur, shade) = (cream, 0xe7bf91)
        case .bear: (fur, shade) = (0xc88662, 0xa66248)
        case .penguin: (fur, shade) = (0x99a4c2, 0x7584a9)
        case .hamster: (fur, shade) = (0xf9deb1, 0xe5ae73)
        }
    }

    private func at(_ values: [Int]) -> Int { values[f % values.count] }

    private func dot(_ x: Int, _ y: Int, _ color: Color) {
        guard (0..<28).contains(x), (0..<28).contains(y) else { return }
        if outlining { layerPixels.append((x, y, color)) }
        else { grid.box(x, y, 1, 1, color) }
    }

    private func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Color) {
        for j in 0..<h {
            for i in 0..<w { dot(x + i, y + j, color) }
        }
    }

    private func rows(_ x: Int, _ y: Int, _ radii: [Int], _ color: Color) {
        for (i, r) in radii.enumerated() { box(x - r, y + i, 2 * r + 1, 1, color) }
    }

    private func line(_ x: Int, _ y: Int, _ endX: Int, _ endY: Int, _ color: Color, _ width: Int = 1) {
        let length = max(1, abs(endX - x), abs(endY - y))
        for i in 0...length {
            let px = (x * length + (endX - x) * i + length / 2) / length
            let py = (y * length + (endY - y) * i + length / 2) / length
            box(px, py, width, width, color)
        }
    }

    // Outline the union of a part's shapes so that adjoining pixels share a contour.
    private func layer(_ paint: () -> Void) {
        outlining = true
        paint()
        outlining = false
        for (x, y, _) in layerPixels {
            dot(x - 1, y, ink); dot(x + 1, y, ink)
            dot(x, y - 1, ink); dot(x, y + 1, ink)
        }
        for (x, y, color) in layerPixels { dot(x, y, color) }
        layerPixels.removeAll(keepingCapacity: true)
    }

    private func arm(_ x: Int, _ y: Int, _ a: Int, _ b: Int, tip: Color? = nil) {
        layer {
            line(x, y, a, b, fur, 2)
            box(a, b, 2, 2, tip ?? fur)
        }
    }

    private func foot(_ x: Int, _ y: Int) {
        layer {
            box(x - 1, y, 3, 2, animal == .penguin ? honey : fur)
            dot(x + 1, y, cream)
        }
    }

    private func sparkle(_ x: Int, _ y: Int, _ phase: Int) {
        if phase == 1 { rows(x, y - 1, [0, 1, 0], honey) }
        else if phase == 0 || phase == 2 { dot(x, y, honey) }
    }

    private func hat(_ x: Int, _ y: Int) {
        let (cap, low, high) = helmet.palette
        layer {
            rows(x, y, [1, 4, 5, 6, 6, 7], cap)
            box(x - 7, y + 5, 15, 1, low); box(x - 5, y + 4, 12, 1, high)
            box(x - 1, y, 1, 4, low); box(x + 1, y, 1, 3, high)
            box(x - 4, y + 2, 2, 1, high); dot(x - 5, y + 3, high)
            dot(x - 6, y + 4, low); dot(x + 6, y + 4, low)
        }
    }

    private func ears(_ x: Int, _ y: Int) {
        switch animal {
        case .rabbit:
            let flick = (15...17).contains(f % 24) ? 1 : 0
            layer {
                let earTop = max(1, y - 4 + flick)
                rows(x - 4, earTop, [0, 1, 1, 1, 1, 1, 1], white)
                box(x - 4, earTop + 1, 1, 4, 0xf9ad99)
                let h = max(1, y - 2 - flick)
                box(x + 2, h + 1, 2, 3, white); box(x + 3, h, 4, 2, white)
                box(x + 5, h + 1, 3, 2, white); box(x + 6, h + 2, 2, 2, white)
                box(x + 3, h + 1, 3, 1, 0xf9ad99)
            }
        case .cat:
            for s in [-1, 1] {
                let a = x + s * 7, b = y - 1 + (s < 0 && f % 24 == 18 ? 1 : 0)
                layer {
                    dot(a, b, fur); box(a - (s > 0 ? 1 : 0), b + 1, 2, 5, fur)
                    box(a - (s > 0 ? 2 : 0), b + 2, 3, 4, fur)
                    box(a, b + 2, 1, 2, 0xf18b6c)
                }
            }
        case .bear, .hamster:
            for s in [-1, 1] {
                let a = x + s * 7, b = y - 1 - (animal == .hamster && f % 24 == 10 ? 1 : 0)
                layer {
                    rows(a, b, [1, 2, 2, 2, 2, 1], fur)
                    rows(a, b + 1, [0, 1, 0], animal == .bear ? 0xffe2b8 : 0xf6a48a)
                }
            }
        case .dog, .penguin: break
        }
    }

    private func head(_ x: Int, _ y: Int) {
        ears(x, y)
        layer {
            let widths = animal == .hamster ? [4, 5, 6, 7, 7, 7, 7, 6, 5, 3] : [5, 6, 7, 7, 7, 7, 7, 6, 5, 3]
            rows(x, y + 4, widths, fur)
            box(x - 3, y + 13, 7, 1, shade)
            switch animal {
            case .rabbit: box(x - 3, y + 13, 7, 1, cream)
            case .cat:
                rows(x + 1, y + 8, [1, 2, 4, 5, 4, 2], cream)
                for j in [0, 2] {
                    box(x - 7 + j / 2, y + 7 + j, 3, 1, 0xd57941)
                    box(x + 5, y + 7 + j, 3 - j / 2, 1, 0xd57941)
                }
                box(x - 2, y + 6, 1, 2, shade); box(x + 1, y + 6, 1, 2, shade)
                dot(x + 3, y + 6, shade)
            case .dog:
                rows(x - 2, y + 6, [1, 2, 2, 2, 1], 0xefb584)
                box(x - 2, y + 13, 6, 1, cream)
            case .bear: rows(x + 1, y + 7, [1, 2, 3, 3, 2, 1], 0xffe2b8)
            case .penguin:
                for dx in [-2, 3] { rows(x + dx, y + 6, [1, 2, 3, 3, 3, 3, 2], white) }
                rows(x, y + 9, [5, 5, 5, 4, 3], white)
            case .hamster: rows(x, y + 8, [1, 3, 6, 6, 5, 3], white)
            }
        }
        if animal == .dog {
            let wag = at([0, 0, 1, 0, 0, -1, 0, 0])
            for s in [-1, 1] {
                let a = x + s * 8, b = y + 6 + s * wag
                layer {
                    line(x + s * 6, y + 5, a, b + 2, 0xb97853, 2)
                    rows(a, b + 1, [0, 1, 2, 2, 2, 1], 0xb97853)
                    box(a - 1, b + 6, 3, 1, 0x985339); dot(a, b + 1, 0xdf9a66)
                }
            }
        }
        hat(x, animal == .rabbit ? y : y - 1)
        expression(x, y)
    }

    private func expression(_ x: Int, _ y: Int) {
        let blinkFrame: Int
        switch animal {
        case .rabbit: blinkFrame = 12
        case .cat: blinkFrame = 7
        case .dog: blinkFrame = 2
        case .bear: blinkFrame = 21
        case .penguin: blinkFrame = 16
        case .hamster: blinkFrame = 11
        }
        let blink = pose == .asleep || f % 24 == blinkFrame
            || (animal == .rabbit && (3...4).contains(f % 24))
        let cx = x + ([Animal.cat, .bear, .penguin].contains(animal) ? 1 : 0)
        let cy = y + (animal == .rabbit ? 8 : 7)
        let left = cx - 3, right = cx + (animal == .bear ? 4 : 3)
        for a in [left, right] {
            if pose == .confused {
                line(a - 1, cy, a + 1, cy + 2, eye); line(a - 1, cy + 2, a + 1, cy, eye)
            } else if blink {
                box(a, cy + 1, 2, 1, eye)
                if animal == .rabbit && pose != .asleep { dot(a, cy, eye) }
            } else { box(a, cy, 1, 2, eye) }
        }
        box(left - 2, cy + 2, 2, 1, blush); box(right + 1, cy + 2, 2, 1, blush)
        if animal == .cat {
            box(x - 8, cy + 3, 3, 1, 0xa46440); box(x + 6, cy + 3, 3, 1, 0xa46440)
        }
        if pose == .confused { box(cx, cy + 3, 2, 1, eye); return }
        switch animal {
        case .penguin:
            box(cx - 1, cy + 2, 3, 1, 0xea8b40); dot(cx, cy + 3, 0xc46431)
        case .cat, .dog, .hamster:
            if animal == .dog {
                box(cx, cy + 3, 2, 2, 0xe88b75); dot(cx + 1, cy + 4, 0xb44f42)
                dot(cx, cy + 1, eye)
            }
            if animal == .hamster {
                dot(cx, cy + 4, 0xffffff); dot(cx + 1, cy + 4, 0xbb825a)
            }
            for dx in -2...2 { dot(cx + dx, cy + 2 + abs(dx) % 2, eye) }
        case .rabbit, .bear:
            if animal == .bear { box(cx, cy + 1, 2, 1, eye) }
            let mouth = cy + (animal == .bear ? 3 : 2)
            dot(cx - 1, mouth, eye); box(cx, mouth + 1, 2, 1, eye); dot(cx + 2, mouth, eye)
        }
    }

    private func base(_ x: Int, _ y: Int, _ torso: Int, feet: Int = 23, step: Int = 0) {
        let center = min(max(x, animal == .dog ? 11 : 10), animal == .dog ? 16 : 17)
        let top = max(y, animal == .rabbit ? 4 : 2)
        if animal == .cat && center <= 13 {
            let n = at([0, 0, 1, 1, 1, 0, 0, 0])
            layer {
                line(min(center - 4, 7), 22, 2, 21 - n, fur, 2); line(2, 21 - n, 2, 17 - n, fur, 2)
                box(2, 19 - n, 2, 1, ochre); box(4, 21, 1, 2, ochre)
                box(1, 16 - n, 3, 2, fur); box(1, 17 - n, 1, 2, cream)
            }
        } else if animal == .dog && center <= 13 {
            let a = at([0, 0, 1, 2, 2, 1])
            layer {
                line(center - 5, 22, 2, 21 - a, 0xd89555, 2)
                line(2, 21 - a, 1 + a, 17 - a, cream, 2)
            }
        } else if animal == .rabbit {
            layer { rows(center - 6, torso + 4, [1, 2, 1], cream) }
        }
        foot(center - 3 + step, feet - max(0, step))
        foot(center + 3 - step, feet + min(0, step))
        layer {
            rows(center, torso, [3, 4, 4, 5, 5, 5, 5, 4, 3], fur)
            if animal == .cat || animal == .penguin || animal == .hamster {
                rows(center, torso + 1, [2, 3, 3, 4, 4, 4, 3, 2], white)
            }
        }
        head(center, top)
    }

    func draw(dark: Bool) -> CGImage {
        switch pose {
        case .flag, .question: sign()
        case .work(.digger): dig()
        case .work(.bricklayer): carryBricks()
        case .work(.carpenter): hammer()
        case .work(.inspector): inspect()
        case .work(.drafter): drawPlans()
        case .work(.hauler): haul()
        case .standing, .asleep, .confused: rest()
        }
        if dark { grid.liftEdges(ink, to: 0xb59583) }
        return grid.image
    }

    private func sign() {
        let t = f % 24, hop = (3...5).contains(t) ? 1 : 0
        let wave = at([0, 0, 1, 2, 2, 2, 1, 0, 0, 0, 0, 0])
        let x = animal == .dog ? 11 : 10
        base(x, (animal == .rabbit ? 6 : 4) - hop, 17 - hop, feet: 24 - hop)
        arm(x - 4, 20 - hop, 4 - wave, 20 - wave * 2 - hop)
        let a = 19 + hop, b = 7 - wave - hop
        layer {
            box(a, b, 1, 16 + wave, honey)
            if pose == .question {
                box(a, b, 7, 8, 0xffdb72)
                box(a + 3, b + 1, 2, 4, ink); box(a + 3, b + 6, 2, 1, ink)
            } else {
                box(a, b, 7, 7, 0x5ec59a); box(a, b + 6, 7, 1, 0x27896c)
                for d in [0, 1] {
                    line(a + 1, b + 2 + d, a + 3, b + 4 + d, white)
                    line(a + 3, b + 4 + d, a + 6, b + 1 + d, white)
                }
            }
        }
        arm(15, 20 - hop, a - 1, 19 - wave - hop)
        sparkle(23, 2, (t + 21) % 24); sparkle(2, 11, (t + 18) % 24); sparkle(24, 16, t)
    }

    private func dig() {
        let lean = at([0, 0, 1, 1, 2, 2, 2, 1, 0, 0, 0, 0])
        base(11 + lean / 2, 2 + lean, 14 + lean / 2)
        let h = at([18, 18, 19, 21, 23, 23, 23, 21, 19, 17, 17, 18])
        let a = at([22, 22, 22, 22, 22, 22, 21, 21, 22, 23, 23, 22])
        for j in 0..<5 { box(19 + j, 26, 2, j % 2 + 1, j % 2 == 1 ? ochre : 0xd99859) }
        layer {
            let grip = 16 + lean + (animal == .rabbit ? 1 : 0)
            line(13, grip, a + 1, h + 1, 0xb6713e, 2); box(12, grip, 3, 2, honey)
            box(a - 1, h, 4, 3, 0x95a9bd); box(a, h + 3, 2, 1, 0x77849d); box(a, h, 3, 1, 0xcad9df)
        }
        arm(9, 18 + lean, 13, 17 + lean, tip: cream)
        arm(16, 18 + lean, 18, (h + 18 + lean) / 2, tip: cream)
        let u = f % 12
        if (6...10).contains(u) {
            box(a + 1, h - 1, 2, 2, ochre); dot(a, h, 0xdd9854)
            box(24 + (u - 6) / 2, [22, 19, 16, 14, 15][u - 6], 2, 2, ochre)
        } else if u == 11 || u < 2 { dot(26, 17 + ((u + 1) % 12) * 3, ochre) }
    }

    private func carryBricks() {
        let bob = at([0, 0, 1, 0]), step = at([0, 1, 2, 1, 0, -1, -2, -1])
        let b = 15 + bob
        base(12, 2 + bob, b, feet: 24, step: step)
        for j in [1, 0] {
            let a = 16 + j, d = b + 4 * j
            layer {
                box(a, d, 9, 3, 0xdf7e5a); box(a + 1, d, 8, 1, 0xffb080)
                box(a + 7, d, 2, 3, 0xb96143)
                for i in 0..<3 { dot(a + 1 + i * 2, d, 0xa45039) }
            }
        }
        arm(9, b + 4, 15, b + 5, tip: cream); arm(24, b + 4, 23, b + 5, tip: cream)
        if f % 4 < 2 { box(4 - f % 4, 25 - f % 4, 2, 1, 0xeec59d) }
    }

    private func hammer() {
        let h = at([12, 11, 10, 10, 11, 14, 19, 20, 20, 18, 16, 14])
        let drop = h >= 18 ? 1 : 0, x = 16 - drop
        base(x, 2 + 2 * drop, 15 + drop)
        arm(x + 4, 18 + drop, x + 6, 20 + drop)
        layer {
            box(1, 24, 8, 3, ochre); box(1, 24, 8, 1, 0xf9c880)
            box(3, 25, 1, 2, 0xa66039); dot(6, 25, 0xa66039)
            box(4, 22 + drop, 1, 2 - drop, 0xacb8bd); box(3, 22 + drop, 3, 1, 0x80909d)
        }
        layer {
            line(12, 19 + drop, 4, h, 0xd28e58, 2)
            if h < 16 {
                line(2, h + 1, 5, h - 2, 0xb66c43, 3)
                line(2, h + 1, 4, h + 3, 0xf0b16c); line(5, h - 2, 7, h, 0xffcf89)
            } else {
                box(2, h - 2, 5, 5, 0xb5663d); box(2, h - 2, 5, 1, 0xffce87)
                box(2, h + 2, 5, 1, 0xefab61); box(3, h - 1, 1, 3, 0xe5955c)
            }
        }
        arm(13, 18 + drop, 9, (20 + drop + h) / 2)
        if f % 12 == 7 || f % 12 == 8 {
            line(1, 16, 0, 15, honey); line(7, 16, 8, 15, honey); dot(0, 21, honey)
        }
        sparkle(8, 12, (f + 4) % 12)
    }

    private func inspect() {
        let n = at([0, 0, 1, 1, 2, 2, 2, 2, 2, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0])
        let x = 10 + (n + 1) / 2
        base(x, 2 + (n + 1) / 2, 15); arm(x - 5, 17, 2, 20 - n, tip: shade)
        let a = at([16, 16, 16, 17, 18, 19, 20, 21, 22, 22, 22, 22, 21, 20, 19, 19, 19, 20, 20, 19, 18, 17, 16, 16])
        let b = at([11, 11, 11, 12, 13, 14, 15, 16, 16, 16, 15, 14, 13, 13, 13, 13, 14, 15, 15, 15, 14, 13, 12, 11])
        layer {
            line(14, 21, a, b + 2, 0xa9724f, 2)
            rows(a, b - 4, [1, 2, 3, 4, 4, 4, 3, 2, 1], honey)
            rows(a, b - 3, [1, 2, 3, 3, 3, 2, 1], ink)
            rows(a, b - 2, [1, 2, 2, 2, 1], 0xb9e4ee)
            box(a - 1, b - 1, 2, 1, white); dot(a - 2, b, white); dot(a + 1, b + 1, 0x6db4c6)
            if a <= 17 && b <= 12 { box(a - 1, b, 2, 2, eye); dot(a - 1, b, white) }
        }
        arm(13, 20, 15 + (n + 1) / 2, 19, tip: shade)
        sparkle(24, 9, (f + 17) % 24); sparkle(21, 6, f % 24)
    }

    private func drawPlans() {
        let nod = at([0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0])
        base(12, 5 + nod, 17, feet: 24)
        let h = 19 - nod
        layer {
            box(11, h, 12, 6, 0xe2f3f7); box(11, h, 1, 6, 0x8ba7c5); box(22, h, 1, 6, 0x8ba7c5)
            box(14, h + 1, 4, 1, 0x7aa1ca); box(14, h + 2, 1, 2, 0x7aa1ca)
            box(17, h + 2, 3, 1, 0x7aa1ca); box(16, h + 4, 4, 1, 0x7aa1ca); dot(20, h + 3, 0x7aa1ca)
        }
        let p = at([0, 1, 2, 1, 0, 1, 2, 2, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 1, 1, 0, 0])
        layer {
            line(5 + p, h - 1, 12 + p, h + 2, honey); dot(5 + p, h - 1, 0xe88b75)
            dot(12 + p, h + 2, ink)
        }
        arm(6, 21, 9 + p, h); arm(22, h + 3, 21, h + 2)
        sparkle(23, 13, (f + 13) % 24)
    }

    private func haul() {
        let bob = at([0, 0, 1, 0]), step = at([0, 1, 2, 1, 0, -1, -2, -1])
        base(11, 3 + bob, 15 + bob, feet: 24, step: step)
        // The parcel settles a beat after the feet, then shifts up for a firmer grip.
        let y = 16 + at([0, 0, 0, 1, 0, 0, 0, 1, 0, -1, -1, 0, 0, 0, 0, 1])
        layer {
            box(16, y, 10, 8, 0xd59c63)
            box(16, y, 10, 1, 0xffcd86)
            box(20, y, 2, 4, 0xffe5ae)
            box(22, y + 5, 3, 2, cream)
        }
        arm(9, y + 4, 16, y + 6); arm(24, y + 4, 24, y + 6)
    }

    private func rest() {
        let asleep = pose == .asleep
        let lift = pose == .confused && f % 12 < 5 ? 1 : 0
        base(12, asleep ? 5 : 3 + lift, asleep ? 17 : 15, feet: 24)
        arm(8, 18 + lift, 6, 21); arm(15, 18 + lift, 17, pose == .confused ? 15 + lift : 21)
        if asleep {
            layer {
                box(16, 20, 6, 4, cream); box(22, 21, 2, 2, cream)
                box(17, 20, 4, 1, 0x865639)
            }
            box(19, 16, 1, 2, 0xb6acac); box(20, 14, 1, 2, 0xb6acac)
        } else if pose == .confused {
            layer {
                box(21, 4 + lift, 5, 1, honey); box(25, 5 + lift, 1, 2, honey)
                box(23, 7 + lift, 2, 1, honey); dot(23, 8 + lift, honey); dot(23, 10 + lift, honey)
            }
        }
    }
}
