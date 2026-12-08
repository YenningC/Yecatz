// Early-era silhouettes: military twill, varsity leather, a satin flight jacket
// and a cross worn over black leather. All measurements use the walk-cycle grid.
extension Canvas {
    func drawWeekndEarly(_ id: String, center c: Int, side: Bool, cell: Int?) {
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let cx = c - (cell == nil ? 0 : 3)
        let far = side ? 0.44 : (cell == nil ? 1.0 : 0.69)
        let waist: (Int,Int)
        let sleeves: [(shoulder: (Int,Int), cuff: (Int,Int))]
        switch cell {
        case 0?:
            waist = (67,108); sleeves = [((71,123),(48,144)),((106,120),(129,150))]
        case 1?:
            waist = (71,110); sleeves = [((72,122),(51,139)),((105,120),(125,149))]
        case 2?:
            waist = (66,105); sleeves = [((69,122),(59,156)),((106,121),(118,154))]
        case 3?:
            waist = (63,108); sleeves = [((66,122),(56,156)),((109,121),(120,154))]
        default:
            waist = (60,120); sleeves = [((62,120),(51,158)),((118,120),(129,158))]
        }
        func x(_ relative: Int) -> Int {
            cx + Int((Double(relative) * (relative < 0 ? far : 1)).rounded())
        }
        func front(_ color: String, _ points: [(Int,Int)]) {
            poly(color, points.map { (x($0.0),$0.1) })
        }
        func paired(_ color: String, _ points: [(Int,Int)]) {
            for d in [-1,1] { front(color,points.map { (d * $0.0,$0.1) }) }
        }
        func band(_ color: String, _ edge: String, _ height: Int) {
            rect(color,waist.0,hem-height+1,waist.1-waist.0,height)
            rect(edge,waist.0+1,hem-height+1,waist.1-waist.0-2,1)
        }
        let base: String
        switch id {
        case "wk-trilogy": base = "717356"
        case "wk-kissland": base = "388260"
        case "wk-hills": base = "45464c"
        case "wk-starboy": base = "302e35"
        default: preconditionFailure("Unknown early Weeknd look")
        }
        rect(base,waist.0,151,waist.1-waist.0,hem-150)
        front(base,[(-23,115),(-8,118),(0,119),(10,117),(21,115),(28,127),
                    (23,146),(25,hem),(-24,hem),(-25,143),(-27,129)])
        // Sleeve details stay in sleeve coordinates as the forearm swings.
        for (shoulder,cuff) in sleeves {
            let dx = Double(cuff.0-shoulder.0), dy = Double(cuff.1-shoulder.1)
            let length = (dx*dx+dy*dy).squareRoot()
            func sleeve(_ color: String, _ p: [(Int,Int)]) {
                poly(color,p.map { along,across in
                    let a = Double(along)/100, b = Double(across)/length
                    return (shoulder.0+Int((a*dx+b*dy).rounded()),shoulder.1+Int((a*dy-b*dx).rounded()))
                })
            }
            switch id {
            case "wk-trilogy":
                sleeve("45493c",[(13,-5),(17,0),(27,-1),(32,3),(45,3),(41,0),(33,-1),(29,-6)])
                sleeve("ac9270",[(44,-7),(52,-5),(59,-1),(68,-1),(68,-4),(57,-6)])
                sleeve("393b34",[(65,5),(67,0),(75,-3),(84,-1),(87,-4),(90,-3),(86,2),(77,3),(74,6)])
                sleeve("696b52",[(88,-7),(88,7),(99,7),(99,-7)])
            case "wk-kissland":
                sleeve("529574",[(17,-5),(24,-1),(46,1),(53,3),(50,-1),(35,-4)])
                sleeve("265c4d",[(62,3),(67,6),(76,5),(83,1),(78,1),(72,3)])
                sleeve("28483d",[(88,-7),(88,7),(100,7),(100,-7)])
                sleeve("c4d0ae",[(91,-7),(91,7),(94,7),(94,-7)])
            case "wk-hills":
                sleeve("5e6066",[(15,-5),(20,-2),(30,-1),(41,3),(39,0),(32,-2),(24,-6)])
                sleeve("383940",[(50,-5),(57,-1),(65,2),(64,4),(54,0),(52,-2)])
                sleeve("737074",[(56,-3),(62,-1),(69,-1),(67,-3),(62,-2)])
                sleeve("313237",[(89,-8),(89,8),(100,7),(100,-7)])
            default:
                sleeve("4d4952",[(13,-5),(22,-2),(38,-1),(50,3),(46,-1),(35,-3),(22,-5)])
                sleeve("77717b",[(20,-5),(26,-3),(32,-2),(30,-4)])
                sleeve("232229",[(90,-6),(90,6),(100,7),(100,-7)])
            }
        }
        switch id {
        case "wk-trilogy":
            // Discrete terraced patches keep the woodland pattern readable at
            // actual desktop size. Two patch pockets sit over the printed cloth.
            func camouflage(_ color: String, _ dx: Int, _ y: Int, _ flip: Int) {
                let shape = [(-9,-3),(-4,-3),(-3,-5),(2,-4),(3,-1),(8,-1),(10,1),
                             (5,2),(3,5),(-1,4),(-2,2),(-6,2),(-8,0)]
                front(color,shape.map { (dx+flip*$0.0,y+$0.1) })
            }
            for (dx,y,d) in [(-13,124,1),(14,130,-1),(-15,144,-1),(13,154,1),(-16,hem-7,1)] {
                camouflage("a59270",dx,y,d)
                camouflage("464a3e",dx+3*d,y+4,-d)
            }
            camouflage("403f34",16,hem-9,1)
            front("2d2e2d",[(-13,117),(-5,118),(1,120),(12,117),(11,132),(7,149),(6,hem),
                           (-6,hem),(-5,148),(-10,134)])
            paired("515545",[(10,117),(21,116),(23,121),(16,123),(10,135),(7,128)])
            paired("919171",[(12,117),(20,117),(20,120),(14,123),(10,131),(9,128)])
            paired("444b3c",[(10,139),(23,137),(24,151),(13,155),(10,152)])
            paired("797c5f",[(11,140),(22,139),(22,150),(13,153),(11,151)])
            paired("565c48",[(10,139),(23,137),(23,142),(16,146),(10,143)])
            paired("a69c79",[(11,139),(22,138),(20,140),(12,141)])
            for d in [-1,1] {
                rect("494738",x(d*17),141,2,2)
                front("5b5d48",[(d*10,157),(d*23,156),(d*21,160),(d*11,161)])
            }
        case "wk-kissland":
            // Adapt the forest-green anniversary varsity and its chenille
            // patches; the little X and O form a single readable chest badge.
            front("253c34",[(-19,115),(-6,118),(0,120),(8,118),(18,115),(16,122),
                            (7,127),(-2,129),(-12,125)])
            front("b7c7a9",[(-17,116),(-6,120),(0,122),(9,120),(17,117),(15,120),
                            (6,124),(0,125),(-9,122)])
            front("274e40",[(-2,127),(2,125),(3,hem-4),(-2,hem-4)])
            front("66a17c",[(-1,128),(0,127),(1,hem-4),(-1,hem-4)])
            band("294d40","204838",7)
            rect("b8c6aa",waist.0+1,hem-4,waist.1-waist.0-2,2)
            for y in stride(from:131,through:hem-9,by:8) { rect("d3cbb0",x(1),y,2,2) }
            paired("245044",[(12,157),(23,150),(24,153),(13,161)])
            paired("a6bd9d",[(13,157),(22,152),(22,153),(13,159)])
            let glyphs = ["1000111101","0101001001","0010001001","0101001001","1000111111"]
            for (row,line) in glyphs.enumerated() {
                for (col,bit) in line.enumerated() where bit == "1" {
                    let x0 = 9+col
                    front("ebdfbd",[(x0,132+row*2),(x0+1,132+row*2),(x0+1,134+row*2),(x0,134+row*2)])
                }
            }
            front("253f37",[(-21,131),(-15,129),(-10,132),(-11,139),(-16,142),(-21,138)])
            front("d6d3aa",[(-20,132),(-15,131),(-11,133),(-13,137),(-16,139),(-19,137)])
            front("53916f",[(-18,133),(-12,133),(-15,136),(-17,136)])
        case "wk-hills":
            // A dull shine runs across the gathers of the flight jacket; its
            // front is a narrow, continuous zipper above the elastic waistband.
            front("24252b",[(-19,115),(-4,119),(3,120),(18,115),(16,123),(4,128),(-4,128),(-14,123)])
            front("53535b",[(-16,117),(-7,120),(2,123),(13,119),(16,117),(13,121),(2,126),(-7,123)])
            paired("515259",[(9,130),(17,125),(25,125),(23,129),(16,130),(9,134)])
            paired("5e5e66",[(11,134),(21,130),(24,131),(18,133),(14,134)])
            paired("3b3c42",[(9,145),(16,147),(23,146),(21,150),(15,151)])
            paired("292b33",[(12,154),(23,146),(25,149),(13,159)])
            paired("686970",[(13,154),(24,147),(22,150),(14,156)])
            band("2c2e33","525258",7)
            for off in stride(from:3, to:waist.1-waist.0-2, by:4) {
                rect("393b41",waist.0+off,hem-4,1,4)
            }
            front("24242a",[(-2,126),(2,126),(2,hem),(-2,hem)])
            rect("828187",x(0),128,1,hem-127)
            rect("bba99d",x(0),130,3,5)
            front("787074",[(16,162),(22,160),(23,161),(15,164),(11,164)])
        case "wk-starboy":
            // The black T-shirt leaves space for the iced cross. Cool facets
            // and a warm edge keep the leather distinct from the satin bomber.
            front("201f25",[(-15,116),(-4,120),(4,119),(15,116),(12,130),(10,155),
                            (12,hem),(-10,hem),(-8,150),(-11,132)])
            paired("5a555f",[(13,116),(23,116),(24,120),(17,124),(11,131),(7,140),(8,128)])
            paired("3a373e",[(15,117),(21,117),(21,120),(16,122),(10,132),(11,125)])
            paired("7a7880",[(10,132),(12,131),(10,148),(11,hem),(9,hem),(8,149)])
            paired("504b54",[(15,151),(23,146),(23,149),(15,154)])
            paired("a09b9f",[(16,151),(22,147),(22,148),(16,152)])
            paired("514a52",[(12,167),(17,165),(22,161),(22,163),(17,167),(12,168)])
            paired("b1adb5",[(9,121),(10,121),(7,130),(2,136),(0,137),(0,135),(5,130)])
            rect("9c959f",x(-1),135,3,13)
            rect("c8c5c8",x(-5),138,x(5)-x(-5)+1,3)
            rect("ebe9df",x(-1),135,2,12)
            rect("faf4e9",x(-4),138,max(1,x(3)-x(-4)),1)
            pixel(x(0),136,"ffffff")
        default: break
        }
    }
}
