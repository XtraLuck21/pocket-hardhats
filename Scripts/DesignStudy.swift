// A standalone design comparison, deliberately excluded from the Pocket Hardhats target.
// See Docs/DESIGN_STUDY.md for build instructions.
import AppKit
import ImageIO
import UniformTypeIdentifiers

private typealias RGB = UInt32

private extension UInt32 {
    var color: NSColor {
        NSColor(srgbRed: CGFloat(self >> 16) / 255, green: CGFloat((self >> 8) & 255) / 255,
                blue: CGFloat(self & 255) / 255, alpha: 1)
    }
}

private enum Style: Int, CaseIterable {
    case original, site, soft, blend
    var index: Int { rawValue }
    var name: String { ["Current", "A   Job site", "B   Playful", "C   Balanced"][index] }
    var line: String { ["Square face, blue overalls", "Short beard, safety vest", "Rosy cheeks, tiny boots", "Headlamp, two-tone vest"][index] }
    var outline: RGB { [0x272339,0x172433,0x4a2638,0x152d39][index] }
    var capWidth: Int { [16,14,18,16][index] }
}

private final class Pixels {
    let side = 28
    var cells = [RGB?](repeating: nil, count: 28 * 28)
    var palette: [Character:RGB] = [:]
    init(style: Style, role: Int) {
        let caps: [[RGB]] = [
            [0xffc835, 0xfff5ac, 0xdc7424], [0x61dcc5, 0xe1ffea, 0x178c96],
            [0xff7353, 0xffce95, 0xc43c41]]
        let cap = caps[role]
        let skin: [[RGB]] = [[0xffd292, 0xd28555], [0xe9a26f,0xb46240], [0xffddbc,0xffac85], [0xffc88e,0xd87648]]
        let face = skin[style.index]
        let overalls: [[RGB]] = [[0x4779ae,0x334579], [0x30536a,0x243e54], [0x498dca,0x4e64a8], [0x218991,0x1b5868]]
        let denim = overalls[style.index]
        palette = ["#":style.outline,"Y":cap[0],"L":cap[1],"D":cap[2],"F":face[0],"S":face[1],
                   "H":0x61362b,"R":0xff846c,"W":0xfff4d8,"O":0xf76c30,"A":0xffb35a,
                   "B":denim[0],"b":denim[1],"g":0x9bb8c2,"I":0x8ae7ef,"i":0x397b9a,
                   "T":0xc45336,"M":0x8a493c,"P":0xffb2ac,"r":0xce383c,"V":0xffdd63,
                   "X":0xffffff]
    }
    func paint(_ x: Int, _ y: Int, _ rows: [String]) {
        for (dy,row) in rows.enumerated() {
            for (dx,symbol) in row.enumerated() where symbol != "." {
                precondition((0..<side).contains(x + dx) && (0..<side).contains(y + dy), "\(row), \(dx+x) \(dy+y)")
                cells[(dy+y) * side + dx+x] = palette[symbol]!
            }
        }
    }
    func raster(_ dark: Bool = false) -> CGImage {
        let rgb: [RGB] = cells.enumerated().map { i, cell in
            guard let color = cell else { return 0 }
            let edge = i % side == 0 || i % side == side-1 || i < side || i >= side*(side-1)
            if dark && color == palette["#"] && (edge || [i-1,i+1,i-side,i+side].contains { cells[$0] == nil }) {
                return UInt32(0x72738aff).bigEndian
            }
            return (color << 8 | 255).bigEndian
        }
        let data = rgb.withUnsafeBytes { Data($0) }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: 4 * side, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: CGDataProvider(data: data as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }
    func body(_ style: Style, _ x: Int, _ y: Int, _ stride: Bool) {
        switch style {
        case .site:
            paint(x+1, y+12, [
                "...######...",
                "..#OOWbWO#..",
                ".#BOWBbBWO#.",
                "#BBOOBbBOOB#",
                "#bBWWWWWWWb#",
                "#bBOOBbBOOb#",
                ".##MMMVM##.#",
                "..#BBbbBB#..",
                "..#Bb##Bb#..",
                "..#bb##bb#.."
            ])
            paint(x+(stride ? 0 : 1),y+21,["####.","#MSM#","#####"])
            paint(x+(stride ? 8 : 7),y+21,["####.","#MSM#","#####"])
        case .soft:
            paint(x+3, y+15, [
                "..########..",
                ".#WBWWWWBW#.",
                "#WWBBBBBBWW#",
                "#WWBYBBYBWW#",
                ".#bBBBBBBb#.",
                "..#bb##bb#.."
            ])
            paint(x+4,y+20,["####.","#HHM#","#####"])
            paint(x+10,y+(stride ? 19 : 20),["####.","#HHM#","#####"])
        case .blend:
            paint(x+2, y+14, [
                "...######...",
                ".#OOWBBWOO#.",
                "#bBOWBBWOOB#",
                "#bBOOBBOOBb#",
                "#bBWWWWWWBb#",
                ".##BBBBBB##.",
                "..#bb##bb#..",
                "..#bb##bb#.."
            ])
            paint(x+(stride ? 2 : 3),y+21,["####.","#MMH#","#####"])
            paint(x+(stride ? 10 : 9),y+(stride ? 20 : 21),["####.","#MMH#","#####"])
        case .original: break
        }
    }
    func head(_ style: Style, _ x: Int, _ y: Int) {
        switch style {
        case .site:
            paint(x, y, [
                ".....####.....",
                "...##YLYD##...",
                "..#LLYLYDYY#..",
                ".#LYYYLYDYYD#.",
                ".#YDDDDDDDDD#.",
                "#YYYYYYYYYYYY#",
                ".############.",
                ".#HHSSSSSSSS#.",
                ".#HHF##FF##F#.",
                ".#SFHF#FFF#F#.",
                ".#SFHFFFFFFS#.",
                "..#HHSHHHHHH#.",
                "...#HHHFFHH#..",
                "....#######..."
            ])
        case .soft:
            paint(x,y,[
                "......######......",
                "....##LLLLYY##....",
                "...#LLYYYYYYYY#...",
                "..#LLYYYYYYYYYD#..",
                "..#LYYYYYYYYYDD#..",
                ".#YYDDDDDDDDDDD#..",
                "#YYYYYYYYYYYYYYYY#",
                ".################.",
                "..#HSFFFFFFFFSF#..",
                ".#SHFFFFFFFFFFFF#.",
                ".#FFFX#FFFFFFX#F#.",
                ".#FFF##FFFFFF##F#.",
                ".#FFF##FFFFFF##F#.",
                "..#RRRFF#FF#FFRR#.",
                "..#SFFFFF##FFFF#..",
                "...##SFFFFFFS##...",
                ".....########....."
            ])
        case .blend:
            paint(x,y,[
                ".....#####......",
                "...##LLYYD##....",
                "..#LLYYLYYYD#...",
                ".#LLYY####YYD#..",
                ".#YYYY#XX#YYD#..",
                ".#DDDD#VI#DDD#..",
                "#YYYYY####YYYYY#",
                ".##############.",
                "..#HHSSSSSSSS#..",
                "..#HHFFFFFFFF#..",
                ".#SFHFF#FFF#F#..",
                ".#SFFFF#FFF#F#..",
                "..#FFRRFFFFFF#..",
                "...#FFFFF##F#...",
                "....#SSSSSS#....",
                ".....######....."
            ])
        case .original: break
        }
    }
    func hand(_ x: Int, _ y: Int) {
        paint(x,y,[".##.","#WW#","#AA#",".##."])
    }
    // Redraw tiny icons at their real grid. Reducing the 28 px portraits loses eye and helmet details.
    func miniature(_ style: Style) {
        switch style {
        case .site:
            paint(3,3,[
                "...####...",
                "..#YLYD#..",
                ".#YYLYYD#.",
                "#YYYYYYYY#",
                ".########.",
                ".#HFFFFF#.",
                ".#HF#F#F#.",
                ".#HHFFFH#.",
                "..#HHHH#..",
                "..#OWBO#..",
                ".#BOWBOB#."
            ])
        case .soft:
            paint(2,3,[
                "....####....",
                "..##LLYY##..",
                ".#LYYYYYYD#.",
                "#YYYYYYYYYY#",
                ".##########.",
                ".#FFFFFFFF#.",
                ".#FF#FFF#F#.",
                ".#RRFFFFRR#.",
                "..#FF##FF#..",
                "...######...",
                "..#WBWWBW#.."
            ])
        case .blend:
            paint(3,3,[
                "...####...",
                "..#YLLY#..",
                ".#YY##YY#.",
                "#YYY#X#YY#",
                ".########.",
                ".#HFFFFF#.",
                ".#FF#F#F#.",
                ".#FRFFFF#.",
                "..#FFFFF#.",
                "...#####..",
                "..#OWBWO#."
            ])
        case .original: break
        }
    }
    func portrait(_ style: Style) {
        let x = (side - style.capWidth) / 2
        let y = style == .soft ? 3 : 2
        body(style,x,y,false)
        head(style,x,y)
        let left = [0,8,7,7][style.index]
        let baseline = style == .soft ? 20 : 18
        hand(left,baseline)
        hand(side-left-4,baseline)
    }
    func pose(_ style: Style, _ role: Int) {
        let x = [0,3,1,2][style.index]
        let y = style == .soft ? 3 : 2
        body(style,x,y,role == 0)
        head(style,x,y)
        let arm = style == .soft ? 20 : 18
        switch role {
        case 0:
            for (bx,by) in [(13,16),(15,20)] {
                paint(bx,by,["###########","#WAAAAAAAT#","#TTTTTTTTM#","#TMMMMMMMM#","###########"])
            }
            paint(7,arm,["#######","#BBBBB#","#bbbbb#","#######"])
            hand(12,arm)
            hand(21,22)
        case 1:
            hand(4,arm)
            paint(11,18,["######","#BBBB#","#bbbb#","######"])
            paint(14,10,[
                ".....#####..",
                "....#iiiii#.",
                "...#iIIIIi#.",
                "..#iIXXIIIi#",
                "..#iIXIIIIi#",
                "..#iIIIIIIi#",
                "..#iIIIIIgi#",
                "...#iIIIgi#.",
                "..###iiii#..",
                ".#M#.####...",
                "#M#.........",
                ".#.........."
            ])
            hand(12,19)
        default:
            hand(4,arm)
            paint(13,16,["......####",".....#BBb#","######BB#.","#BBBBBb#..","#bbbbbb#..","#######..."])
            paint(18,1,[
                ".#######.",
                "#WWWWWWW#",
                "#WWWrrWW#",
                "#WWWrrWW#",
                "#WWWrrWW#",
                "#WWWrrWW#",
                "#WWWWWWW#",
                "#WWWrrWW#",
                "#AAAAAAA#",
                ".#######.",
                "...#M#...",
                "...#M#...",
                "...#M#...",
                "...#M#...",
                "...#M#...",
                "...#M#...",
                "...###..."
            ])
            hand(20,14)
        }
    }
}

private final class Board {
    let width: Int, height: Int
    let c: CGContext
    init(_ width: Int, _ height: Int) {
        self.width = width
        self.height = height
        c = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .none
    }
    var image: CGImage { c.makeImage()! }
    func rect(_ x: Int,_ y: Int,_ w: Int,_ h: Int) -> CGRect {
        CGRect(x: x, y: height - y - h, width: w, height: h)
    }
    func fill(_ x: Int,_ y: Int,_ w: Int,_ h: Int,_ color: RGB) {
        c.setFillColor(color.color.cgColor)
        c.fill(rect(x,y,w,h))
    }
    func draw(_ image: CGImage, _ x: Int, _ y: Int, _ size: Int) {
        c.draw(image, in: rect(x-size/2, y-size/2, size, size))
    }
    func label(_ text: String, _ x: Int, _ y: Int, _ size: CGFloat, _ rgb: RGB,
               _ weight: NSFont.Weight = .regular, centered: Bool = true) {
        let label = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: rgb.color
        ])
        let line = CTLineCreateWithAttributedString(label)
        let length = Int(CTLineGetTypographicBounds(line, nil, nil, nil))
        c.textPosition = CGPoint(x: x - (centered ? length/2 : 0), y: height - y)
        CTLineDraw(line, c)
    }
    static func save(_ image: CGImage, _ name: String) {
        let url = URL(fileURLWithPath: "Docs/Previews/design-study" + name + ".png")
        let target = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(target, image, nil)
        precondition(CGImageDestinationFinalize(target))
        print(url.path)
    }
}

@main private enum Study {
    static let ink: RGB = 0x20323e, muted: RGB = 0x546771, paper: RGB = 0xf8f8f4
    static let roles: [Activity] = [.implementing,.testing,.waiting]
    static func worker(_ style: Style, _ role: Int, dark: Bool = false) -> CGImage {
        if style == .original {
            return CrewArt.workerImage(activity: roles[role], seed: [0,2,1][role], frame: 0, dark: dark)
        }
        let p = Pixels(style: style, role: role)
        p.pose(style, role)
        return p.raster(dark)
    }
    static func icon(_ style: Style, _ size: Int) -> CGImage {
        if style == .original {
            let file = size == 64 ? "icon_32x32@2x.png" : "icon_\(size)x\(size).png"
            let path = CommandLine.arguments[1] + "/" + file
            let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL,nil)!
            return CGImageSourceCreateImageAtIndex(source,0,nil)!
        }
        let b = Board(size,size)
        let c = b.c
        let s = CGFloat(size) / 256
        c.scaleBy(x:s,y:s)
        let shape = CGPath(roundedRect: CGRect(x:25,y:25,width:206,height:206),cornerWidth:48,cornerHeight:48,transform:nil)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-CGFloat(size)/64),blur:CGFloat(size)/40)
        c.setFillColor(CGColor(gray:1,alpha:1))
        c.addPath(shape)
        c.fillPath()
        c.restoreGState()
        c.addPath(shape)
        c.clip()
        let top: RGB = [0,0x83bed7,0xff998c,0x43bbc0][style.index]
        let base: RGB = [0,0xffdfa7,0xffe7b9,0xc0ece1][style.index]
        let colors = [top.color.cgColor,base.color.cgColor] as CFArray
        let gradient = CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB),colors:colors,locations:[0,1])!
        c.drawLinearGradient(gradient,start:CGPoint(x:0,y:231),end:CGPoint(x:0,y:42),options:[.drawsAfterEndLocation])
        func paint(_ x: Int,_ y: Int,_ w: Int,_ h: Int, _ col: RGB) {
            c.setFillColor(col.color.cgColor)
            c.fill(CGRect(x:x,y:256-y-h,width:w,height:h))
        }
        if size > 32 {
            switch style {
            case .site:
                for (x,y,w) in [(20,156,28),(44,116,18),(56,135,22),(194,123,16),(210,98,28)] {
                    paint(x,y,w,160,0x567481)
                }
                paint(39,74,5,83,0x34526a)
                paint(32,72,51,6,0x34526a)
                paint(60,78,2,14,0x34526a)
                paint(58,91,6,6,0x34526a)
            case .soft:
                for (x,y) in [(44,77),(205,58)] {
                    paint(x-3,y-12,6,24,0xfff5c3)
                    paint(x-10,y-3,20,6,0xfff5c3)
                }
            case .blend:
                paint(24,103,64,12,0xe4f6e9)
                paint(37,92,23,11,0xe4f6e9)
                paint(179,81,61,12,0xe4f6e9)
                paint(195,69,22,12,0xe4f6e9)
            case .original: break
            }
        }
        let p = Pixels(style: style, role: 0)
        if size == 16 {
            p.miniature(style)
            c.draw(p.raster(), in: CGRect(x:0,y:256-448,width:448,height:448))
        } else {
            p.body(style,0,0,false)
            p.head(style,0,0)
            let scale = [0,11,10,10][style.index]
            let w = scale * 28
            c.draw(p.raster(),in: CGRect(x:128 - scale * style.capWidth / 2, y: 256-43-w, width:w, height:w))
        }
        c.setStrokeColor(CGColor(gray:1,alpha:0.55))
        c.setLineWidth(3)
        c.addPath(shape)
        c.strokePath()
        return b.image
    }
    static func main() {
        let detail = Board(1280, 760)
        detail.fill(0,0,1280,760,paper)
        detail.fill(0,436,1280,324,0x262931)
        detail.label("Silhouettes and small icons",48,66,36,ink,.bold,centered:false)
        detail.label("28 × 28 workers at 7×",1084,64,21,muted,.medium)
        detail.label("16 × 16 app icons at 10×",640,489,23,0xdfe5e9,.medium)
        let b = Board(1536, 1088)
        b.fill(0,0,b.width,b.height,paper)
        b.label("App icons and pixel workers",56,69,39,ink,.bold,centered:false)
        b.label("Current design and three proposals",1284,66,23,muted,.medium)
        b.fill(56,102,1424,2,0xd7dcd9)
        b.fill(0,882,b.width,206,0x262931)
        let width = 360
        for style in Style.allCases {
            let x = 228 + style.index * width
            let key = ["current","a","b","c"][style.index]
            let hero = icon(style,256)
            Board.save(hero, "-\(key)-icon")
            let subject = Pixels(style: style, role: 0)
            subject.portrait(style)
            let workerImage = style == .original ? CrewArt.workerImage(activity: .unknown, seed: 0, frame: 0) : subject.raster()
            Board.save(workerImage, "-\(key)-worker")
            let axis = 160 + style.index * 320
            detail.label(style.name, axis, 145, 25, ink, .semibold)
            detail.draw(workerImage, axis, 286, 196)
            detail.draw(icon(style,16), axis, 611, 160)
            detail.draw(icon(style,16), axis, 716, 16)
            if style != .original {
                b.fill(x-180,136,1,716,0xd7dcd9)
            }
            b.label(style.name,x,167,29,style == .original ? muted : ink,.bold)
            b.draw(hero,x,316,256)
            b.label(style.line,x,473,22,muted,.medium)
            b.fill(x-145,513,290,1,0xd7dcd9)
            for (i,size) in [64,32,16].enumerated() {
                let mid = x + (i-1)*96
                let art = icon(style, size)
                b.draw(art,mid,583,size)
                b.label("\(size) px",mid,650,18,muted,.medium)
            }
            b.fill(x-145,687,290,1,0xd7dcd9)
            for role in 0..<3 {
                let mid = x + (role-1)*103
                b.draw(worker(style,role),mid,767,84)
                b.label(["Carry","Inspect","Signal"][role],mid,848,19,ink,.semibold)
                b.draw(worker(style,role,dark:true),mid,987,56)
            }
        }
        b.label("Dark background   /   56 px at actual size",768,931,21,0xdfe5e9,.medium)
        Board.save(b.image,"")
        Board.save(detail.image,"-detail")
    }
}
