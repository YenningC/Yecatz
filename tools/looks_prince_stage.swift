// Printed and embroidered stagewear. Surface patterns follow the arms and
// the two legs separately so they rotate with each stride.
extension Canvas {
    func drawPrinceStage(_ id: String, center c: Int, side: Bool, cell: Int?) {
        let cx = c - (cell == nil ? 0 : 3)
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let far = side ? 0.45 : (cell == nil ? 1.0 : 0.70)
        let waist: (Int,Int)
        let sleeves: [(x:Int,y:Int,cuffX:Int,cuffY:Int)]
        let legs: [(knee:Int,y:Int,bootX:Int,bootY:Int)]
        switch cell {
        case 0?:
            waist=(67,108); sleeves=[(63,131,51,144),(112,131,124,150)]
            legs=[(77,179,58,191),(98,180,114,194)]
        case 1?:
            waist=(71,110); sleeves=[(65,131,53,140),(111,130,122,148)]
            legs=[(78,180,64,192),(102,182,112,193)]
        case 2?:
            waist=(66,105); sleeves=[(64,135,55,155),(109,134,113,155)]
            legs=[(79,183,75,199),(97,184,101,199)]
        case 3?:
            waist=(63,108); sleeves=[(61,135,52,155),(112,135,116,155)]
            legs=[(76,183,74,199),(98,184,101,199)]
        default:
            waist=(60,120); sleeves=[(58,132,51,158),(123,132,129,158)]
            legs=[(73,185,71,202),(104,185,109,202)]
        }
        func xPos(_ u:Int) -> Int { cx + Int((Double(u)*(u < 0 ? far : 1)).rounded()) }
        func panel(_ col:String,_ p:[(Int,Int)]) { poly(col,p.map { (xPos($0.0),$0.1) }) }
        func paired(_ col:String,_ p:[(Int,Int)]) {
            for d in [-1,1] { panel(col,p.map { (d*$0.0,$0.1) }) }
        }
        func dot(_ color:String,_ x:Int,_ y:Int,_ size:Int) {
            rect(color,x-size/2,y-1,size,2)
            rect(color,x-1,y-size/2,2,size)
        }
        func cloud(_ x:Int,_ y:Int,_ width:Int,_ tall:Int) {
            let silhouette=[(-10,2),(-9,0),(-7,-1),(-5,-1),(-4,-4),(-2,-5),(1,-5),
                            (2,-3),(5,-3),(7,-1),(7,0),(9,0),(10,2),(7,3),(0,4),(-7,4)]
            func shape(_ col:String,_ points:[(Int,Int)]) {
                poly(col,points.map { (x+$0.0*width/20,y+$0.1*tall/9) })
            }
            shape("c3d4de",silhouette)
            shape("f4eee0",[(-9,1),(-7,0),(-4,0),(-3,-3),(-2,-4),(1,-4),(2,-2),(5,-2),
                            (6,0),(8,0),(9,1),(6,2),(1,2),(-2,1),(-5,2)])
        }
        let cloth: String
        switch id {
        case "pr-cloud": cloth="789fca"
        case "pr-dots": cloth="dfdcd2"
        case "pr-yellow": cloth="f1c22f"
        default: preconditionFailure("Unknown Prince stage look")
        }
        rect(cloth,waist.0,150,waist.1-waist.0,hem-149)
        panel(cloth,[(-22,115),(-11,117),(-1,119),(11,117),(21,115),(27,127),
                     (23,145),(25,hem),(-24,hem),(-25,143),(-27,128)])
        switch id {
        case "pr-cloud":
            // The asymmetric sizes and shaded undersides give the pale-blue
            // silk its painted-sky effect. A miniature motif reaches each boot.
            for (u,y,w,h) in [(-14,130,16,8),(14,136,19,9),(-12,153,21,9),(17,165,13,7)] {
                cloud(xPos(u),y,side && u<0 ? w*2/3 : w,h)
            }
            for s in sleeves { cloud(s.x,s.y+2,13,7); cloud(s.cuffX,s.cuffY-6,9,5) }
            for l in legs { cloud(l.knee,l.y,13,7); cloud(l.bootX,l.bootY,10,5) }
            panel("6688b4",[(-12,116),(-3,118),(3,119),(13,116),(8,128),(2,135),(-5,130)])
            panel("dfd7cd",[(-10,117),(-2,119),(2,119),(11,117),(6,124),(0,129),(-5,125)])
            paired("6386b2",[(12,117),(22,115),(21,121),(15,124),(12,130),(4,140),(6,128)])
            paired("9bb8d2",[(13,117),(20,116),(18,121),(13,124),(9,132),(7,134)])
            panel("5d80a8",[(1,137),(3,135),(2,hem),(0,hem)])
            for y in [143,155,167] where y < hem-1 { rect("d0d9d9",xPos(2),y,2,2) }
        case "pr-dots":
            // Opposing dark-on-light and light-on-dark spots make the white
            // jacket read separately from the black shirt, even in profile.
            for row in 0..<6 {
                let y = 123+row*9
                for u in [-21,-10,1,12,23] {
                    let pos = u + (row%2==0 ? 0 : 4)
                    if pos<25 { dot("302d35",xPos(pos),y,side && pos<0 ? 3 : 4) }
                }
            }
            for s in sleeves {
                for (dx,dy) in [(-1,-5),(3,3),(-2,11)] { dot("312f34",s.x+dx,s.y+dy,4) }
                dot("302d35",s.cuffX,s.cuffY-3,3)
            }
            for l in legs {
                for (dx,dy) in [(-4,-4),(4,-1),(-1,4)] { dot("363037",l.knee+dx,l.y+dy,3) }
                dot("322f35",l.bootX,l.bootY-1,4)
                dot("322f35",l.bootX+5,l.bootY+2,3)
            }
            panel("353238",[(-13,116),(-5,118),(4,119),(14,116),(11,132),(5,145),
                           (6,158),(-7,158),(-9,137)])
            for (u,y) in [(-7,122),(2,123),(-2,128),(6,131),(-4,136),(1,142),(-3,149),(3,154)] {
                dot("eee9d9",xPos(u),y,3)
            }
            paired("938f8d",[(13,116),(22,116),(25,121),(17,126),(23,126),(18,133),(5,148),(8,133)])
            paired("eee9dd",[(14,117),(21,117),(23,121),(15,127),(21,127),(17,132),(7,144),(10,132)])
            for d in [-1,1] { for (u,y) in [(18,119),(14,124),(16,130),(11,135)] {
                dot("39343b",xPos(d*u),y,3)
            } }
            // The high waist is visible through the opening of the jacket.
            panel("99938e",[(-7,151),(6,151),(8,155),(-7,155)])
            for y in [156,164,172] where y < hem { pixel(xPos(1),y,"5c585c") }
        default:
            // Warm openwork lace over a golden foundation. Draw the individual
            // petals and holes at a scale that survives desktop rendering.
            func lace(_ x:Int,_ y:Int,_ turn:Int) {
                let motif=[(-5,-3),(-3,-5),(-1,-4),(0,-1),(2,-3),(4,-2),(4,0),
                           (1,1),(3,3),(2,5),(0,4),(-1,2),(-2,4),(-4,3),(-4,1),(-2,0)]
                poly("d69729",motif.map { (x+turn*$0.0,y+$0.1) })
                for (dx,dy) in [(-3,-3),(2,-1),(1,3),(-3,2)] { pixel(x+turn*dx,y+dy,"fff0a0") }
                pixel(x,y,"976023")
                poly("ffe37a",[(x-5*turn,y+4),(x-3*turn,y+4),(x-turn,y+6),(x+3*turn,y+8),(x,y+8)])
            }
            for (u,y,d) in [(-14,130,-1),(14,132,1),(-18,148,1),(15,151,-1),
                           (-12,hem-9,1),(12,hem-7,-1)] { lace(xPos(u),y,d) }
            for s in sleeves { lace(s.x,s.y,1); lace(s.cuffX,s.cuffY-6,-1) }
            for l in legs { lace(l.knee,l.y,1) }
            panel("b98424",[(-14,117),(-4,119),(3,119),(15,116),(10,126),(2,135),(-2,144),(-7,130)])
            panel("edba3c",[(-12,117),(-3,119),(3,120),(12,117),(9,124),(0,135),(-3,129)])
            panel("fbd663",[(-8,118),(-4,120),(1,124),(9,120),(7,123),(0,130),(-3,125)])
            panel("b88527",[(10,123),(12,122),(8,132),(2,144),(-1,158),(-3,167),(-4,165),(-2,148)])
            panel("ffe57b",[(9,125),(10,124),(6,136),(1,146),(-1,160),(-2,158),(-1,144)])
            for (px,y) in [(6,134),(3,142),(0,150),(-2,158)] {
                rect("946626",xPos(px),y,2,3); pixel(xPos(px),y,"fff0aa")
            }
        }
    }
}
