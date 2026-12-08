// Tailoring for the 180 × 220 pet stage. Measurements are local to each pose.
extension Canvas {
    func drawPerformanceLook(_ id: String, center: Int, cell: Int?) {
        let c = cell == nil ? center : center - 3
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let far = cell.map { $0 < 3 ? 0.44 : 0.72 } ?? 1.0
        func x(_ dx: Int) -> Int { c + Int((Double(dx) * (dx < 0 ? far : 1.0)).rounded()) }
        func shape(_ color: String, _ pts: [(Int,Int)]) { poly(color, pts.map { (x($0.0),$0.1) }) }
        func strip(_ color: String, _ a: Int, _ b: Int, _ y: Int, _ h: Int) {
            rect(color,x(a),y,max(1,x(b)-x(a)),h)
        }
        func field(_ color: String) {
            shape(color,[(-25,117),(-15,115),(0,120),(16,115),(25,117),(28,132),
                         (23,146),(26,hem),(-24,hem),(-22,146),(-27,134)])
        }
        func pair(_ color: String,_ pts: [(Int,Int)]) {
            for d in [-1,1] { shape(color,pts.map { (d*$0.0,$0.1) }) }
        }
        func lapels(_ shadow: String,_ light: String) {
            pair(shadow,[(11,117),(19,115),(24,120),(18,125),(22,127),(2,150),(7,132)])
            pair(light,[(13,118),(18,117),(21,120),(15,125),(18,128),(5,143),(10,130)])
        }
        func shirt(_ color: String) {
            shape(color,[(-14,117),(-4,120),(3,120),(14,117),(9,132),(0,150),(-9,133)])
        }
        func tie(_ color:String) {
            shape(color,[(-3,122),(3,122),(2,126),(1,128),(3,137),(0,144),(-2,138),(0,128)])
        }
        func pockets(_ color:String) {
            pair(color,[(14,159),(24,156),(24,159),(14,162)])
        }
        switch id {
        case "wk-afterhours","wk-bandages","wk-superbowl","wk-tears":
            let tux = id == "wk-superbowl", sequins = id == "wk-tears"
            field(tux ? "c62f43" : sequins ? "a53250" : "b73336")
            if tux || sequins {
                // Tight burgundy pavé rows for halftime; larger diagonal stage
                // sequins catch the pink light across the music-video jacket.
                let pitch = tux ? 4 : 7
                for y in stride(from:128,to:hem-3,by:pitch) {
                    for dx in stride(from:-21,to:24,by:pitch) {
                        let k = (dx+21)/pitch + (y-128)/pitch
                        let px = dx + (k.isMultiple(of:2) ? 1 : 0)
                        strip(tux ? "93283b" : "853044",px,px+2,y+1,1)
                        strip(k.isMultiple(of:3) ? (tux ? "ff9893" : "ffb9bb") : "e46878",px,px+2,y,1)
                    }
                }
            }
            shirt("24232a"); tie("101017")
            lapels(tux ? "792539":"792633",tux ? "e34756":sequins ? "bd5063":"ca4544")
            pockets("712635")
            strip("371f29",0,3,153,3); strip("db8582",0,1,153,1)
            if tux { strip("948c83",-3,3,150,2) }
        case "rocky-rollers":
            field("28292f")
            shirt("e5e3db")
            for dx in [-8,-4,4,8] {
                let y = abs(dx) == 8 ? 121 : 124
                shape("b5bdc0",[(dx,y),(dx+1,y),(dx+1,137-abs(dx)),(dx,137-abs(dx))])
            }
            tie("191a20")
            // A loose, low-buttoning jacket frames the narrow shirt and tie.
            pair("121318",[(11,117),(20,116),(24,122),(18,125),(23,128),(2,156),(8,136)])
            pair("42434a",[(13,118),(19,117),(22,121),(16,125),(20,128),(5,149),(10,134)])
            pair("525259",[(14,119),(20,118),(21,120),(16,122)])
            pockets("15161b")
            shape("54545a",[(14,136),(23,134),(22,136),(14,138)])
            shape("202127",[(1,154),(4,151),(3,hem),(-1,hem)])
            for y in [155,166] { strip("101116",1,4,y,3); pixel(x(2),y,"77767b") }
        case "wk-oscars":
            field("302e34"); shirt("efe8df"); lapels("17171e","46444e")
            for y in stride(from:131,to:145,by:4) { strip("b1a6a2",-1,1,y,1) }
            pair("17161c",[(1,124),(8,121),(9,128),(3,126)])
            strip("48444a",-2,2,123,4); pockets("1e1c24")
            shape("e8e1dc",[(14,136),(20,132),(23,135),(15,137)])
        case "wk-dawn":
            field("34383e")
            shape("252932",[(-16,116),(0,121),(16,116),(8,132),(3,hem),(-4,hem),(-8,134)])
            pair("50515a",[(13,117),(20,116),(23,123),(13,129),(6,146),(8,129)])
            strip("555a62",-2,2,129,hem-130)
            for y in stride(from:139,to:hem-3,by:10) { strip("909598",0,2,y,2) }
            pockets("262930")
        case "wk-gold":
            field("222329")
            pair("3d3b41",[(3,121),(16,116),(25,119),(16,132),(10,155),(4,hem),(7,143)])
            pair("16171b",[(0,127),(13,119),(11,125),(5,145),(2,hem),(1,hem)])
            strip("64594c",-2,2,128,3); strip("bd9960",-1,1,128,1)
            shape("343138",[(13,144),(22,137),(20,157),(24,hem),(12,hem)])
        case "wk-legend", "wk-melancholy":
            let vest = id == "wk-melancholy"
            let cloth = vest ? "69686a" : "648499"
            field(cloth)
            shape("28282f",[(-9,119),(0,121),(10,118),(7,147),(6,hem),(-6,hem),(-7,140)])
            pair(vest ? "979491" : "a0b6b7",[(8,119),(17,116),(23,122),(13,130),(6,126)])
            for d in [-1,1] {
                func part(_ color:String,_ pts:[(Int,Int)]) { shape(color,pts.map{(d*$0.0,$0.1)}) }
                part(vest ? "48464a":"435e73",[(10,137),(22,134),(21,145),(16,148),(11,146)])
                part(vest ? "aaa69f":"b9cbc5",[(10,137),(21,135),(20,138),(16,141)])
                if vest {
                    part("a59c92",[(22,122),(26,126),(23,136),(24,141),(21,144)])
                    part("a29d96",[(13,164),(21,162),(20,164),(14,166)])
                } else {
                    part("95a8aa",[(11,149),(16,147),(13,155),(18,154),(11,164)])
                }
            }
            strip("42424a",-23,24,hem-4,4)
        case "pr-kiss":
            field("22232a")
            // A slim strip of tabby belly separates the cropped jacket from the
            // high-waisted trousers while keeping the original standing outline.
            shape("c98d58",[(-21,148),(0,151),(21,147),(20,157),(0,161),(-20,156)])
            shape("e2ac73",[(-13,151),(0,153),(10,151),(7,155),(-6,157)])
            shape("101117",[(-23,144),(0,148),(23,144),(22,149),(0,152),(-21,149)])
            shape("424048",[(-22,157),(0,160),(22,155),(22,161),(0,165),(-22,162)])
            strip("b5b0a9",-3,3,160,3)
            pair("53515a",[(13,117),(20,118),(18,124),(5,133),(10,124)])
            shirt("a86d47")
            shape("363339",[(-13,118),(-4,120),(2,120),(12,117),(4,127),(0,131),(-7,126)])
        case "pr-bowl":
            field("209ca8")
            shirt("ee8349")
            pair("ffad67",[(2,120),(12,116),(11,123),(5,130)])
            lapels("197680","47b9bc")
            pockets("24727e")
            shape("16818c",[(3,147),(6,144),(5,hem),(-1,hem)])
            for y in [150,160,170] { strip("125d66",1,4,y,2); pixel(x(1),y,"8fd4cf") }
        default: preconditionFailure("Unknown performance look")
        }
    }

    func drawPrinceWrap(cell: Int?) {
        let side = cell.map { $0 < 3 } ?? false
        let l = 43
        let r = side ? 119 : cell == nil ? 139 : 127
        let mid = (r+l)/2
        poly("833e32",[(l,52),(l+8,45),(mid-12,39),(mid+9,36),(r-6,40),(r-1,44),(r,54),(mid+12,51),(mid-10,52),(l,60)])
        poly("f5964c",[(l+1,53),(l+10,45),(mid-12,40),(mid+9,37),(r-7,41),(r-2,45),(r-2,51),(mid+12,49),(mid-10,50),(l+1,58)])
        poly("db7540",[(mid-14,44),(mid+8,38),(r-10,42),(mid+9,41)])
        poly("ffbd72",[(l+5,53),(mid-12,46),(mid+8,45),(mid+4,47),(mid-14,48)])
        poly("d86737",[(r-5,49),(r-1,48),(r+3,51),(r+8,66),(r+3,63),(r-1,54)])
        poly("f59a59",[(r-4,50),(r,48),(r+6,52),(r+9,59),(r+4,57)])
    }

    func drawAmberLenses(cell: Int?) {
        let side = cell.map { $0 < 3 } ?? false
        let eyes = side ? [(56,29)] : cell == nil ? [(48,31),(99,31)] : [(45,19),(77,29)]
        let arm = side ? 112 : cell == nil ? 138 : 115
        let last = eyes.last!
        poly("8b6138",[(last.0+last.1-2,68),(arm,63),(arm,66),(last.0+last.1-2,71)])
        if eyes.count==2 { rect("d5ac68",eyes[0].0+eyes[0].1,68,eyes[1].0-eyes[0].0-eyes[0].1,2) }
        for (x,w) in eyes {
            poly("c6a56a",[(x,66),(x+w-2,65),(x+w,68),(x+w-3,78),(x+w-9,83),(x+6,81),(x+2,76)])
            poly("684b39",[(x+2,68),(x+w-3,67),(x+w-4,73),(x+w-8,80),(x+7,79),(x+4,75)])
            poly("946848",[(x+3,68),(x+w-4,67),(x+w-5,70),(x+4,72)])
            rect("d7ad77",x+4,68,max(2,w/4),1)
        }
    }

    func rubyGlints(cell: Int?, phase: Int) {
        let c = cell.map { $0 < 3 ? 71 : 77 } ?? 90
        let stones = [[(15,134),(-15,156)],[(-19,140),(17,151)],[(12,158),(-12,135)],[(-12,148),(19,163)]]
        for (dx,y) in stones[phase] {
            let far = cell.map { $0 < 3 ? 0.44 : 0.72 } ?? 1.0
            let x = c + Int((Double(dx)*(dx < 0 ? far : 1)).rounded())
            rect("ff9d94",x-1,y,3,1); rect("ffb7ac",x,y-1,1,3); pixel(x,y,"ffedcf")
        }
    }
}
