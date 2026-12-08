// Two different shoulder and collar cuts on the existing Yecatz walk cycle.
extension Canvas {
    func drawRockyTailored(_ kind: String, center c: Int, side: Bool, cell: Int?) {
        let center = c - (cell == nil ? 0 : 3)
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let waist: (left: Int, right: Int)
        let cuffs: [(x: Int, y: Int, tilt: Int)]
        let creases: [(top: Int, toe: Int, bottom: Int)]
        switch cell {
        case 0?:
            waist = (67,108); cuffs = [(52,144,5),(122,151,-4)]
            creases = [(80,64,188),(97,109,192)]
        case 1?:
            waist = (71,110); cuffs = [(56,139,5),(119,149,-4)]
            creases = [(82,70,190),(98,108,191)]
        case 2?:
            waist = (66,105); cuffs = [(56,155,0),(112,155,1)]
            creases = [(78,78,193),(97,99,193)]
        case 3?:
            waist = (63,108); cuffs = [(53,155,0),(116,155,0)]
            creases = [(76,76,193),(98,99,193)]
        default:
            waist = (60,120); cuffs = [(51,159,0),(128,159,0)]
            creases = [(73,70,197),(106,109,197)]
        }
        let far = side ? 0.45 : (cell == nil ? 1.0 : 0.70)
        func xPos(_ x: Int) -> Int {
            center + Int((Double(x) * (x < 0 ? far : 1)).rounded())
        }
        func piece(_ color: String, _ points: [(Int,Int)]) {
            poly(color, points.map { (xPos($0.0),$0.1) })
        }
        func symmetrical(_ color: String, _ points: [(Int,Int)]) {
            for dir in [-1,1] { piece(color, points.map { (dir * $0.0, $0.1) }) }
        }
        let pink = kind == "rocky-pink"
        let base = pink ? "e8b0a7" : "34363b"
        rect(base,waist.left,150,waist.right-waist.left,hem-149)
        piece(base,[(-23,115),(-11,117),(0,120),(13,117),(21,115),(27,127),
                    (24,148),(25,hem),(-24,hem),(-25,145),(-27,130)])

        if pink {
            // A long blush dinner jacket hangs open below the waist. The shirt
            // is deliberately off-white so the pink satin lapels stay legible.
            piece("bb837e",[(-14,116),(-3,119),(9,117),(14,115),(10,137),(3,152),
                            (5,163),(12,hem),(2,hem),(-6,165),(-11,143)])
            piece("eadcd1",[(-12,116),(-2,119),(9,117),(12,116),(9,133),(4,147),
                            (5,159),(-4,159),(-9,143)])
            piece("fff4e5",[(-11,117),(-4,119),(2,120),(0,130),(-1,147),(-4,148),(-8,137)])
            piece("d2bfb7",[(3,121),(6,119),(4,131),(5,145),(3,150),(2,136)])
            // Pearl drops cast a shadow against the tall, soft collar.
            for (x,y) in [(-8,121),(-6,124),(-3,126),(0,127),(3,127),(6,125),(8,122)] {
                rect("b6a3a0",xPos(x)-1,y,3,3)
                rect("fffae7",xPos(x)-1,y-1,2,2)
            }
            symmetrical("b37879",[(16,116),(24,117),(20,126),(16,129),(21,128),(17,135),
                                   (6,149),(0,160),(4,146),(11,129)])
            symmetrical("f1c4b6",[(16,117),(22,118),(17,127),(14,131),(19,130),(15,136),
                                   (4,151),(7,141),(11,130)])
            symmetrical("f6d6c5",[(16,117),(20,118),(15,126),(12,132),(10,134),(12,128)])
            symmetrical("c68f8a",[(12,157),(24,155),(23,159),(12,161)])
            symmetrical("efc3b5",[(13,157),(23,156),(21,158),(13,159)])
            piece("9e696e",[(-2,157),(1,157),(2,159),(0,161),(-3,160)])
            piece("c18a85",[(-2,162),(-1,161),(-4,hem-2),(-8,hem),(-6,hem-5)])
            piece("cb9590",[(3,157),(5,157),(8,hem-5),(12,hem),(8,hem),(4,hem-6)])
            for (x,y,tilt) in cuffs {
                // Flared white shirt cuffs tilt with the two swinging forearms.
                poly("bfa39c",[(x-6,y-2-tilt),(x+6,y-2+tilt),(x+6,y+4+tilt),(x-6,y+4-tilt)])
                poly("faf0e0",[(x-6,y-1-tilt),(x+6,y-1+tilt),(x+6,y+2+tilt),(x-6,y+3-tilt)])
                pixel(x+3,y+tilt/2,"bda89c")
            }
            for (top,toe,bottom) in creases {
                poly("bc8785",[(top,hem+1),(top+2,hem+2),(toe+1,bottom-5),(toe+4,bottom-3),
                               (toe-3,bottom-2),(toe,bottom-6)])
                poly("efbbb0",[(top+2,hem+2),(top+3,hem+2),(toe+3,bottom-7),(toe+1,bottom-5)])
            }
        } else {
            // The buttoned Western denim shirt fits close to the body. A thin
            // band of ivory rollneck remains visible above its pointed collar.
            piece("aba7a4",[(-15,115),(-4,118),(4,118),(16,115),(10,125),(0,130),(-10,126)])
            piece("f3ede1",[(-14,115),(-4,118),(3,119),(14,116),(9,123),(0,127),(-8,125)])
            piece("d4d0c6",[(-10,121),(-1,123),(8,121),(7,123),(0,125),(-7,123)])
            symmetrical("23242a",[(13,116),(21,117),(24,123),(19,123),(11,132),(2,127)])
            symmetrical("4e535a",[(14,117),(20,118),(21,121),(17,123),(11,130),(5,127)])
            symmetrical("95918b",[(12,128),(18,122),(20,122),(12,130)])
            // Flat-felled shoulder yokes meet the patch pockets below. Short
            // glints of thread suggest double-needle topstitching at 1×.
            symmetrical("26282e",[(8,135),(16,133),(25,128),(26,131),(18,135),(8,137)])
            symmetrical("858480",[(9,135),(17,133),(24,129),(24,130),(16,135),(9,136)])
            symmetrical("25262c",[(8,138),(22,136),(22,150),(16,154),(8,152)])
            symmetrical("43454b",[(9,138),(21,137),(21,149),(16,152),(9,150)])
            symmetrical("65676a",[(9,138),(22,136),(21,140),(16,144),(9,141)])
            symmetrical("a8a397",[(10,140),(16,142),(20,139),(20,140),(16,144),(10,142)])
            for d in [-1,1] {
                pixel(xPos(d*16),140,"d6d0bd")
                for y in [145,148] { pixel(xPos(d*20),y,"8d8b86") }
            }
            piece("25262b",[(-2,127),(2,127),(4,hem-5),(-1,hem-5)])
            piece("596068",[(-2,128),(0,128),(1,hem-5),(-1,hem-5)])
            for y in stride(from: 131, through: hem-8, by: 8) {
                rect("1f2026",xPos(1),y,3,3)
                rect("bfbcaf",xPos(1),y,2,2)
            }
            rect("25242a",waist.left,hem-5,waist.right-waist.left,5)
            rect("696866",waist.left+2,hem-5,waist.right-waist.left-4,1)
            rect("b0aba1",xPos(-3),hem-5,5,4)
            rect("3b3b40",xPos(-2),hem-4,2,2)
            for (x,y,tilt) in cuffs {
                poly("313239",[(x-6,y-4-tilt),(x+6,y-4+tilt),(x+6,y+3+tilt),(x-6,y+3-tilt)])
                poly("8c8a82",[(x-5,y-4-tilt),(x+5,y-4+tilt),(x+5,y-3+tilt),(x-5,y-3-tilt)])
                pixel(x+2,y,"c4c0b6")
            }
            for (top,toe,bottom) in creases {
                poly("57585c",[(top-3,hem+1),(top-2,hem+2),(toe-2,bottom-2),(toe-4,bottom-2)])
            }
        }
    }
}
