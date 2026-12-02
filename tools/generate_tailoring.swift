// Native, deterministic additions to Yecatz's existing pixel clothing system.
// Run from the repository root. Existing sprites and outfits are never modified.
import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let variants = ["double-breasted", "waistcoat", "scarf-charcoal", "bow-ivory"]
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
    func draw(_ kind: String, center c: Int, side: Bool) {
        switch kind {
        case "double-breasted":
            // Retain the jacket hem and pockets, replacing only its original button placket.
            rect("343138",c-2,150,9,26)
            // A restrained overlapping front and two rows of brushed brass buttons.
            let buttonLeft = c - (side ? 1 : 8), buttonRight = c + (side ? 8 : 8)
            for y in [151,161,171] { for x in [buttonLeft,buttonRight] {
                rect(ink,x-1,y-1,4,4); rect("a99975",x,y,2,2); pixel(x,y,"ded0ab")
            } }
            // Peaked lapels keep the original shoulder and sleeve silhouette intact.
            if side {
                poly(ink,[(c+20,118),(c+7,128),(c+16,129),(c-4,148),(c+23,134),(c+17,126),(c+24,124)])
                poly("5b5e66",[(c+20,120),(c+11,127),(c+19,128),(c+1,144),(c+20,134),(c+14,126),(c+22,123)])
            } else {
                for direction in [-1,1] {
                    let points = [(25,118),(14,127),(20,128),(0,147),(29,132),(23,125),(30,124)]
                    poly(ink,points.map{(c+direction*$0.0,$0.1)})
                    let inner = [(24,120),(17,126),(23,128),(5,142),(26,132),(20,125),(27,123)]
                    poly("5b5e66",inner.map{(c+direction*$0.0,$0.1)})
                }
            }
        case "waistcoat":
            // The waistcoat sits inside the jacket; hands, sleeves and shoulders stay original.
            let width = side ? 11 : 17
            poly(ink,[(c-width,128),(c-7,135),(c,145),(c+7,135),(c+width,128),
                      (c+width-2,163),(c+5,171),(c,167),(c-5,171),(c-width+2,163)])
            poly("5a514a",[(c-width+2,132),(c-8,138),(c,149),(c+8,138),(c+width-2,132),
                           (c+width-4,161),(c+5,167),(c,164),(c-5,167),(c-width+4,161)])
            poly("74685b",[(c-width+3,134),(c-8,139),(c-1,149),(c-1,163),(c-5,167),(c-width+4,160)])
            for y in [151,157,163] { rect(ink,c-1,y-1,3,3); pixel(c,y,"c5ba9c") }
            // Small watch chain, drawn as connected pixels rather than floating decoration.
            if !side {
                for (x,y) in [(2,154),(3,155),(4,156),(5,157),(6,158),(7,158),(8,157),(9,156),(10,155)] {
                    pixel(c+x,y,"bba16c")
                }
            }
        case "scarf-charcoal":
            let half = side ? 17 : 25
            rect(ink,c-half,115,half*2,9)
            rect("454b56",c-half+2,117,half*2-4,5)
            rect("6a717b",c-half+3,117,half*2-9,1)
            rect("30343e",c-half+3,121,half*2-6,1)
            let tail = c + (side ? 9 : 12)
            poly(ink,[(tail-2,121),(tail+8,121),(tail+10,147),(tail,147)])
            poly("454b56",[(tail,123),(tail+6,123),(tail+8,144),(tail+2,144)])
            rect("79818b",tail+2,137,6,1); rect("79818b",tail+2,140,6,1)
            rect(ink,tail+1,146,2,3); rect(ink,tail+6,146,2,3)
        case "bow-ivory":
            // Replace only the narrow original tie with a shirt placket.
            poly(ink,[(c-7,116),(c+7,116),(c+7,141),(c,153),(c-7,141)])
            poly("f1e6de",[(c-5,118),(c+5,118),(c+5,139),(c,147),(c-5,139)])
            let reach = side ? 11 : 14
            poly(ink,[(c-reach,118),(c-3,122),(c+3,122),(c+reach,118),
                      (c+reach,130),(c+3,127),(c-3,127),(c-reach,130)])
            poly("c8bba5",[(c-reach+2,120),(c-3,123),(c-3,126),(c-reach+2,128)])
            poly("e8ddc8",[(c+reach-2,120),(c+3,123),(c+3,126),(c+reach-2,128)])
            rect("f7edda",c-2,122,4,5); rect("a59883",c-2,126,4,1)
            pixel(c-reach+3,121,"f7edda"); pixel(c+reach-3,121,"fff7e7")
        default: preconditionFailure("Unknown tailoring variant")
        }
    }
}

for name in ["cat", "cat-blink", "cat-entry"] {
    let original = try load("Assets/\(name).png")
    let entry = name == "cat-entry", cells = entry ? 4 : 1
    for variant in variants {
        let small = bitmap(180*cells,220)
        for cell in 0..<cells {
            let canvas = Canvas(image: small, offset: cell*180)
            canvas.draw(variant, center: entry ? (cell < 3 ? 74 : 80) : 90, side: entry && cell < 3)
        }
        let full = bitmap(original.pixelsWide, original.pixelsHigh)
        var changed = 0
        for y in 0..<full.pixelsHigh { for x in 0..<full.pixelsWide {
            let sx = min(small.pixelsWide-1,x*small.pixelsWide/full.pixelsWide)
            let sy = min(219,y*220/full.pixelsHigh)
            let src = small.bitmapData! + sy*small.bytesPerRow + sx*4
            let base = original.bitmapData! + y*original.bytesPerRow + x*4
            guard src[3] > 0, base[3] > 0 else { continue }
            precondition(sy >= 115, "Outfit must never touch the head")
            let dst = full.bitmapData! + y*full.bytesPerRow + x*4
            dst[0] = src[0]; dst[1] = src[1]; dst[2] = src[2]; dst[3] = base[3]
            changed += 1
        } }
        precondition(changed > 0)
        let category = variant.hasPrefix("scarf-") || variant.hasPrefix("bow-") ? "accessory" : "clothes"
        let path = root.appendingPathComponent("Assets/Wardrobe/\(name)-\(category)-\(variant).png")
        try full.representation(using: .png, properties: [:])!.write(to: path)
        print("\(path.lastPathComponent): \(full.pixelsWide)×\(full.pixelsHigh), \(changed) covered pixels")
    }
}
