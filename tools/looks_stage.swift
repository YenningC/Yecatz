// Four stage looks drawn on the same 180 × 220 costume grid as the base cat.
extension Canvas {
    func drawStageLook(_ kind: String, center c: Int, side: Bool, cell: Int?) {
        let center = c - (cell == nil ? 0 : 3)
        let far = side ? 0.43 : (cell == nil ? 1.0 : 0.68)
        let near = side ? 0.96 : 1.0
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let flanks: (left: Int, right: Int)
        switch cell {
        case 0?: flanks = (67, 108)
        case 1?: flanks = (71, 110)
        case 2?: flanks = (66, 105)
        case 3?: flanks = (63, 108)
        default: flanks = (60, 120)
        }
        func fabric(_ color: String, _ points: [(Int,Int)]) {
            poly(color, points.map { x,y in
                (center + Int((Double(x) * (x < 0 ? far : near)).rounded()), y)
            })
        }
        func box(_ color: String, _ x: Int, _ y: Int, _ width: Int, _ height: Int) {
            fabric(color,[(x,y),(x+width,y),(x+width,y+height),(x,y+height)])
        }
        func body(_ color: String) {
            rect(color,flanks.left,152,flanks.right-flanks.left,hem-151)
            fabric(color,[(-23,115),(-10,117),(0,120),(12,117),(22,115),(28,128),
                          (24,144),(25,hem),(-24,hem),(-25,142),(-27,129)])
        }
        func paired(_ color: String, _ points: [(Int,Int)]) {
            for dir in [-1,1] { fabric(color, points.map { (dir * $0.0,$0.1) }) }
        }
        func chain(_ y: Int, width: Int, drop: Int) {
            let loop = [(0,y+drop),(3,y+drop),(width-3,y+3),(width,y),(width,y+3),
                        (width-3,y+6),(4,y+drop+3),(0,y+drop+3)]
            paired("855e3b", loop)
            paired("eab766",loop.map { ($0.0,$0.1-1) })
            box("f6db93",-2,y+drop-1,5,2)
        }
        switch kind {
        case "ye-808s":
            body("8c8b90")
            // A low-contrast windowpane check with offset pale threads.
            for dx in stride(from: -21, through: 22, by: 10) {
                box("77767e",dx,122,2,hem-122)
                box("a8a5a6",dx+2,123,1,hem-123)
            }
            for y in stride(from: 128, to: hem, by: 9) {
                box("75747b",-23,y,46,1)
                box("9d9a9d",-23,y+2,46,1)
            }
            fabric("46454c",[(-19,116),(-8,117),(0,120),(12,116),(18,116),(11,135),(0,150),(-10,136)])
            fabric("d9d6d0",[(-14,117),(-5,119),(1,119),(12,117),(9,130),(0,143),(-8,132)])
            fabric("393840",[(-3,121),(1,120),(4,121),(1,125),(3,135),(0,142),(-3,137),(-1,125)])
            paired("57565e",[(15,115),(24,116),(26,123),(19,125),(24,129),(2,148),(9,132)])
            paired("a5a3a4",[(16,117),(23,117),(23,122),(17,125),(21,128),(6,142),(11,131)])
            box("68666c",-1,149,1,hem-149)
            for y in [151,162] { box("45444c",1,y,3,3); box("b8b1aa",1,y,1,1) }
            paired("57545d",[(13,158),(24,157),(24,160),(13,161)])
        case "ye-pastelle":
            let blue = "3869a4", deep = "283e5b", red = "b84446", rib = "324966"
            body(blue)
            // Saturated cherry leather follows each raglan seam onto the upper arm.
            paired("723d4a",[(10,117),(21,115),(30,118),(36,124),(30,132),(22,127),(16,121)])
            paired(red,[(12,117),(21,116),(29,119),(34,124),(30,130),(22,125),(18,120)])
            paired("d5665c",[(20,117),(25,117),(32,122),(29,123),(23,119)])
            fabric("325c93",[(21,137),(25,135),(23,159),(25,hem),(17,hem),(21,154)])
            rect(rib,flanks.left,hem-6,flanks.right-flanks.left,7)
            rect("baada0",flanks.left,hem-4,flanks.right-flanks.left,1)
            paired(deep,[(21,151),(24,152),(13,165),(10,164)])
            paired("afafa4",[(21,152),(23,152),(12,164),(11,163)])
            box(deep,-2,123,4,hem-126)
            box("5885b4",-1,125,2,hem-129)
            for y in stride(from: 128, through: hem-6, by: 9) { box("e6d7b6",-1,y,2,2) }
            paired(deep,[(0,120),(12,116),(18,115),(18,120),(6,125),(0,126)])
            paired("d2c2b0",[(1,121),(15,116),(15,118),(2,124)])
            // An original cream chenille wing patch with an embroidered scarlet centre.
            fabric("243956",[(-21,132),(-13,136),(-8,132),(-8,138),(-14,145),(-19,141)])
            fabric("efe0bc",[(-20,134),(-13,138),(-9,134),(-10,138),(-14,143),(-18,140)])
            fabric(red,[(-17,138),(-14,139),(-13,137),(-12,139),(-14,142)])
        case "ye-runaway":
            body("c04646")
            fabric("9c373e",[(20,120),(25,124),(22,145),(20,156),(24,hem),(16,hem),(17,154)])
            // Long, uninterrupted satin shawl lapels frame a deep black scoop.
            fabric("29242a",[(-16,116),(-5,119),(3,119),(15,116),(13,133),(6,149),
                             (1,156),(-6,145),(-13,130)])
            paired("91333c",[(13,116),(21,116),(24,121),(20,128),(14,143),(1,160),
                              (4,149),(9,135)])
            paired("dc5855",[(14,117),(20,117),(22,120),(17,129),(11,143),(3,153),
                              (8,139)])
            paired("ed7b6c",[(16,118),(20,117),(19,121),(8,146),(10,138)])
            chain(122,width:10,drop:11)
            box("f1cf8d",-1,134,3,5)
            fabric("99353b",[(1,155),(4,151),(5,158),(1,hem),(0,hem)])
            box("582c32",1,156,3,3); box("c77a64",1,156,1,1)
            paired("7f303a",[(12,159),(23,157),(24,159),(12,162)])
            fabric("f0cdc1",[(13,134),(16,132),(18,133),(20,131),(21,133),(20,135),(13,136)])
        case "ye-coachella":
            body("dec8a5")
            // The printed silk uses broad navy scrolls and ochre florets.
            // Draw the motif in pieces so the branches follow the drape of the cloth.
            func sprig(_ x: Int, _ y: Int, _ direction: Int) {
                func printShape(_ color: String, _ points: [(Int,Int)]) {
                    fabric(color,points.map { (x + direction * $0.0,y + $0.1) })
                }
                printShape("404a52",[(-8,5),(-7,1),(-3,-2),(1,-3),(4,-6),(4,-1),
                                    (1,0),(-3,0),(-6,3),(-4,5),(0,4),(-1,7),(-5,8)])
                printShape("748487",[(-2,1),(1,-3),(4,-4),(2,0)])
                printShape("485358",[(-4,-1),(-7,-2),(-9,-5),(-6,-5),(-4,-3)])
                printShape("b7834f",[(1,-6),(3,-8),(5,-7),(7,-8),(9,-5),(7,-3),(4,-3),(3,-1),(1,-3)])
                printShape("efcb87",[(4,-6),(6,-6),(7,-5),(5,-4),(4,-4)])
            }
            sprig(-15,133,1); sprig(15,134,-1)
            sprig(-9,150,-1); sprig(17,153,1)
            sprig(-17,hem-8,1); sprig(5,hem-9,-1)
            // The repeat continues onto the sleeves and turns with the swinging arm.
            let shoulderSprigs: [(Int,Int,Int)]
            switch cell {
            case 0?: shoulderSprigs = [(111,133,1)]
            case 1?: shoulderSprigs = [(110,131,1)]
            case 2?: shoulderSprigs = [(114,138,1)]
            case 3?: shoulderSprigs = [(116,138,1)]
            default: shoulderSprigs = [(54,141,-1),(125,141,1)]
            }
            for (x, y, direction) in shoulderSprigs {
                func sleeve(_ color: String, _ points: [(Int,Int)]) {
                    poly(color, points.map { (x + direction * $0.0,y + $0.1) })
                }
                sleeve("46525a",[(-4,-4),(-1,-3),(1,0),(4,1),(5,4),(2,3),(-1,2),(-2,-1)])
                sleeve("687875",[(-1,1),(2,2),(1,5),(-3,7),(-1,4)])
                sleeve("b7834f",[(1,-5),(4,-4),(5,-2),(3,0),(0,-1),(-1,-3)])
            }
            // A dark undershirt and small necklace sit inside the open camp collar.
            fabric("3d3738",[(-14,116),(-4,119),(3,119),(14,116),(10,130),(2,144),
                             (-4,137),(-10,127)])
            chain(121,width:9,drop:8)
            paired("8d7e6c",[(13,116),(22,117),(20,123),(13,128),(8,139),(7,131),(10,122)])
            paired("f0dbb6",[(13,117),(19,118),(18,121),(12,127),(9,134),(10,126)])
            fabric("ac987e",[(1,143),(4,139),(3,157),(6,hem),(3,hem),(1,158)])
            for y in stride(from: 147, to: hem-2, by: 9) { box("655a50",2,y,2,2) }
        default: preconditionFailure("Unknown stage look: " + kind)
        }
    }
}
