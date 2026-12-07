// Stage clothes, lenses and illuminated gloves use the pet's 180 × 220 pose grid.
import AppKit

extension Canvas {
    func drawLightLook(_ kind: String, center c: Int, side: Bool, cell: Int?) {
        let center = cell == nil ? c : c - 3
        let far = side ? 0.42 : (cell == nil ? 1.0 : 0.70)
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        func panel(_ color: String, _ points: [(Int,Int)]) {
            poly(color,points.map { x,y in
                (center + (x < 0 ? Int((far * Double(x)).rounded()) : x), y)
            })
        }
        let torso: (Int, Int)
        switch cell {
        case 0?: torso = (67,108)
        case 1?: torso = (71,110)
        case 2?: torso = (66,105)
        case 3?: torso = (63,108)
        default: torso = (60,120)
        }
        let base: String
        switch kind {
        case "ye-stronger": base = "d8d0b9"
        case "ye-glow": base = "242831"
        case "ye-donda": base = "c73339"
        default: return
        }
        if kind == "ye-donda" {
            // Inflate the sleeves along their own shoulder-to-cuff axes, so the
            // padded chambers rotate with each stride rather than across the arms.
            typealias Sleeve = (Int, Int, Int, Int)
            let sleeves: [Sleeve]
            switch cell {
            case 0?: sleeves = [(71,123,48,144),(106,120,129,150)]
            case 1?: sleeves = [(72,122,51,139),(105,120,125,149)]
            case 2?: sleeves = [(69,122,59,156),(106,121,118,154)]
            case 3?: sleeves = [(66,122,56,156),(109,121,120,154)]
            default: sleeves = [(62,120,51,158),(118,120,129,158)]
            }
            for (sx,sy,ex,ey) in sleeves {
                let dx = Double(ex-sx), dy = Double(ey-sy)
                let length = hypot(dx,dy)
                func chamber(_ color: String, _ points: [(Int,Int)]) {
                    poly(color,points.map { along, across in
                        let t = Double(along)/100, w = Double(across)/length
                        return (sx + Int((dx*t+dy*w).rounded()),sy + Int((dy*t-dx*w).rounded()))
                    })
                }
                chamber("652631",[(0,-3),(0,3),(9,7),(21,9),(34,10),(45,9),
                                  (53,11),(65,12),(75,10),(83,11),(94,9),(100,7),
                                  (100,-7),(92,-9),(75,-9),(64,-10),(39,-9),(17,-7)])
                chamber("cf363e",[(3,-3),(3,3),(14,7),(34,9),(44,8),(54,10),
                                  (65,11),(76,9),(83,10),(94,8),(97,6),(97,-6),
                                  (89,-8),(64,-9),(40,-8),(16,-6)])
                chamber("db4144",[(15,-5),(15,5),(23,7),(37,8),(41,7),(29,5),(25,-4)])
                for t in [45,74] {
                    chamber("a32934",[(t-5,-8),(t,-4),(t+3,2),(t,9),(t+5,9),(t+9,2),(t+6,-4),(t,-8)])
                }
            }
            // Mark just the padded sleeve silhouette as eligible to extend beyond
            // the original jacket. Later chest panels overwrite this coverage.
            for y in 120...158 { for x in 28..<152 {
                let alpha = image.bitmapData! + y*image.bytesPerRow + (offset+x)*4 + 3
                if alpha.pointee != 0 { alpha.pointee = 254 }
            } }
        }
        rect(base,torso.0,149,torso.1-torso.0,hem-148)
        panel(base,[(-27,117),(-15,115),(0,118),(18,115),(28,120),(31,130),
                    (26,147),(24,hem),(-23,hem),(-27,145)])
        switch kind {
        case "ye-stronger":
            // Bone-coloured bomber, with contrasting ribbed collar and hem,
            // a dark undershirt, and parallel topstitching on the shoulder yoke.
            panel("373236",[(-17,115),(-5,117),(5,117),(18,115),(10,126),(3,143),
                            (1,152),(-5,142),(-10,126)])
            panel("47414a",[(-7,119),(1,120),(12,117),(7,124),(-3,127)])
            panel("494348",[(-25,115),(-18,115),(-9,121),(-5,132),(-3,142),
                            (-8,134),(-15,124),(-25,120)])
            panel("514b4c",[(18,115),(24,115),(22,120),(12,126),(4,139),(1,148),
                           (1,138),(8,123)])
            panel("f2e8cd",[(-25,122),(-14,130),(-6,139),(-9,138),(-18,132),(-25,129)])
            panel("8b837b",[(7,134),(16,126),(27,124),(30,127),(20,129),(8,137)])
            panel("eee5d0",[(8,134),(17,126),(27,125),(27,127),(19,128)])
            panel("a99c8c",[(-23,144),(-19,150),(-16,160),(-20,157)])
            panel("af9f8f",[(28,144),(24,158),(21,164),(21,152)])
            for d in [-1,1] {
                panel("847e74",[(d*22,150),(d*17,153),(d*12,160),(d*14,161),(d*21,155)])
                panel("f2e6c8",[(d*21,152),(d*16,156),(d*14,159),(d*16,159)])
            }
            rect("8d887d",torso.0,hem-5,torso.1-torso.0,5)
            rect("bcb5a1",torso.0+1,hem-4,torso.1-torso.0-2,2)
            panel("827d76",[(0,144),(3,139),(3,hem),(0,hem)])
            rect("f4efe2",center+1,144,1,hem-144)
            rect("514c4b",center+1,141,3,5)
            pixel(center+1,141,"ede6d5")
        case "ye-glow":
            // A vented stage jacket: asymmetric armoured yoke above a ribbed
            // flexible abdomen. The small readout echoes the red lens array.
            panel("171a22",[(-24,116),(-13,116),(0,120),(16,115),(24,117),(21,125),
                            (11,130),(-1,133),(-16,129),(-25,124)])
            panel("3d4550",[(-23,117),(-15,116),(-7,122),(1,124),(11,122),(18,117),
                            (24,117),(20,123),(8,127),(-1,129),(-15,125)])
            panel("151820",[(-26,130),(-15,131),(-4,135),(10,130),(26,124),(29,129),(17,140),
                            (5,143),(-1,148),(-15,142),(-25,139)])
            panel("49515e",[(-26,129),(-16,130),(-3,134),(8,132),(22,125),(27,126),
                            (22,132),(8,138),(-2,141),(-14,137),(-25,135)])
            panel("333946",[(-23,135),(-14,137),(-2,141),(5,140),(2,144),(-4,146),(-15,141)])
            panel("87909b",[(6,136),(21,130),(24,128),(21,132),(8,137)])
            for y in stride(from: 149, through: hem-7, by: 6) {
                panel("343a43",[(-17,y-2),(-5,y),(8,y),(17,y-3),(14,y),(7,y+2),(-6,y+2),(-17,y)])
            }
            panel("171a22",[(20,143),(24,138),(21,164),(18,hem),(16,hem)])
            panel("505965",[(20,145),(22,143),(19,163),(17,167)])
            rect("171920",torso.0,hem-3,torso.1-torso.0,3)
            panel("1a1b23",[(6,140),(15,137),(15,141),(7,143)])
            rect("b93246",center+8,140,3,1)
            pixel(center+12,139,"ff8a84")
        default:
            // A rounded down jacket. Broad baffles curve across the chest, with
            // no zipper hardware interrupting the red nylon.
            panel("892731",[(-23,117),(-15,115),(-2,119),(7,118),(17,115),(23,116),
                            (21,126),(11,134),(9,141),(3,144),(-6,137),(-16,132)])
            panel("331f28",[(-14,116),(-5,118),(6,118),(15,116),(10,127),(6,134),
                            (3,139),(-2,135),(-8,126)])
            panel("f25952",[(-24,119),(-19,115),(-14,117),(-6,129),(1,140),
                            (-7,137),(-19,129),(-25,125)])
            panel("e74846",[(15,117),(22,115),(26,119),(23,126),(13,135),(7,144),(5,140),(10,126)])
            for (row,y) in [139,154,hem-8].enumerated() {
                let drop = row == 0 ? 5 : 3
                panel("a42b34",[(-26,y-4),(-14,y),(0,y+drop),(11,y+drop-1),(25,y-4),
                                (24,y-1),(12,y+drop+2),(0,y+drop+2),(-16,y+2),(-25,y-1)])
                panel("e94b49",[(-24,y+1),(-15,y+4),(-2,y+drop+4),(-12,y+drop+5),(-22,y+4)])
                panel("d94241",[(9,y+drop+2),(22,y+1),(20,y+4),(11,y+drop+4)])
            }
            panel("a42a32",[(5,139),(9,135),(9,149),(7,162),(7,hem),(4,hem)])
            rect("972b35",torso.0+1,hem-2,torso.1-torso.0-2,2)
            // Small crescent highlights on the shoulder caps locate the puff
            // even in the stride where the two sleeves swing in opposite directions.
            let nearShoulder = cell == nil ? 117 : (cell == 3 ? 112 : 106)
            poly("e94947",[(nearShoulder-3,119),(nearShoulder+1,118),(nearShoulder+6,122),
                           (nearShoulder+10,128),(nearShoulder+6,126),(nearShoulder+2,122)])
            let sleeveX = cell == nil ? 126 : (cell == 0 ? 123 : (cell == 1 ? 120 : 116))
            poly("ab2c35",[(sleeveX-5,139),(sleeveX-1,142),(sleeveX+5,142),
                           (sleeveX+7,140),(sleeveX+7,143),(sleeveX,145),(sleeveX-5,143)])
        }
    }

    func drawLookEyewear(_ kind: String, cell: Int?, phase: Int) {
        guard kind == "ye-stronger" || kind == "ye-glow" else { return }
        let side = cell.map { $0 < 3 } ?? false
        let near = side ? (56,30) : (cell == nil ? (98,34) : (77,31))
        let far = cell == nil ? (47,35) : (45,20)
        let white = kind == "ye-stronger"
        let temple = side ? 111 : (cell == nil ? 136 : 116)
        let bridge = white ? "e4e1d4" : "27292f"
        // Temple bar tapers toward the ear; side poses present a single lens.
        poly(white ? "a6a7a1" : "18191f",[(near.0+near.1-3,65),(temple,65),(temple,68),(near.0+near.1-4,71)])
        rect(bridge,near.0+near.1-3,65,temple-near.0-near.1+3,2)
        if !side {
            poly(bridge,[(far.0+far.1-3,66),(near.0+2,66),(near.0+2,70),(near.0,71),
                         (near.0-3,69),(far.0+far.1,69),(far.0+far.1-2,71)])
        }
        for (x,w) in (side ? [near] : [far,near]) {
            if white {
                // Open slots show the cat's own eye or blink between ivory slats.
                let shade = "b6b7af", rim = "f4f2e4"
                poly(shade,[(x,64),(x+3,66),(x+4,75),(x+7,80),(x+w-8,80),
                            (x+w-5,76),(x+w-2,65),(x+w,64),(x+w-1,71),(x+w-4,79),
                            (x+w-7,83),(x+5,83),(x+2,79)])
                poly(rim,[(x,64),(x+w,64),(x+w-1,68),(x+1,68)])
                for (y,inset) in [(70,1),(74,2),(78,3)] {
                    rect(shade,x+inset,y+1,w-2*inset,2)
                    rect(rim,x+inset,y,w-2*inset,2)
                }
                rect("dedcd0",x+6,81,w-12,1)
            } else {
                poly("15141b",[(x,65),(x+w,65),(x+w-2,75),(x+w-6,82),(x+6,82),(x+2,78)])
                poly("2b2731",[(x+2,67),(x+w-3,67),(x+w-4,72),(x+w-8,79),(x+7,79),(x+4,76)])
                rect("4c4953",x+3,67,w-7,1)
                let emitters = (w-9)/4
                let active = phase % 4 * max(1, emitters-1) / 3
                for i in 0..<emitters {
                    let red = i == active ? "ffe4cf" : (abs(i-active) == 1 ? "ff3850" : "a52c42")
                    rect("672332",x+5+i*4,71,3,5)
                    rect(red,x+5+i*4,72,2,3)
                }
            }
        }
    }

    // The tailored black-glove sprites already isolate both paws, including
    // the narrow far hand in the last two entry poses. Use that silhouette as
    // a stencil so the LED islands never land on a shirt cuff or float in air.
    private static let standingGloves = try! load("Assets/Wardrobe/cat-clothes-glove-black.png")
    private static let entryGloves = try! load("Assets/Wardrobe/cat-entry-clothes-glove-black.png")

    func drawRestingLights(cell: Int?, phase: Int) {
        let mask = cell == nil ? Self.standingGloves : Self.entryGloves
        let n = cell == nil ? 1 : 4
        let left = (cell ?? 0) * mask.pixelsWide / n
        let anchors: [(Int,Int)]
        switch cell {
        case 0?: anchors = [(45,150),(132,161)]
        case 1?: anchors = [(49,145),(128,160)]
        case 2?: anchors = [(58,165),(115,165)]
        case 3?: anchors = [(55,165),(117,165)]
        default: anchors = [(51,170),(128,170)]
        }
        for y in 135...178 { for x in 34...147 {
            let sx = left + (2*x+1)*mask.pixelsWide/(360*n)
            let sy = (2*y+1)*mask.pixelsHigh/440
            let p = mask.bitmapData! + sy*mask.bytesPerRow + sx*4
            guard p[3] >= 96 else { continue }
            let anchor = anchors[x < 90 ? 0 : 1]
            let dx = x-anchor.0, dy = y-anchor.1
            let tint: String
            if (-3...3).contains(dx), (0...2).contains(dy) {
                let active = [0,1,2,1][phase % 4]
                let stripe = (dx+3)/3
                tint = stripe == active ? (dy == 1 ? "ffe4cf" : "ff3850") : "953547"
            } else if (dx == -3 || dx == 0 || dx == 3) && dy == 4 {
                tint = phase == 3 ? "ff555b" : "a1364a"
            } else {
                tint = p[0] > 48 ? "373943" : "26262e"
            }
            pixel(x,y,tint)
        } }
    }
}
