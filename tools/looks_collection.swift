import AppKit

private func rgb(_ hex: String) -> (Int, Int, Int) {
    let value = Int(hex, radix: 16)!
    return (value >> 16, (value >> 8) & 255, value & 255)
}

private func shoeTop(x: Int, cell: Int?) -> Int {
    switch cell {
    case 0?:
        return x < 87 ? min(201, max(182, 183 + (x-45)*3/5)) : min(199, max(187, 198-(x-97)/3))
    case 1?:
        return x < 88 ? min(201, max(182, 184 + (x-54)*3/5)) : min(197, max(187, 195-(x-95)/3))
    case 2?, 3?: return 193
    default: return 197
    }
}

// Work from the base sprite's ink and shading so folds, leg movement, and the
// outer silhouette are still visible even when the suit and shoes are all red.
private func tintLowerBody(_ target: NSBitmapImageRep, base: NSBitmapImageRep, entry: Bool, look: WardrobeLook) {
    let pants = look.pants.map(rgb), shoes = look.shoes.map(rgb)
    guard pants != nil || shoes != nil else { return }
    let width = entry ? 720 : 180
    for y in (base.pixelsHigh*170/220)..<base.pixelsHigh {
        let sy = y*220/base.pixelsHigh
        for x in 0..<base.pixelsWide {
            let sx = x*width/base.pixelsWide
            let cell: Int? = entry ? sx/180 : nil
            let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
            guard sy > hem else { continue }
            let idx = y*base.bytesPerRow + x*4
            let p = base.bitmapData! + idx
            guard p[3] > 64 else { continue }
            let r = Int(p[0]), g = Int(p[1]), b = Int(p[2])
            guard max(r,g,b) - min(r,g,b) < 27 else { continue }
            let boot = sy >= shoeTop(x: sx%180, cell: cell)
            guard let color = boot ? shoes : pants else { continue }
            let tone = (r+g+b)/3
            guard tone >= (boot ? 21 : 25) else { continue }
            let difference = tone - (boot ? 44 : 55)
            let shade = max(-80, min(24, difference < 0 ? difference*2 : difference))
            let dst = target.bitmapData! + idx
            dst[0] = UInt8(clamping:color.0+shade)
            dst[1] = UInt8(clamping:color.1+shade)
            dst[2] = UInt8(clamping:color.2+shade)
            dst[3] = p[3]
        }
    }
}

private func renderBody(_ look: WardrobeLook, base: NSBitmapImageRep, suit: NSBitmapImageRep, entry: Bool) -> NSBitmapImageRep {
    let cells = entry ? 4 : 1
    let details = bitmap(180*cells, 220)
    for i in 0..<cells {
        let cell: Int? = entry ? i : nil, side = entry && i < 3
        let c = entry ? (i < 3 ? 74 : 80) : 90
        let canvas = Canvas(image: details, offset: 180*i)
        switch look.id {
        case "night-trench", "night-varsity", "night-knit", "night-flight", "night-velvet":
            NightOutfit(canvas: canvas, center: c, cell: cell).draw(look)
        case "ye-stronger", "ye-glow", "ye-donda":
            canvas.drawLightLook(look.id, center:c, side:side, cell:cell)
        case "ye-808s", "ye-pastelle", "ye-runaway", "ye-coachella":
            canvas.drawStageLook(look.id, center:c, side:side, cell:cell)
        case "ye-throne", "ye-yeezus", "ye-pablo", "ye-met":
            canvas.drawTourLook(look.id, center:c, side:side, cell:cell)
        case "rocky-babushka":
            canvas.drawRockyScarfBody(center:c, side:side, cell:cell)
        case "rocky-quilt", "rocky-kilt":
            canvas.drawRockyMet(look.id, center:c, side:side, cell:cell)
        case "rocky-pink", "rocky-denim":
            canvas.drawRockyTailored(look.id, center:c, side:side, cell:cell)
        case "wk-trilogy","wk-kissland","wk-hills","wk-starboy":
            canvas.drawWeekndEarly(look.id, center:c, side:side, cell:cell)
        case "wk-stage","wk-chrome","wk-saopaulo":
            canvas.drawWeekndTour(look.id, center:c, side:side, cell:cell)
        case "pr-purple","pr-orange":
            canvas.drawPrinceFormal(look.id, center:c, side:side, cell:cell)
        case "pr-cloud","pr-dots","pr-yellow":
            canvas.drawPrinceStage(look.id, center:c, side:side, cell:cell)
        case "rocky-rollers","wk-legend","wk-oscars","wk-melancholy","wk-dawn","wk-afterhours","wk-bandages","wk-tears",
             "wk-superbowl","wk-gold","pr-bowl","pr-kiss":
            canvas.drawPerformanceLook(look.id, center:c, cell:cell)
        default: preconditionFailure("Unknown coat \(look.id)")
        }
    }
    let layer = bitmap(base.pixelsWide, base.pixelsHigh)
    dyeJacket(layer, from:base, mask:suit, entry:entry, color:rgb(look.sleeves ?? look.fabric))
    tintLowerBody(layer, base:base, entry:entry, look:look)
    for y in 0..<base.pixelsHigh {
        let sy = y*220/base.pixelsHigh
        let longHem = ["ye-yeezus", "ye-throne", "night-trench"].contains(look.id) && ((entry ? 170 : 175)...188).contains(sy)
        // An alpha value of 254 marks a tailored edge that extends past the base sprite.
        for x in 0..<base.pixelsWide {
            let sx = x*details.pixelsWide/base.pixelsWide
            let src = details.bitmapData! + sy*details.bytesPerRow + sx*4
            guard src[3] != 0 else { continue }
            let idx = y*base.bytesPerRow + x*4
            let p = base.bitmapData! + idx
            let outside = longHem || src[3] == 254
            guard outside || p[3] != 0 else { continue }
            if Int(p[0])-Int(p[1]) > 18 && Int(p[1])-Int(p[2]) > 7 { continue }
            let dst = layer.bitmapData! + idx
            dst[0] = src[0]; dst[1] = src[1]; dst[2] = src[2]
            dst[3] = outside ? 255 : p[3]
        }
    }
    let headwear = ["rocky-babushka","rocky-rollers","wk-bandages","wk-dawn","wk-chrome","wk-gold","pr-bowl"]
    if headwear.contains(look.id) {
        let scarf = bitmap(details.pixelsWide, details.pixelsHigh)
        for i in 0..<cells {
            let canvas = Canvas(image:scarf, offset:180*i), cell: Int? = entry ? i : nil
            switch look.id {
            case "rocky-babushka": canvas.drawRockyHeadscarf(cell:cell)
            case "rocky-rollers": canvas.drawRockyRollers(cell:cell)
            case "pr-bowl": canvas.drawPrinceWrap(cell:cell)
            default: canvas.drawWeekndMask(look.id,cell:cell)
            }
        }
        // Headwear sits over fur. Transparent openings retain the original face and blink.
        for y in 0..<layer.pixelsHigh {
            let srcRow = scarf.bitmapData! + (y*scarf.pixelsHigh/layer.pixelsHigh)*scarf.bytesPerRow
            let targetRow = layer.bitmapData! + y*layer.bytesPerRow
            for x in 0..<layer.pixelsWide {
                let src = srcRow + (x*scarf.pixelsWide/layer.pixelsWide)*4
                if src[3] != 0 { (targetRow + x*4).update(from:src, count:4) }
            }
        }
    }
    return layer
}

private extension Canvas {
    func heart(cell: Int?, phase: Int) {
        let (x,y) = cell.map { $0 == 3 ? (69,135) : (68,134) } ?? (76,136)
        let colors = ["b93f55", "fc5269", "dd455d", "f65d70"]
        let scale = phase == 1 ? 1 : 0
        poly("642c40",[(x-5-scale,y-3),(x-3,y-5-scale),(x,y-3),(x+2,y-5-scale),(x+5+scale,y-3),
                       (x+5+scale,y),(x,y+6+scale),(x-5-scale,y)])
        poly(colors[phase],[(x-4-scale,y-3),(x-2,y-4-scale),(x,y-2),(x+2,y-4-scale),(x+4+scale,y-3),
                            (x+4+scale,y),(x,y+4+scale),(x-4-scale,y)])
        pixel(x-3,y-3,"ffa8a2")
        for (dx,dy) in [(1,-3),(0,-2),(-1,-1),(0,0),(1,1),(0,2),(-1,3)] { pixel(x+dx,y+dy,"6c3046") }
    }

    func denimGlints(cell: Int?, phase: Int) {
        let c = cell.map { $0 < 3 ? 74 : 80 } ?? 90
        let fac: (Double,Double) = cell.map { $0 < 3 ? (0.43,1.04) : (0.7,0.93) } ?? (1,1)
        let stones = [[(-13,128),(19,135)],[(18,124),(-10,151)],[(9,135),(-20,131)],[(-15,133),(17,142)]]
        for (dx,y) in stones[phase] {
            let x = c + Int((Double(dx)*(dx < 0 ? fac.0 : fac.1)).rounded())
            rect("cde7ea",x-2,y,5,1)
            rect("e6efee",x,y-2,1,5)
            pixel(x,y,"fffbee")
        }
    }
}

private func generateGoldGloves(_ name: String, wardrobe: URL) throws {
    let gloves = try load("Assets/Wardrobe/\(name)-clothes-glove-white.png")
    let gold = [(66,46,31), (129,87,48), (208,161,88), (250,221,153)]
    for y in 0..<gloves.pixelsHigh {
        for x in 0..<gloves.pixelsWide {
            let p = gloves.bitmapData! + y*gloves.bytesPerRow + x*4
            guard p[3] > 0 else { continue }
            let luminance = Int(p[0])*255/Int(p[3])
            let rgb = gold[luminance < 66 ? 0 : luminance < 150 ? 1 : luminance < 225 ? 2 : 3]
            p[0] = UInt8(rgb.0); p[1] = UInt8(rgb.1); p[2] = UInt8(rgb.2)
        }
    }
    let path = wardrobe.appendingPathComponent("\(name)-clothes-glove-gold.png")
    try gloves.representation(using:.png,properties:[:])!.write(to:path)
}

private func generateCollectionLooks() throws {
    let wardrobe = root.appendingPathComponent("Assets/Wardrobe")
    let effects = wardrobe.appendingPathComponent("Looks")
    try FileManager.default.createDirectory(at:effects, withIntermediateDirectories:true)
    let looks = try WardrobeCollection.load(from: wardrobe).flatMap(\.looks)
    precondition(Set(looks.map(\.id)).count == looks.count)
    for name in ["cat", "cat-blink", "cat-entry"] {
        let entry = name == "cat-entry", cells = entry ? 4 : 1
        let base = try load("Assets/\(name).png"), suit = try load("Assets/Wardrobe/\(name)-suit-navy.png")
        try generateGoldGloves(name, wardrobe:wardrobe)
        for look in looks where look.id != "dropout-polo" {
            let layer = renderBody(look, base:base, suit:suit, entry:entry)
            try layer.representation(using:.png, properties:[:])!.write(to:wardrobe.appendingPathComponent("\(name)-clothes-\(look.id).png"))
            guard name != "cat-blink" else { continue }
            for phase in 0..<look.frames { for effect in look.effects {
                let sheet = bitmap(180*cells,220)
                for i in 0..<cells {
                    let canvas = Canvas(image:sheet, offset:180*i), cell: Int? = entry ? i : nil
                    switch (effect,look.id) {
                    case ("eyes","wk-afterhours"): canvas.drawAmberLenses(cell:cell)
                    case ("lights","wk-superbowl"): canvas.rubyGlints(cell:cell,phase:phase)
                    case ("eyes",_): canvas.drawLookEyewear(look.id,cell:cell,phase:phase)
                    case ("lights","ye-glow"): canvas.drawRestingLights(cell:cell,phase:phase)
                    case ("lights","ye-808s"): canvas.heart(cell:cell,phase:phase)
                    case ("lights","ye-met"): canvas.denimGlints(cell:cell,phase:phase)
                    default: preconditionFailure("Unknown stage effect \(look.id) \(effect)")
                    }
                }
                let path = effects.appendingPathComponent("\(name)-\(look.id)-\(effect)-\(phase).png")
                try sheet.representation(using:.png,properties:[:])!.write(to:path)
            } }
        }
    }
}

@main
struct WardrobeGenerator {
    static func main() throws {
        for name in ["cat", "cat-blink", "cat-entry"] { try generateTailoring(for: name) }
        try generateCollectionLooks()
    }
}
