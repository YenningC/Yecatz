// Native, deterministic additions to Yecatz's existing pixel clothing system.
// Run from the repository root. Regenerates the clothing layers from the base sprites.
import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
// These yarn colours share a cut. From dark to light: bound edge, deep fold,
// wool, lit ridge and the narrow woven stripe at the hem.
let scarfYarns = [
    "scarf-charcoal": ("2c2b33", "42434d", "5a6069", "767e85", "bdbab0"),
    "scarf-wine":     ("44272e", "683644", "8e4853", "ae6169", "d2ad95"),
    "scarf-cream":    ("77614f", "a3886e", "cdaf8f", "e5d0af", "947761")
]
let coatColors = ["dropout-polo": (233, 144, 165), "parade-jacket": (223, 211, 185), "silver-racer": (174, 187, 200), "tyler-jacket": (148, 54, 51)]
let newCoats = ["opera-cape"] + coatColors.keys.sorted()
let variants = ["double-breasted", "waistcoat", "bow-ivory"] + newCoats + scarfYarns.keys.sorted()
let ink = "211e23"

func bitmap(_ width: Int, _ height: Int) -> NSBitmapImageRep {
    let result = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bitmapFormat: .alphaNonpremultiplied,
        bytesPerRow: width * 4, bitsPerPixel: 32)!
    memset(result.bitmapData!, 0, result.bytesPerRow * height)
    return result
}
func load(_ path: String) throws -> NSBitmapImageRep {
    let image = NSBitmapImageRep(data: try Data(contentsOf: root.appendingPathComponent(path)))!.cgImage!
    let b = bitmap(image.width, image.height)
    let ctx = CGContext(data: b.bitmapData, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: b.bytesPerRow, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return b
}
struct Canvas {
    let image: NSBitmapImageRep
    var offset = 0
    func pixel(_ x: Int, _ y: Int, _ hex: String) {
        let xx = x + offset
        guard xx >= 0, xx < image.pixelsWide, y >= 0, y < image.pixelsHigh else { return }
        let value = UInt32(hex, radix: 16)!
        let p = image.bitmapData! + y * image.bytesPerRow + xx * 4
        p[0] = UInt8((value >> 16) & 255); p[1] = UInt8((value >> 8) & 255)
        p[2] = UInt8(value & 255); p[3] = 255
    }
    func rect(_ color: String, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
        for yy in y..<(y+h) { for xx in x..<(x+w) { pixel(xx, yy, color) } }
    }
    func poly(_ color: String, _ points: [(Int, Int)]) {
        let minX = points.map(\.0).min()!, maxX = points.map(\.0).max()!
        let minY = points.map(\.1).min()!, maxY = points.map(\.1).max()!
        for y in minY...maxY { for x in minX...maxX {
            let px = Double(x) + 0.5, py = Double(y) + 0.5
            var inside = false
            for i in points.indices {
                let a = points[i], b = points[(i + 1) % points.count]
                if (Double(a.1) > py) != (Double(b.1) > py),
                   px < Double(b.0 - a.0) * (py - Double(a.1)) / Double(b.1 - a.1) + Double(a.0) { inside.toggle() }
            }
            if inside { pixel(x, y, color) }
        } }
    }
    func scarf(_ yarn: (String, String, String, String, String), center: Int, cell: Int?) {
        let (edge, shade, wool, ridge, stripe) = yarn
        let walking = cell == 0 || cell == 1
        // The ends swing independently of the loop, tucked inside the moving arm.
        func fabric(_ color: String, _ points: [(Int, Int)], trail: Bool = false) {
            poly(color, points.map { x, y in
                let scale: Double
                switch cell {
                case 0?, 1?, 2?: scale = x < 0 ? 0.44 : 1.04
                case 3?: scale = x < 0 ? 0.70 : 0.96
                default: scale = 1
                }
                let loose = trail ? max(0, y - 128) : 0
                let sway = cell == 0 ? loose / 5 : (cell == 1 ? loose / 9 : 0)
                return (center + Int((Double(x) * scale).rounded()) + sway, y - (walking ? loose / 7 : 0))
            })
        }
        // Wrap the shoulders in a broad roll, with a ridge catching the light.
        fabric(edge, [(-25,113),(-19,113),(-6,117),(4,117),(16,114),(23,112),
                      (25,114),(24,120),(19,125),(3,131),(-9,132),(-20,127),(-25,122)])
        fabric(shade,[(-23,115),(-11,118),(3,119),(22,114),(22,120),(17,124),
                      (4,129),(-8,130),(-18,126),(-23,121)])
        fabric(wool, [(-23,115),(-8,118),(2,119),(23,114),(20,120),(11,124),
                      (0,127),(-7,127),(-18,123),(-23,120)])
        fabric(ridge,[(-22,116),(-10,119),(-13,121),(-20,119)])
        fabric(ridge,[(-3,121),(11,118),(22,115),(19,118),(12,120),(0,124),(-5,124)])
        fabric(edge, [(-9,126),(-2,125),(3,144),(-6,147),(-12,134)], trail:true)
        fabric(shade,[(-8,128),(-4,127),(1,143),(-5,145),(-10,134)], trail:true)
        fabric(wool, [(-8,138),(-1,137),(0,140),(-7,141)], trail:true)
        // Bound edge, two woven stripes and short tassels on the front blade.
        fabric(edge, [(-14,125),(-3,126),(-5,135),(-8,143),(-10,154),(-23,151),(-20,139)], trail:true)
        fabric(wool, [(-13,127),(-5,128),(-7,135),(-10,143),(-12,152),(-21,149),(-18,139)], trail:true)
        fabric(shade,[(-7,129),(-5,128),(-7,135),(-10,143),(-12,152),(-15,151),(-13,143)], trail:true)
        fabric(ridge,[(-14,131),(-11,130),(-14,138),(-18,143),(-17,138)], trail:true)
        fabric(stripe,[(-19,143),(-10,145),(-11,147),(-20,145)], trail:true)
        fabric(shade,[(-20,147),(-11,149),(-12,150),(-21,148)], trail:true)
        for (x,y) in [(-21,149),(-17,150),(-13,151)] {
            fabric(shade,[(x,y),(x+2,y),(x+1,y+5),(x-1,y+4)],trail:true)
        }
        // The folded knot binds the two lengths together just below the chin.
        fabric(edge, [(-17,120),(-11,118),(-4,120),(-2,125),(-8,133),(-15,131),(-18,125)])
        fabric(shade,[(-16,121),(-11,120),(-5,122),(-4,125),(-9,131),(-14,129),(-16,125)])
        fabric(wool, [(-16,121),(-11,120),(-5,122),(-9,125),(-13,129),(-16,125)])
        fabric(ridge,[(-15,122),(-10,121),(-7,122),(-11,123),(-15,126)])
    }

    // The narrow side poses show only the front edge of the far lapel.
    // The same projection keeps the shirt, waistcoat and fastenings aligned.
    func tailoredFront(_ kind: String, center c: Int, cell: Int?) {
        let side = cell.map { $0 < 3 } ?? false
        let far, near: Double
        let hem: Int
        switch cell {
        case 0?, 1?, 2?:
            far = kind == "bow-ivory" ? 0.60 : 0.38
            near = 0.87
            hem = cell == 2 ? 171 : 168
        case 3?:
            far = 0.68
            near = 0.96
            hem = 171
        default:
            far = 1
            near = 1
            hem = 177
        }
        func front(_ x: Int) -> Int {
            c + Int((Double(x) * (x < 0 ? far : near)).rounded())
        }
        func panel(_ color: String, _ points: [(Int,Int)]) {
            poly(color, points.map { (front($0.0), $0.1) })
        }
        switch kind {
        case "double-breasted":
            // A single overlapping panel conceals the original button row.
            panel("24232b",[(-12,146),(0,151),(12,145),(10,hem-3),(0,hem),(-10,hem-3)])
            panel("34333d",[(-10,148),(0,151),(10,146),(8,hem-4),(0,hem-2),(-8,hem-4)])
            panel("464551",[(-10,149),(-8,151),(-6,hem-5),(-8,hem-4)])
            for direction in (side ? [1] : [-1, 1]) {
                func lapel(_ color: String, _ points: [(Int,Int)]) {
                    panel(color, points.map { (direction * $0.0,$0.1) })
                }
                lapel(ink, [(19,115),(27,116),(30,123),(26,125),(32,124),
                            (28,134),(10,150),(-1,154),(9,136),(15,127)])
                lapel("43434f",[(20,116),(25,117),(28,122),(20,126),(29,126),
                                (26,133),(9,148),(3,151),(12,135),(17,125)])
                lapel("626473",[(20,117),(25,118),(26,121),(19,124)])
                lapel("575866",[(17,129),(28,126),(24,131),(13,139),(6,148),(11,137)])
                lapel("848592",[(18,128),(28,126),(25,128),(17,130)])
            }
            let first = hem - (cell == nil ? 25 : 20)
            let spacing = cell == nil ? 9 : 8
            for row in 0..<3 {
                let y = first + row * spacing
                for direction in [-1,1] {
                    let x = front(direction * (row == 0 ? 10 : 8))
                    rect(ink,x-2,y-2,5,5)
                    rect("996b40",x-1,y-1,3,3)
                    rect("deb76d",x-1,y-1,3,2)
                    pixel(x-1,y-1,"fff0bf")
                }
            }
        case "waistcoat":
            // A warm tweed waistcoat with a piped V and two angled welt pockets.
            let bottom = cell == nil ? 174 : hem + 2
            panel(ink,[(-20,126),(-10,135),(0,144),(10,135),(20,126),(17,bottom-9),
                       (6,bottom),(0,bottom-5),(-6,bottom),(-17,bottom-9)])
            for direction in [-1,1] {
                func vest(_ color: String, _ points: [(Int,Int)]) {
                    panel(color, points.map { (direction * $0.0, $0.1) })
                }
                vest(direction < 0 ? "806450" : "695043",
                     [(1,147),(17,131),(15,bottom-10),(6,bottom-3),(1,bottom-7)])
                vest("aa8562",[(1,147),(17,131),(16,135),(1,150)])
                vest("4a3835",[(13,138),(17,133),(15,bottom-10),(12,bottom-8)])
                vest("382d30",[(5,154),(14,151),(14,154),(5,157)])
                vest("c19b74",[(5,154),(14,151),(14,152),(5,155)])
            }
            for y in [150,156,162] {
                rect(ink,c-1,y-1,3,3)
                rect("d2ae71",c-1,y-1,2,2)
                pixel(c-1,y-1,"fff0c0")
            }
            // The chain starts at a button and rises to the right pocket.
            for (x,y) in [(1,156),(2,157),(3,158),(4,159),(5,159),(6,159),
                          (7,159),(8,158),(9,157),(10,156),(11,155),(12,154)] {
                pixel(front(x),y+1,"49352d")
                pixel(front(x),y,x.isMultiple(of: 3) ? "fff0ba" : "dda95a")
            }
        case "bow-ivory":
            // A pleated bib and onyx studs replace the stripes of the long tie.
            let collar = side ? 7 : 8
            poly(ink,[(c-collar,118),(c+collar,118),(c+collar,140),(c,152),(c-collar,141)])
            poly("c8bbae",[(c-6,120),(c+6,120),(c+6,139),(c,148),(c-6,139)])
            poly("f8eae1",[(c-5,122),(c+4,122),(c+4,140),(c,146),(c-5,139)])
            rect("e1d1c7",c-3,130,1,11)
            for y in [133,139] { rect("423941",c-1,y,2,2) }
            for direction in [-1,1] {
                func wing(_ color: String, _ points: [(Int,Int)]) {
                    panel(color, points.map { (direction * $0.0,$0.1) })
                }
                wing(ink,[(2,121),(13,117),(16,118),(16,129),(14,132),(2,128)])
                wing("b39b78",[(3,123),(12,119),(14,119),(14,129),(12,129),(3,127)])
                wing("eedcbc",[(3,123),(13,119),(13,124),(7,124),(13,127),(13,129),(4,126)])
                wing("fff8df",[(4,123),(13,119),(13,121),(8,123)])
            }
            let half = side ? 3 : 4
            rect(ink,c-half,120,2*half,9)
            rect("b59a77",c-half+1,121,2*half-2,7)
            rect("ead8b8",c-half+1,121,2*half-3,5)
            rect("fff6db",c-half+2,121,2*half-4,2)
        default: preconditionFailure("Unknown tailoring variant")
        }
    }

    func draw(_ kind: String, center c: Int, cell: Int?) {
        if let yarn = scarfYarns[kind] {
            scarf(yarn, center: c, cell: cell)
            return
        }
        let side = cell.map { $0 < 3 } ?? false
        switch kind {
        case "dropout-polo":
            polo(center: c, side: side, cell: cell)
        case "tyler-jacket":
            leatherJacket(center: c, side: side, cell: cell)
        case "opera-cape":
            operaCape(center: c, side: side, cell: cell)
        case "parade-jacket":
            paradeJacket(center: c, side: side, cell: cell)
        case "silver-racer":
            racingJacket(center: c, side: side, cell: cell)
        default:
            tailoredFront(kind, center: c, cell: cell)
        }
    }
}

extension Canvas {
    func backpack(center c: Int, cell: Int?) {
        let edge = "4f3c34", gusset = "8c6048", canvas = "b98155"
        let flap = "c99464", stitch = "e2bd8e"
        if cell == nil {
            // Narrow gussets show on either side of the standing cat. The
            // entire rucksack is one back layer, including the area behind the arms.
            for direction in [-1,1] {
                func back(_ color: String, _ points: [(Int,Int)]) {
                    poly(color, points.map { (c + direction * $0.0, $0.1) })
                }
                back(edge,[(0,117),(27,118),(36,122),(44,131),(47,136),(47,151),(42,158),(0,162)])
                back(gusset,[(0,119),(26,120),(35,124),(42,132),(45,137),(45,150),(40,156),(0,160)])
                back(canvas,[(34,126),(41,131),(45,137),(45,143),(42,141),(38,133)])
            }
        } else {
            // The pack rotates towards a slim gusset as the body turns to camera.
            let turn = cell == 3
            let bounce = cell == 1 ? -1 : 0
            func bag(_ color: String, _ points: [(Int,Int)]) {
                poly(color,points.map { x,y in
                    let px = turn ? 107 + Int((Double(x-104) * 0.76).rounded()) : x
                    return (px, y+bounce)
                })
            }
            bag(edge,[(103,118),(113,115),(125,116),(132,121),(137,128),
                      (141,133),(145,137),(146,149),(143,157),(136,161),(120,164),(106,160)])
            bag(gusset,[(106,119),(115,117),(124,118),(130,122),(134,129),(138,138),
                        (141,148),(139,154),(134,159),(121,162),(108,158)])
            bag(canvas,[(115,119),(126,120),(133,125),(139,133),(143,138),
                        (144,149),(140,156),(131,159),(123,158),(124,146)])
            bag("815940",[(121,128),(127,130),(134,130),(141,135),(143,138),(136,139),(126,135)])
            bag(flap,[(111,119),(116,117),(124,119),(130,122),(138,131),
                      (136,135),(128,135),(122,132),(117,126)])
            bag(stitch,[(121,120),(127,121),(134,128),(131,127)])
            bag(edge,[(129,133),(133,133),(134,140),(131,142),(129,139)])
            bag("c0ac93",[(129,136),(133,136),(133,138),(130,139)])
            // A pleated outside pocket projects from the lower shell.
            bag(edge,[(134,141),(141,139),(147,142),(148,150),(146,155),
                      (140,158),(134,157),(132,153)])
            bag("a87351",[(135,143),(141,141),(145,143),(146,150),(144,154),
                          (139,156),(135,154)])
            bag(flap,[(134,142),(141,140),(146,142),(145,145),(138,147),(134,146)])
            bag(stitch,[(136,143),(141,141),(144,142),(138,145)])
        }
    }

    func polo(center c: Int, side: Bool, cell: Int?) {
        let pink = "e990a5", shade = "c8748f", blush = "f2afbb", plum = "8d566b"
        let tan = "b17b53", leather = "674837", honey = "d4a677"
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let center = c - (cell == nil ? 0 : 3)
        let far = side ? 0.40 : (cell == nil ? 1.0 : 0.66)
        let near = side ? 0.94 : 1.0
        func cloth(_ color: String, _ points: [(Int,Int)]) {
            poly(color, points.map { x,y in
                (center + Int((Double(x) * (x < 0 ? far : near)).rounded()), y)
            })
        }
        let sides: (Int, Int)
        switch cell {
        case 0?: sides = (67,108)
        case 1?: sides = (71,110)
        case 2?: sides = (66,105)
        case 3?: sides = (63,108)
        default: sides = (60,120)
        }
        // This is a long-sleeved piqué polo; retire the old waist button and pocket flaps.
        rect(pink,sides.0,150,sides.1-sides.0,hem-149)
        cloth(pink,[(-24,115),(-12,117),(0,120),(12,117),(21,115),(28,126),
                    (24,148),(25,hem),(-25,hem),(-26,132)])
        cloth(shade,[(21,138),(24,136),(23,156),(26,hem),(19,hem),(21,162)])
        cloth("d58398",[(-25,139),(-20,145),(-17,147),(-22,147),(-24,144)])
        cloth("e19aa9",[(6,164),(17,160),(18,161),(9,166),(3,167)])
        rect(shade,sides.0,hem-2,sides.1-sides.0,2)
        // A pale undershirt peeks between a pair of kicked-up collar points.
        cloth(plum,[(-9,118),(-2,119),(9,117),(4,128),(1,131),(-3,128)])
        cloth("f2e3d4",[(-6,119),(1,121),(6,119),(2,127),(0,127)])
        cloth(shade,[(-2,125),(3,125),(3,140),(-1,141),(-3,138)])
        cloth(blush,[(-1,126),(2,125),(2,139),(0,139)])
        for y in [131,136] { rect("825961",center,y,2,2); pixel(center,y,"f2dac9") }
        for direction in [-1,1] {
            func collar(_ color: String, _ points: [(Int,Int)]) {
                cloth(color, points.map { (direction * $0.0, $0.1) })
            }
            collar(plum,[(2,121),(12,117),(20,115),(21,119),(15,124),(8,131),(6,125)])
            collar(blush,[(4,121),(12,118),(19,116),(18,119),(14,122),(9,128),(7,124)])
            collar("f8c6cc",[(8,121),(13,118),(19,116),(17,119),(11,122)])
        }
        // The camera-facing harness curves over the shoulder, then returns under
        // the arm. Its adjustment tab is narrower than the padded leather.
        for direction in (side ? [1] : [-1,1]) {
            func strap(_ color: String, _ points: [(Int,Int)]) {
                cloth(color, points.map { (direction * $0.0, $0.1) })
            }
            // The lower webbing disappears around the ribcage beneath the sleeve.
            strap(leather,[(21,143),(24,147),(29,147),(28,151),(25,154),(22,153)])
            strap("96674d",[(23,147),(25,149),(28,148),(27,150),(25,152)])
            strap(leather,[(17,116),(24,117),(28,121),(24,126),(22,136),(23,144),
                           (27,151),(26,156),(21,154),(16,144),(15,132),(16,123)])
            strap(tan,[(18,118),(23,118),(25,120),(21,127),(19,136),(21,144),
                       (25,151),(24,152),(18,143),(17,134),(18,125)])
            strap(honey,[(19,119),(22,119),(20,124),(18,132),(18,126)])
            strap("88614c",[(21,139),(22,143),(25,149),(23,148),(20,143)])
            strap("4d4440",[(16,137),(23,136),(24,141),(18,143)])
            strap("c7b7a1",[(17,137),(23,136),(23,138),(18,140)])
        }
        if side {
            // The torso hides almost the entire far strap.
            cloth(leather,[(-14,117),(-8,118),(-11,125),(-13,134),(-18,137),(-18,126)])
        }
    }

    func leatherJacket(center c: Int, side: Bool, cell: Int?) {
        let oxblood = "5b262b", leather = "943633", brick = "b34a41"
        let patina = "c67b65", seam = "77332f", cream = "dfc5a0"
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        // The open front reveals the patterned rayon shirt all the way to the belt.
        func cut(_ colour: String, _ points: [(Int, Int)]) {
            poly(colour, points.map { x, y in
                let width: Double
                if side { width = x < 0 ? 0.45 : 1.02 }
                else if cell != nil { width = x < 0 ? 0.72 : 0.96 }
                else { width = 1 }
                return (c + Int((Double(x) * width).rounded()), y)
            })
        }
        // With the arms drawn back the near side of the torso is more exposed.
        let flanks: (Int, Int)
        switch cell {
        case 0?: flanks = (67, 108)
        case 1?: flanks = (71, 110)
        case 2?: flanks = (66, 105)
        case 3?: flanks = (63, 108)
        default: flanks = (60, 120)
        }
        rect(leather,flanks.0,153,flanks.1-flanks.0,hem-152)
        cut(leather,[(-21,115),(-12,117),(0,120),(11,117),(21,115),(26,127),
                     (24,145),(25,hem),(-23,hem),(-24,140),(-27,129)])
        cut(oxblood,[(-14,116),(0,119),(15,116),(12,136),(9,154),(12,hem),
                     (-14,hem),(-10,157),(-11,138)])
        cut(cream,[(-11,117),(0,120),(12,117),(10,136),(7,155),(9,hem),
                   (-11,hem),(-8,158),(-9,138)])
        // Staggered olive leaves and terracotta blooms, printed across the shirt.
        func sprig(_ x: Int, _ y: Int, _ hand: Int) {
            func leaf(_ colour: String, _ points: [(Int, Int)]) {
                cut(colour, points.map { (x + hand * $0.0, y + $0.1) })
            }
            leaf("6a6951",[(-2,5),(-1,2),(2,0),(1,-1),(3,-3),(3,0),(0,3),(-1,5)])
            leaf("878468",[(-1,3),(-4,1),(-5,-1),(-2,0),(0,2)])
            leaf("a2523c",[(1,-2),(0,-4),(2,-4),(3,-3),(4,-5),(5,-3),(6,-3),(5,0),(2,0)])
            leaf("cd8755",[(2,-3),(4,-3),(4,-1),(2,-1)])
        }
        sprig(-5,134,1); sprig(5,145,-1)
        sprig(-4,155,1); sprig(3,165,-1)
        // Wide shirt points tuck beneath the contrasting washed-leather lapels.
        cut("9f7457",[(-12,117),(-2,121),(0,126),(-6,135),(-14,123)])
        cut("e7cfaa",[(-12,117),(-3,121),(-1,125),(-6,131),(-12,122)])
        cut("b99978",[(1,125),(3,121),(12,117),(13,121),(8,132)])
        cut("e7cfaa",[(2,124),(4,121),(11,118),(12,121),(8,129)])
        cut(oxblood,[(-5,119),(0,120),(6,118),(2,126),(0,128)])
        for dir in [-1,1] {
            func lapel(_ colour: String, _ points: [(Int,Int)]) {
                cut(colour, points.map { (dir * $0.0, $0.1) })
            }
            lapel(oxblood,[(13,115),(23,115),(27,122),(21,126),(24,132),
                           (15,144),(9,155),(8,145),(12,131)])
            lapel(brick,[(14,117),(21,116),(25,122),(19,125),(22,131),(15,140),
                         (10,149),(11,137)])
            lapel(patina,[(14,119),(19,117),(23,121),(19,120),(15,122)])
            lapel("b8644a",[(21,130),(20,132),(13,142),(11,146),(13,139),(18,132)])
            lapel(seam,[(22,148),(24,149),(21,157),(16,159),(16,157)])
            lapel(patina,[(22,148),(22,150),(17,156),(16,156)])
            lapel(oxblood,[(9,158),(11,154),(10,163),(13,hem),(10,hem)])
            lapel(seam,[(15,hem-3),(23,hem-4),(24,hem-2),(14,hem-1)])
        }
        // Sleeve creases angle with the near arm as it swings.
        switch cell {
        case 0?, 1?:
            let dy = cell == 1 ? -2 : 0
            poly(brick,[(106,124+dy),(110,125+dy),(115,133+dy),(112,136+dy),(108,131+dy)])
            poly(patina,[(107,124+dy),(110,126+dy),(112,130+dy),(109,128+dy)])
            poly(seam,[(115,140+dy),(120,138+dy),(122,141+dy),(118,142+dy)])
        default:
            let sleeve = cell == nil ? 124 : (cell == 3 ? 117 : 114)
            poly(brick,[(sleeve-5,130),(sleeve-2,131),(sleeve+2,143),(sleeve,146),(sleeve-3,140)])
            poly(patina,[(sleeve-5,131),(sleeve-3,132),(sleeve-1,137),(sleeve-3,136)])
            poly(seam,[(sleeve-1,149),(sleeve+4,146),(sleeve+4,149),(sleeve,151)])
        }
    }

    func operaCape(center c: Int, side: Bool, cell: Int?) {
        // The velvet is cut on the bias. The walking poses pull the loose hem
        // behind the near arm while the neck clasp stays pinned to the coat.
        let stride = cell == 0 || cell == 1
        let sweep = stride ? (cell == 0 ? 12 : 9) : 0
        let lift = stride ? 6 : (side ? 2 : 0)
        func drape(_ tint: String, _ points: [(Int, Int)]) {
            poly(tint, points.map { x, y in
                let xpos = x < 0 && cell != nil ? x / 2 : x
                let depth = max(0, min(64, y - 118))
                return (c + xpos + sweep * depth / 64, y - lift * depth / 64)
            })
        }
        // Dark outer binding and wine-coloured silk turning back at the hem.
        drape("191921", [(13,115),(24,116),(34,125),(43,143),(57,158),(69,172),
                          (68,175),(59,177),(50,183),(36,190),(25,184),(17,178),(15,161),(4,139),(-3,127)])
        drape("642e43", [(17,119),(28,122),(45,147),(66,173),(57,176),(49,181),
                          (35,187),(26,182),(19,176),(17,160),(7,136)])
        drape("954258", [(31,147),(49,163),(65,172),(56,175),(47,181),(35,186),(28,180)])
        drape("b45f6c", [(44,167),(55,171),(64,172),(55,175),(45,181),(40,182)])
        // The top panel breaks into two quiet folds. The curved reveal of the
        // lining is widest at the trailing point of the lower edge.
        drape("282935", [(12,116),(23,117),(32,125),(43,143),(56,160),(66,170),
                          (56,171),(43,167),(37,167),(34,173),(27,180),(22,179),
                          (20,168),(13,154),(5,144),(-4,132),(-4,126)])
        drape("464653", [(18,118),(25,120),(36,136),(51,156),(60,166),
                          (45,158),(34,146),(24,130)])
        drape("343542", [(11,122),(20,122),(27,137),(35,154),(41,165),
                          (37,164),(33,165),(28,172),(26,174),(24,161),(18,145)])
        drape("1e202b", [(9,126),(14,132),(21,147),(27,163),(26,174),
                          (23,176),(21,166),(14,151),(5,140),(-2,130)])
        // Short reversed collar and the two ends of the antique-gold clasp.
        drape("20212a", [(-23,115),(-17,116),(-9,125),(-6,126),(-8,132),(-15,129),(-24,122)])
        drape("613043", [(-22,116),(-18,117),(-9,126),(-9,128),(-14,126),(-21,121)])
        drape("703547", [(17,115),(23,116),(26,121),(14,126),(4,131),(-1,130),(3,125)])
        drape("9b5060", [(17,117),(21,117),(22,119),(12,124),(5,127)])
        drape("88674d", [(-12,125),(-6,127),(0,127),(7,124),(7,126),(1,129),(-6,129),(-12,127)])
        drape("dcc59a", [(-13,124),(-10,124),(-9,126),(-11,128),(-14,126)])
        drape("c4a575", [(6,123),(9,123),(10,125),(8,127),(5,125)])
    }

    func paradeJacket(center c: Int, side: Bool, cell: Int?) {
        // A fitted cavalry plastron. Its centre follows the tie as the chest turns.
        let center = c - (cell == nil ? 0 : 3)
        let farScale = side ? 0.34 : (cell == nil ? 1.0 : 0.63)
        let nearScale = side ? 0.84 : (cell == nil ? 1.0 : 0.93)
        func panel(_ color: String, _ points: [(Int, Int)]) {
            poly(color, points.map { x, y in
                (center + Int((Double(x) * (x < 0 ? farScale : nearScale)).rounded()), y)
            })
        }
        let midnight = "313340", piping = "80603f", braid = "cfaa65", glint = "f5ddb0"
        // The white facings follow the shape of the jacket's original lapels.
        panel("dfd3b9", [(-25,116),(-12,117),(0,120),(11,117),(24,115),(26,125),
                          (17,140),(6,153),(0,156),(-10,151),(-23,133),(-26,125)])
        panel("b5a990", [(-23,119),(-17,126),(-12,142),(-4,151),(-12,146),(-23,129)])
        panel("efdfc1", [(16,122),(22,118),(21,127),(10,145),(7,147)])
        panel(piping, [(-15,116),(-4,119),(5,119),(15,116),(19,124),(16,136),
                       (10,149),(0,156),(-10,149),(-16,136),(-19,124)])
        panel(midnight, [(-14,118),(-3,121),(6,121),(14,118),(17,124),(14,136),
                         (9,147),(0,153),(-9,147),(-14,136),(-17,124)])
        // The two halves of the stand collar meet just below the chin.
        panel("262934",[(-15,115),(-2,118),(-1,124),(-15,120)])
        panel("3f414b",[(1,118),(14,115),(15,120),(1,124)])
        panel(braid, [(-15,119),(-2,122),(-2,124),(-14,121)])
        panel(braid, [(2,122),(15,118),(14,121),(2,124)])
        // Each brass frog is a shallow double curve with a central fastening.
        for (y, width) in [(125,14),(132,12),(139,10)] {
            for direction in [-1,1] {
                let cord = [(1,y+1),(5,y+3),(width,y),(width,y+3),(5,y+5),(1,y+3)]
                panel(braid, cord.map { (direction * $0.0, $0.1) })
                panel(glint, [(direction*(width-2),y+1),(direction*width,y),
                              (direction*width,y+2),(direction*(width-2),y+3)])
            }
            rect(piping,center-1,y,3,4)
            rect(glint,center-1,y,2,2)
        }
        // Short bullion fringe hangs from the shoulder board, clear of the sleeve.
        for direction in (side ? [1] : [-1,1]) {
            func shoulder(_ color: String, _ points: [(Int, Int)]) {
                panel(color, points.map { (direction * $0.0, $0.1) })
            }
            shoulder("4a4544",[(19,118),(25,116),(33,122),(32,126),(20,122)])
            shoulder(braid,[(19,118),(25,117),(32,122),(30,124),(20,121)])
            shoulder(glint,[(21,118),(25,118),(29,120),(26,120)])
            for dx in [25,29,32] {
                let y = 122 + (dx-25)/3
                shoulder(piping,[(dx-1,y),(dx+1,y),(dx+1,y+4),(dx-1,y+3)])
            }
        }
    }

    func racingJacket(center c: Int, side: Bool, cell: Int?) {
        let navy = "29416a", cobalt = "315ca6", blueLight = "517fc2"
        let silver = "aebbc8", alloy = "c9d6db", glint = "e7eef0"
        let graphite = "354451", orange = "df784a"
        // Center the zip on the breastbone and compress the far panel as the cat turns.
        func panel(_ colour: String, _ vertices: [(Int, Int)]) {
            poly(colour, vertices.map { x, y in
                let scale: Double
                if side { scale = x < 0 ? 0.40 : 1.00 }
                else if cell != nil { scale = x < 0 ? 0.68 : 0.91 }
                else { scale = 1 }
                return (c + Int((Double(x) * scale).rounded()), y)
            })
        }
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        // Cover the suit's horizontal pocket flaps beneath the new angled pockets.
        let flank: (left: Int, right: Int)
        switch cell {
        case 0?: flank = (67, 108)
        case 1?: flank = (71, 110)
        case 2?: flank = (66, 105)
        case 3?: flank = (63, 108)
        default: flank = (60, 120)
        }
        rect(silver, flank.left, 153, flank.right - flank.left, hem - 152)
        // A zipped front replaces the shirt opening, lapels and buttons.
        panel(silver, [(-20,115),(-10,118),(0,120),(11,118),(21,115),(28,129),
                       (25,143),(25,hem),(-24,hem),(-24,145),(-27,131)])
        panel(alloy, [(-20,118),(-3,122),(-3,145),(-14,154),(-23,153),(-23,134)])
        panel(cobalt, [(-24,127),(-13,130),(-4,135),(9,132),(22,121),(26,125),
                       (24,134),(12,144),(1,149),(-11,147),(-24,138)])
        panel(navy, [(-24,136),(-10,144),(0,147),(13,142),(24,132),(24,135),
                     (13,145),(1,151),(-11,149),(-24,140)])
        panel(blueLight, [(-24,127),(-13,130),(-4,135),(8,133),(21,122),(20,126),
                          (9,136),(-5,139),(-15,133),(-24,130)])
        panel(glint, [(5,132),(12,129),(22,120),(22,123),(13,131),(7,134)])
        panel("748693", [(25,139),(25,hem-3),(17,hem-3),(16,165)])
        for direction in [-1,1] {
            let welt = [(22,155),(22,159),(11,167),(10,165)]
            panel(graphite, welt.map { (direction * $0.0, $0.1) })
            let trim = [(21,155),(21,157),(12,164),(11,164)]
            panel(glint, trim.map { (direction * $0.0, $0.1) })
        }
        panel(graphite, [(-22,116),(-16,115),(-4,119),(4,119),(17,115),(22,115),
                         (19,121),(5,125),(-4,125),(-19,121)])
        panel("718594", [(-18,117),(-6,120),(0,121),(0,123),(-8,122),(-18,119)])
        panel("496995", [(5,121),(16,117),(19,117),(17,119),(5,123)])
        rect(graphite,flank.left,hem-3,flank.right-flank.left,4)
        panel("758797", [(-23,hem-3),(23,hem-3),(23,hem-2),(-23,hem-2)])
        rect(graphite,c-1,122,3,hem-121)
        rect("d6e1df",c,125,1,hem-128)
        rect(orange,c-1,125,3,5)
        panel(navy, [(-19,141),(-12,144),(-12,147),(-19,144)])
        panel(orange,[(-18,142),(-14,144),(-14,145),(-18,144)])
        // The near sleeve rotates with the arm throughout the walk cycle.
        switch cell {
        case 0?, 1?:
            let lift = cell == 1 ? -2 : 0
            poly(navy,[(105,122+lift),(110,126+lift),(122,142+lift),(117,146+lift),(103,130+lift)])
            poly(cobalt,[(105,122+lift),(110,127+lift),(120,141+lift),(117,143+lift),(104,129+lift)])
            poly(glint,[(111,132+lift),(118,139+lift),(119,141+lift),(117,140+lift)])
        default:
            let nearX = cell == nil ? 124 : (cell == 3 ? 117 : 114)
            poly(navy,[(nearX-5,129),(nearX-1,132),(nearX+5,148),(nearX+1,152),(nearX-5,140)])
            poly(cobalt,[(nearX-5,130),(nearX-1,133),(nearX+3,146),(nearX+1,148),(nearX-4,139)])
            poly(glint,[(nearX-1,140),(nearX+1,143),(nearX+2,146),(nearX,144)])
        }
    }
}

// The suit-colour mask already follows each sleeve through the four walk poses
// and excludes the tie. Stop at the jacket hem so the trousers keep their colour.
func dyeJacket(_ target: NSBitmapImageRep, from base: NSBitmapImageRep, mask: NSBitmapImageRep,
               entry: Bool, color: (Int, Int, Int)) {
    for y in 0..<base.pixelsHigh {
        let row = y * 220 / base.pixelsHigh
        guard (110...177).contains(row) else { continue }
        for x in 0..<base.pixelsWide {
            let hem = entry ? (x < base.pixelsWide / 2 ? 170 : 173) : 177
            guard row <= hem else { continue }
            let index = y * base.bytesPerRow + x * 4
            let alpha = mask.bitmapData![index + 3]
            guard alpha > 0 else { continue }
            let pixel = base.bitmapData! + index
            let tone = (Int(pixel[0]) + Int(pixel[1]) + Int(pixel[2])) / 3
            let difference = tone - (entry ? 44 : 48)
            let shade = min(19, difference < 0 ? difference * 3 : difference)
            let dyed = target.bitmapData! + index
            dyed[0] = UInt8(clamping: color.0 + shade)
            dyed[1] = UInt8(clamping: color.1 + shade)
            dyed[2] = UInt8(clamping: color.2 + shade)
            dyed[3] = alpha
        }
    }
}

func generateTailoring(for name: String) throws {
    let original = try load("Assets/\(name).png")
    let suitMask = try load("Assets/Wardrobe/\(name)-suit-navy.png")
    let entry = name == "cat-entry", cells = entry ? 4 : 1
    if name != "cat-blink" {
        let pack = bitmap(180*cells, 220)
        for cell in 0..<cells {
            Canvas(image: pack, offset: cell*180).backpack(center: entry ? (cell < 3 ? 74 : 80) : 90,
                                                           cell: entry ? cell : nil)
        }
        try pack.representation(using: .png, properties: [:])!.write(
            to: root.appendingPathComponent("Assets/Wardrobe/\(name)-dropout-pack.png"))
    }
    for variant in variants {
        let isNewCoat = newCoats.contains(variant)
        let looseCape = variant == "opera-cape"
        let small = bitmap(180*cells,220)
        for cell in 0..<cells {
            let canvas = Canvas(image: small, offset: cell*180)
            canvas.draw(variant, center: entry ? (cell < 3 ? 74 : 80) : 90, cell: entry ? cell : nil)
        }
        if looseCape && name == "cat" {
            // Gestures uncover the fabric that sits behind the resting cuff.
            try small.representation(using: .png, properties: [:])!.write(
                to: root.appendingPathComponent("Assets/Wardrobe/cat-opera-drape.png"))
        }
        let full = bitmap(original.pixelsWide, original.pixelsHigh)
        if let color = coatColors[variant] {
            dyeJacket(full, from: original, mask: suitMask, entry: entry, color: color)
        }
        let wrists = entry ? [(119,148),(115,146),(105,154),(108,154)] : [(119,158)]
        var changed = 0
        for y in 0..<full.pixelsHigh { for x in 0..<full.pixelsWide {
            let sx = min(small.pixelsWide-1,x*small.pixelsWide/full.pixelsWide)
            let sy = min(219,y*220/full.pixelsHigh)
            let src = small.bitmapData! + sy*small.bytesPerRow + sx*4
            let base = original.bitmapData! + y*original.bytesPerRow + x*4
            guard src[3] > 0, looseCape || base[3] > 0 else { continue }
            let dst = full.bitmapData! + y*full.bytesPerRow + x*4
            let cell = sx / 180, localX = sx % 180
            if looseCape, localX >= wrists[cell].0, sy >= wrists[cell].1 {
                // The cuff and paw are in front of the loose fabric. The source
                // cat carries premultiplied RGB, including its soft edge pixels.
                if base[3] == 255 { continue }
                for channel in 0..<3 {
                    let behind = (Int(src[channel]) * (255 - Int(base[3])) + 127) / 255
                    dst[channel] = UInt8(clamping: Int(base[channel]) + behind)
                }
                dst[3] = 255
                changed += 1
                continue
            }
            // Keep the original chin and warm-coloured paws in front of the fabric.
            if isNewCoat, Int(base[0]) - Int(base[1]) > 18, Int(base[1]) - Int(base[2]) > 7 { continue }
            precondition(sy >= (scarfYarns[variant] == nil ? 115 : 112), "Outfit must stay below the face")
            dst[0] = src[0]; dst[1] = src[1]; dst[2] = src[2]
            let center = entry ? (cell < 3 ? 74 : 80) : 90
            dst[3] = looseCape && localX >= center + 12 ? src[3] : base[3]
            changed += 1
        } }
        precondition(changed > 0)
        let category = variant.hasPrefix("scarf-") || variant.hasPrefix("bow-") ? "accessory" : "clothes"
        let path = root.appendingPathComponent("Assets/Wardrobe/\(name)-\(category)-\(variant).png")
        try full.representation(using: .png, properties: [:])!.write(to: path)
        print("\(path.lastPathComponent): \(full.pixelsWide)×\(full.pixelsHigh), \(changed) covered pixels")
    }
}
