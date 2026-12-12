// The walking sprite turns in four poses. Project the fronts around the
// button line and place the cuffs independently on the swinging sleeves.
struct NightOutfit {
    typealias Point = (Int, Int)
    private let canvas: Canvas
    private let seam: Int
    private let farScale: Double
    private let nearScale: Double
    private let hem: Int
    private let waist: Range<Int>
    private let cuffs: [(x: Int, y: Int, tilt: Int)]

    init(canvas: Canvas, center: Int, cell: Int?) {
        self.canvas = canvas
        seam = center - (cell == nil ? 0 : 2)
        farScale = cell.map { $0 == 3 ? 0.70 : 0.44 } ?? 1
        nearScale = cell.map { $0 == 3 ? 1.06 : 1.12 } ?? 1
        hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        switch cell {
        case 0?: waist = 67..<108; cuffs = [(52,144,5), (122,151,-4)]
        case 1?: waist = 71..<110; cuffs = [(56,139,5), (119,149,-4)]
        case 2?: waist = 66..<105; cuffs = [(56,155,0), (112,155,1)]
        case 3?: waist = 63..<108; cuffs = [(53,155,0), (116,155,0)]
        default: waist = 60..<120; cuffs = [(51,159,0), (128,159,0)]
        }
    }

    private func x(_ offset: Int) -> Int {
        seam + Int((Double(offset) * (offset < 0 ? farScale : nearScale)).rounded())
    }

    private func front(_ color: String, _ points: [Point]) {
        canvas.poly(color, points.map { (x($0.0), $0.1) })
    }

    private func pair(_ color: String, _ points: [Point]) {
        front(color, points)
        front(color, points.map { (-$0.0, $0.1) })
    }

    private func band(_ color: String, _ y: Int, _ height: Int) {
        canvas.rect(color, waist.lowerBound, y, waist.count, height)
    }

    private func wrists(_ color: String, _ start: Int, _ end: Int) {
        for (cx, cy, slope) in cuffs {
            canvas.poly(color, [(cx-6,cy+start-slope), (cx+6,cy+start+slope),
                                (cx+6,cy+end+slope), (cx-6,cy+end-slope)])
        }
    }

    private func button(_ offset: Int, _ y: Int, _ ink: String, _ enamel: String) {
        canvas.rect(ink, x(offset)-1, y-1, 4, 4)
        canvas.rect(enamel, x(offset), y-1, 2, 2)
        canvas.pixel(x(offset), y-1, "f4d9a4")
    }

    func draw(_ look: WardrobeLook) {
        let body = look.fabric
        // Cover both original pocket flaps and the tie before adding new seams.
        band(body, 150, hem-149)
        front(body, [(-22,115),(-6,118),(6,118),(22,115),(28,128),(25,149),
                     (26,hem),(-26,hem),(-25,148),(-27,128)])
        switch look.id {
        case "night-trench": trench()
        case "night-varsity": varsity()
        case "night-knit": knit()
        case "night-flight": flight()
        case "night-velvet": velvet()
        default: preconditionFailure("Unknown night outfit")
        }
        let bands = look.cuffBands ?? []
        for (index, color) in bands.enumerated() {
            let top = 4 - (bands.count - index) * 2
            wrists(color, top, top + 2)
        }
    }

    private func trench() {
        let edge = "5a4037", shade = "916748", wool = "cda578", light = "e7c69a"
        let bottom = hem+11
        // The vent opens into two dark-edged tails below the belt.
        let left = waist.lowerBound-2, right = waist.upperBound+2
        canvas.poly(edge, [(left+2,hem-8),(right-2,hem-8),(right,bottom-1),(seam+5,bottom),
                           (seam,bottom-6),(seam-3,bottom),(left,bottom-1)])
        canvas.poly("b48a61", [(left+4,hem-9),(right-4,hem-9),(right-1,bottom-3),
                                (seam+6,bottom-2),(seam-1,hem-4),(seam-4,bottom-2),(left+2,bottom-3)])
        front(shade, [(8,132),(11,139),(10,155),(16,bottom-2),(9,bottom-2),(6,167)])
        front(wool, [(-19,122),(-11,118),(10,134),(7,157),(8,hem),(0,hem-3),
                     (-4,bottom-2),(-15,bottom-2),(-20,159)])
        front("374254", [(-14,115),(-3,119),(14,116),(9,132),(1,141),(-10,130)])
        front("efe4cb", [(-12,116),(0,119),(12,116),(6,127),(1,124),(-5,128)])
        front("713340", [(-4,120),(5,120),(2,125),(4,135),(0,140),(-3,133),(-1,125)])
        pair(edge, [(15,114),(24,117),(18,124),(24,126),(10,137),(0,148),(6,132)])
        pair(wool, [(16,115),(21,117),(14,125),(21,126),(10,135),(2,143),(8,131)])
        pair(light, [(16,116),(20,117),(13,126),(17,126),(11,129),(9,128)])
        front(shade, [(-25,124),(-16,128),(-8,137),(-16,143),(-26,143)])
        front("d8b382", [(-25,122),(-14,128),(-10,135),(-17,140),(-25,140)])
        for dy in [145,156,170] {
            for dx in [-9,9] { button(dx,dy,edge,"795137") }
        }
        pair(shade, [(16,153),(24,149),(24,154),(16,158)])
        pair(light, [(16,153),(24,149),(24,151),(16,155)])
        band(edge, 159, 7)
        band("996640", 160, 4)
        band("d6ac79", 160, 1)
        canvas.rect("52392c", seam-5, 158, 12, 9)
        canvas.rect("e0b66e", seam-4, 159, 10, 7)
        canvas.rect("795039", seam-2, 161, 6, 3)
        canvas.rect("f5d499", seam+2, 162, 4, 1)
        front(shade, [(7,164),(12,164),(18,hem+1),(14,hem+4)])
        front(light, [(7,164),(9,164),(16,hem+2),(14,hem+3)])
    }

    private func varsity() {
        let edge = "142d32", green = "23534d", rib = "173c38", ivory = "f5e6c6", gold = "e7ac58"
        pair(edge, [(18,116),(26,118),(31,128),(27,140),(27,hem-5),(22,hem-5),(23,133)])
        pair(green, [(17,117),(24,119),(28,128),(25,139),(25,hem-4),(18,hem-5)])
        pair("397064", [(18,119),(24,121),(26,127),(21,126),(18,125)])
        front(edge, [(-18,116),(-9,118),(0,119),(17,115),(14,124),(5,131),(-6,131),(-16,124)])
        front("eee4ce", [(-14,117),(0,119),(13,117),(7,125),(0,128),(-8,125)])
        pair(rib, [(16,115),(22,116),(19,123),(12,129),(2,133),(0,128),(11,123)])
        pair(gold, [(17,116),(19,116),(16,122),(9,128),(2,130),(2,129),(12,124)])
        pair(ivory, [(20,116),(22,117),(19,123),(11,130),(2,133),(2,131),(10,128),(17,122)])
        pair(edge, [(11,163),(22,150),(25,152),(15,166)])
        pair(ivory, [(12,162),(22,151),(24,152),(14,164)])
        pair("357062", [(15,166),(23,159),(23,164),(17,167)])
        // A stitched varsity Y. Keep the serifs visible in the three-quarter pose.
        let letter = ["##...##","##...##",".##.##.",".##.##.","..###..",
                      "...#...","...#...","..###.."]
        for (row, line) in letter.enumerated() {
            for (column, stitch) in line.enumerated() where stitch == "#" {
                let px = x(9+column*2), py = 133+row*2
                canvas.rect("122d2b",px,py+1,3,3)
                canvas.rect(gold,px,py,3,2)
                canvas.rect(ivory,px,py,2,2)
            }
        }
        band(rib, hem-8, 9)
        band(ivory, hem-6, 2)
        band(gold, hem-3, 1)
        canvas.rect(edge,seam-2,129,6,hem-128)
        canvas.rect("35675b",seam-1,129,4,hem-130)
        for y in stride(from: 133, through: hem-3, by: 10) { button(0, y, edge, "edd7b7") }
    }

    private func knit() {
        let shade = "642835", cream = "fae8c7", oatmeal = "e5b88b", red = "b55657"
        pair(shade, [(24,136),(27,144),(25,161),(26,hem-4),(19,hem-4),(22,155)])
        pair(red, [(5,162),(16,158),(20,158),(15,161),(8,164)])
        // The patterned yoke curves with the shoulders, including the far side.
        func stitch(_ column: Int, _ row: Int, _ color: String) {
            let drop = max(0, 5-abs(column)/2)
            let start = x(column*2)
            let width = x(column*2+2)-start
            if width > 0 { canvas.rect(color, start, 125+row*2+drop, width, 2) }
        }
        for column in -13..<13 {
            let even = column.isMultiple(of: 2)
            stitch(column,0,shade)
            stitch(column,1,even ? oatmeal : cream)
            stitch(column,11,even ? cream : oatmeal)
            if (column+2).isMultiple(of: 4) { stitch(column, 13, oatmeal) }
        }
        let snow = ["...#...", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "...#..."]
        for center in [-9,0,9] {
            for (row, line) in snow.enumerated() {
                for (column, bit) in line.enumerated() where bit == "#" {
                    stitch(center+column-3,3+row, row == 3 && column == 3 ? "ffd787" : cream)
                }
            }
        }
        front(shade, [(-19,114),(-5,118),(6,118),(19,114),(16,123),(6,128),(-7,128),(-17,123)])
        front(red, [(-16,116),(-4,119),(5,119),(16,116),(14,122),(6,125),(-6,125),(-15,122)])
        for i in stride(from: -12, through: 12, by: 4) {
            canvas.rect("873640", x(i), 120-abs(i)/5, 2, 5)
        }
        band(shade,hem-8,9)
        for i in stride(from: waist.lowerBound+1, to: waist.upperBound-1, by: 4) {
            canvas.rect("ac4850",i,hem-7,2,6)
        }
    }

    private func flight() {
        let edge = "36282b", lining = "ead2a8", fleece = "ffefcb", leather = "956043"
        pair("49302c", [(21,120),(25,125),(27,138),(23,146),(22,159),(25,hem),(18,hem),(18,146)])
        pair(leather, [(12,135),(23,131),(23,134),(13,138)])
        pair(edge, [(7,146),(22,144),(23,160),(19,164),(8,163)])
        pair("835039", [(9,147),(21,145),(21,159),(18,162),(9,161)])
        pair("aa7350", [(8,146),(22,144),(22,149),(15,153),(8,151)])
        pair("e1ac70", [(8,146),(22,144),(20,146),(8,147)])
        for direction in [-1,1] { button(15*direction,151,edge,"a87c50") }
        band(edge, hem-7, 8)
        band("4e3530", hem-6, 5)
        band("a9714d", hem-7, 1)
        canvas.rect(edge,seam-3,121,7,hem-120)
        canvas.rect("d69d58",seam,127,2,hem-129)
        for y in stride(from: 134, to: hem-2, by: 4) { canvas.pixel(seam-1,y,"e7c37e") }
        front("292c35", [(-16,115),(0,118),(17,115),(8,130),(1,138),(-9,130)])
        front("d37235", [(-11,118),(1,120),(12,117),(6,124),(-5,125)])
        // Folded shearling with a broken, stair-stepped edge and a deep underside.
        pair(edge, [(14,114),(23,114),(29,126),(24,129),(23,134),(13,140),(3,130)])
        pair("c6996f", [(15,114),(22,115),(27,125),(22,128),(21,132),(13,138),(5,130)])
        pair(lining, [(15,115),(21,115),(25,123),(23,127),(20,127),(20,130),(12,135),(6,129)])
        pair(fleece, [(16,115),(20,116),(15,123),(12,125),(12,128),(8,129),(9,124)])
        pair(fleece, [(16,128),(20,126),(19,129),(15,131)])
        canvas.rect(edge,seam-2,132,6,9)
        canvas.rect("e9a54b",seam-1,133,4,6)
        canvas.rect("83442b",seam,134,2,2)
        canvas.rect("ee7b39",seam,139,2,5)
    }

    private func velvet() {
        let satin = "1b223b", glint = "697ba3", silk = "f3e9db", shadow = "283957"
        front(shadow, [(5,124),(23,118),(26,137),(24,157),(26,hem),(9,hem),(2,160)])
        front("445f96", [(-21,123),(-12,124),(-5,146),(-2,156),(-15,153),(-24,146)])
        front(silk, [(-14,115),(-4,117),(13,115),(11,131),(2,150),(-4,146),(-10,131)])
        for i in [-6,-3,3,6] { canvas.rect("cdbeb7",x(i),124,1,18-abs(i)) }
        for y in [130,135,140] { canvas.rect("393846",seam-1,y,2,2) }
        pair(satin, [(13,115),(19,114),(23,118),(22,126),(17,135),(7,148),(0,160),(-2,153),(9,131)])
        pair("354364", [(18,115),(21,118),(20,124),(16,132),(7,145),(12,134),(16,124)])
        pair(glint, [(17,115),(20,117),(20,120),(17,127),(16,124)])
        pair("8594b9", [(11,136),(15,129),(13,135),(6,145)])
        pair("15182a", [(2,120),(11,117),(12,126),(9,128),(2,125)])
        pair("48475b", [(4,121),(9,119),(10,124),(8,123)])
        canvas.rect("101427",seam-3,120,6,6)
        canvas.rect("656377",seam-2,120,3,2)
        pair(satin, [(11,158),(25,155),(25,159),(11,162)])
        pair(glint, [(12,158),(24,156),(24,157),(12,159)])
        front(satin, [(1,153),(4,153),(4,165),(10,hem),(-8,hem),(-2,166)])
        button(0,156,"13182a","be9b65")
        // A single garnet boutonnière pinned to the satin facing.
        front("233e41", [(14,141),(20,134),(24,135),(21,139),(17,139),(14,146)])
        front("75916a", [(17,139),(20,135),(23,135),(21,137)])
        let rose = ["..ooo..",".orrdro","orplrro","odrrdro",".oddro.","..ooo.."]
        let colors: [Character:String] = ["o":"452032", "d":"902939", "r":"c94452", "p":"f4806d", "l":"ffbe92"]
        for (row, line) in rose.enumerated() {
            for (column, ch) in line.enumerated() {
                if let color = colors[ch] {
                    let start = x(10+2*column)
                    canvas.rect(color, start, 129+row*2, x(12+2*column)-start, 2)
                }
            }
        }
    }
}
