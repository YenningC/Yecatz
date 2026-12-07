// Wardrobe artwork in the 180 × 220 logical pixels of each animation frame.
extension Canvas {
    func drawTourLook(_ kind: String, center c: Int, side: Bool, cell: Int?) {
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let waist: (Int, Int)
        switch cell {
        case 0?: waist = (67,108)
        case 1?: waist = (71,110)
        case 2?: waist = (66,105)
        case 3?: waist = (63,108)
        default: waist = (60,120)
        }
        func project(_ x: Int) -> Int {
            let scale: Double
            if side { scale = x < 0 ? 0.43 : 1.04 }
            else if cell != nil { scale = x < 0 ? 0.7 : 0.93 }
            else { scale = 1 }
            return c + Int((Double(x) * scale).rounded())
        }
        func panel(_ color: String, _ points: [(Int,Int)]) {
            poly(color, points.map { (project($0.0), $0.1) })
        }
        func front(_ color: String) {
            rect(color,waist.0,152,waist.1-waist.0,hem-151)
            panel(color,[(-22,115),(-13,117),(-2,120),(11,118),(21,115),(27,128),
                         (24,146),(25,hem),(-24,hem),(-24,145),(-27,131)])
        }
        func collar(_ edge: String, _ highlight: String) {
            panel(edge,[(-18,116),(-11,117),(0,120),(12,117),(19,115),(17,121),
                        (8,126),(0,127),(-11,124)])
            panel(highlight,[(-16,117),(-6,120),(1,122),(13,119),(17,117),
                             (13,121),(2,125),(-8,123)])
        }
        func hemBand(_ color: String, _ rib: String) {
            rect(color,waist.0,hem-3,waist.1-waist.0,4)
            rect(rib,waist.0+2,hem-3,waist.1-waist.0-4,1)
        }
        switch kind {
        case "ye-throne":
            front("302d32")
            let skirtLeft = waist.0 - 4
            let skirtRight = waist.1 + 5
            let skirtBottom = hem + (side ? 10 : 12)
            // The pleats widen below the long tee and close around the near hip.
            poly("201f24",[(waist.0,hem-8),(waist.1,hem-8),(skirtRight,skirtBottom-3),
                           (skirtRight-4,skirtBottom),(skirtLeft+4,skirtBottom-1),(skirtLeft,skirtBottom-3)])
            let count = side ? 5 : 7
            for i in 0..<count {
                let x = skirtLeft + 2 + i*(skirtRight-skirtLeft-3)/count
                let fold = x + (x < c ? 2 : -2)
                poly("444248",[(fold,hem-4),(fold+4,hem-4),(x+5,skirtBottom-2),(x,skirtBottom-2)])
                poly("646168",[(fold+1,hem-2),(fold+2,hem-2),(x+2,skirtBottom-3),(x,skirtBottom-3)])
            }
            poly("302d32",[(waist.0,hem-10),(waist.1,hem-10),(waist.1+1,hem-2),
                           (c+2,hem+1),(waist.0-1,hem-1)])
            collar("201e23","565158")
            // A large two-tone, winged heraldic print, legible on a dark stage.
            for dir in [-1,1] {
                func wing(_ color: String, _ points: [(Int,Int)]) {
                    panel(color,points.map { (dir * $0.0,$0.1) })
                }
                wing("ada99e",[(1,140),(6,135),(12,134),(22,129),(20,136),(15,139),
                               (18,138),(14,143),(8,146),(4,148),(1,145)])
                wing("ddd6be",[(3,141),(9,137),(18,134),(14,138),(8,140),(5,143)])
                wing("49474b",[(5,145),(14,139),(13,141),(7,146)])
                wing("827b73",[(4,149),(9,147),(7,152),(3,155),(1,152)])
            }
            panel("d9c8a3",[(-3,139),(0,136),(4,139),(3,146),(0,150),(-3,146)])
            panel("665649",[(-1,143),(1,142),(2,146),(0,148)])
        case "ye-yeezus":
            front("35413e")
            let low = hem+8
            poly("292e30",[(waist.0+1,hem-4),(waist.1-1,hem-4),(waist.1+3,low-1),
                           (waist.1,low+1),(waist.0-2,low),(waist.0-3,low-2)])
            poly("4a534b",[(waist.0+1,hem-3),(waist.1-1,hem-3),(waist.1,low-3),(waist.0-1,low-3)])
            // Brocade sprigs branch diagonally around the quilted satin panels.
            func vine(_ x: Int, _ y: Int, _ dir: Int) {
                func stitch(_ col: String, _ points: [(Int,Int)]) {
                    panel(col,points.map{(x+$0.0*dir,y+$0.1)})
                }
                stitch("7e806b",[(-4,6),(-1,1),(3,-1),(5,-5),(5,-2),(2,1),(0,2),(-3,6)])
                stitch("a69c79",[(1,0),(0,-4),(-2,-6),(-2,-3)])
                stitch("838d74",[(2,0),(5,-1),(7,-4),(4,-3)])
                stitch("aa9976",[(-2,3),(-6,3),(-7,1),(-3,1)])
            }
            vine(-15,135,1); vine(13,132,-1); vine(19,148,1)
            vine(-12,154,-1); vine(8,164,1); vine(-16,169,1)
            collar("21252a","596057")
            rect("202729",c-1,122,3,low-122)
            rect("888675",c,125,1,low-130)
            rect("c6af7d",c,126,2,4)
            for dir in [-1,1] {
                panel("29302e",[(dir*22,152),(dir*22,156),(dir*13,164),(dir*10,163)])
                panel("7d8072",[(dir*21,153),(dir*19,156),(dir*12,162),(dir*13,160)])
            }
        case "ye-pablo":
            front("742f39")
            collar("4c252e","92505a")
            hemBand("582631","83404a")
            panel("672936",[(-24,144),(-19,155),(-18,166),(-22,163)])
            panel("89454b",[(10,169),(23,164),(21,168),(13,171)])
            // A concentrated orange back-print adapted to the visible shirt front.
            let letters: [Character: [String]] = [
                "I":["111","010","010","010","111"], "F":["111","100","110","100","100"],
                "E":["111","100","110","100","111"], "L":["100","100","100","100","111"],
                "K":["101","101","110","101","101"], "P":["110","101","110","100","100"],
                "A":["010","101","111","101","101"], "B":["110","101","110","101","110"],
                "O":["111","101","101","101","111"]
            ]
            func printLine(_ text: String, y: Int, height: Int) {
                let start = -(4*text.count-1)/2
                for (i, char) in text.enumerated() {
                    guard let rows = letters[char] else { continue }
                    for (j,row) in rows.enumerated() {
                        for (k,bit) in row.enumerated() where bit == "1" {
                            let x = start+4*i+k, a = project(x), b = project(x+1)
                            if b > a { rect("ed9a59",a,y+j*height,b-a,height) }
                        }
                    }
                }
            }
            printLine("I FEEL LIKE",y:132,height:1)
            printLine("PABLO",y:141,height:2)
        case "ye-met":
            let denim = "7994a5", seam = "4c687e", wash = "99b1bc"
            front(denim)
            panel("e2ddda",[(-8,117),(0,120),(9,117),(6,129),(5,hem-2),(-5,hem-2),(-5,133)])
            for dir in [-1,1] {
                func half(_ color: String, _ points: [(Int,Int)]) {
                    panel(color,points.map { (dir * $0.0,$0.1) })
                }
                half(wash,[(9,118),(20,116),(25,125),(22,136),(14,139),(6,136)])
                half(seam,[(7,119),(15,116),(20,117),(13,129),(6,125)])
                half("a6bcc4",[(9,120),(16,117),(17,118),(13,126),(8,124)])
                half(seam,[(9,142),(22,139),(22,147),(17,151),(10,150)])
                half("9fb5c0",[(10,143),(21,141),(20,145),(16,147),(10,146)])
                half(seam,[(6,127),(7,129),(7,hem),(5,hem)])
                // Pairs of light and shadow make the crystals read as stones at rest.
                for (x,y) in [(9,130),(13,128),(18,124),(21,126),(15,133),(20,131),
                              (9,135),(13,138),(19,135),(17,142),(10,151),(23,133)] {
                    half("5f778b",[(x-2,y),(x,y-2),(x+2,y),(x,y+2)])
                    half("e1e4dc",[(x-2,y),(x,y-2),(x+1,y),(x,y+1)])
                    pixel(project(dir*x),y-1,"f5f2df")
                }
            }
            hemBand("687f91","a3b7bc")
            // Knees and thighs move independently in the first two walking frames.
            let tears: [(Int,Int,Int)]
            switch cell {
            case 0?: tears = [(71,183,10),(99,180,8)]
            case 1?: tears = [(73,183,10),(100,180,8)]
            case 2?: tears = [(78,185,8),(99,182,10)]
            case 3?: tears = [(75,185,8),(97,182,10)]
            default: tears = [(67,189,14),(98,184,13)]
            }
            for (x,y,w) in tears {
                poly("4d5864",[(x,y),(x+w,y-1),(x+w-2,y+2),(x+w/2,y+3),(x+1,y+2)])
                rect("bfbaac",x+3,y,w-6,2)
                rect("cbd0c9",x+1,y-1,w-3,1)
                rect("899fad",x+w/2,y+3,w/2,1)
            }
        default: preconditionFailure("Unknown tour look")
        }
    }
}
