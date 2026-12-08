// The scarf is a separate silhouette: it frames the face and ties above the coat.
extension Canvas {
    func drawRockyHeadscarf(cell: Int?) {
        typealias P = (Int,Int)
        let outer: [P], inner: [P], knot: P
        switch cell {
        case 0?, 1?, 2?:
            outer = [(60,109),(66,111),(81,113),(100,110),(112,101),(119,87),
                     (119,68),(115,62),(99,52),(81,48),(76,48)]
            inner = [(61,116),(69,120),(88,119),(107,116),(130,108),(137,90),
                     (135,64),(128,54),(101,42),(82,40),(75,45)]
            knot = (66,115)
        case 3?:
            outer = [(62,116),(46,107),(37,96),(36,83),(43,67),(48,58),(61,47),
                     (75,42),(95,40),(119,46),(132,56),(138,70),(139,85),(136,102),(123,115),(104,121),(80,121),(68,118)]
            inner = [(65,111),(50,102),(44,93),(43,84),(48,70),(55,61),(65,53),
                     (76,49),(94,48),(114,54),(120,65),(125,76),(125,87),(119,98),(110,107),(98,112),(79,115),(70,114)]
            knot = (71,115)
        default:
            outer = [(88,121),(71,119),(54,112),(42,101),(37,89),(39,69),(43,56),
                     (57,46),(72,41),(91,40),(108,41),(124,46),(136,56),(141,73),
                     (142,90),(136,105),(122,116),(104,121),(91,122)]
            inner = [(88,115),(73,113),(60,107),(52,97),(48,87),(48,74),(54,64),
                     (65,58),(76,53),(91,52),(106,53),(117,58),(123,65),(127,76),
                     (127,87),(121,99),(114,106),(99,113),(91,115)]
            knot = (89,117)
        }
        func interpolate(_ a: P, _ b: P, _ t: Double) -> P {
            (a.0 + Int((Double(b.0-a.0)*t).rounded()),a.1 + Int((Double(b.1-a.1)*t).rounded()))
        }
        func piping(_ color: String, _ start: Double, _ end: Double) {
            let points = zip(outer,inner)
            poly(color,points.map { interpolate($0,$1,start) } + points.map { interpolate($0,$1,end) }.reversed())
        }
        // A folded rear corner hangs loose of the hood on the back shoulder.
        let back: P = cell == nil ? (124,101) : (123,99)
        let (bx,by) = back
        func fold(_ color:String,_ pts:[P]) { poly(color,pts.map { (bx+$0.0,by+$0.1) }) }
        fold("7b3d42",[(0,-6),(8,-4),(7,6),(11,23),(0,20),(-9,24),(-7,7)])
        fold("b75649",[(0,-5),(6,-4),(5,5),(9,21),(1,18),(-7,22),(-5,7)])
        fold("d27a58",[(0,3),(2,2),(1,13),(-5,20)])
        fold("e6a973",[(0,16),(1,15),(7,18),(8,20),(0,18),(-4,20)])
        piping("642f37",0,1)
        piping("b94e47",0.13,0.86)
        piping("e37958",0.21,0.37)
        piping("e9aa72",0.78,0.88)
        // Small floral sprays turn with the border. The outer knot uses the
        // same selvedge as the hood, making both lengths read as one silk square.
        for i in stride(from: 2, to: outer.count-1, by: 2) {
            let (x,y) = interpolate(outer[i],inner[i],0.54)
            rect("813840",x-2,y-2,5,4)
            rect("e8c395",x-2,y-1,4,2)
            rect("f5dab0",x-1,y-2,2,4)
            pixel(x,y,"ca825d"); pixel(x+2,y+2,"848767")
        }
        let (x,y) = knot
        func silk(_ color:String,_ pts:[P]) { poly(color,pts.map{ (x+$0.0,y+$0.1) }) }
        silk("713642",[(-4,-2),(1,-1),(2,5),(-6,19),(-11,16),(-7,7)])
        silk("db7153",[(-4,0),(0,1),(0,5),(-6,16),(-9,15),(-6,7)])
        silk("923e40",[(0,0),(4,-1),(9,5),(14,10),(10,14),(3,9),(-1,5)])
        silk("ec8c63",[(2,2),(5,2),(10,8),(12,10),(10,11),(4,7)])
        silk("853d3f",[(-5,-2),(0,-4),(5,-2),(5,2),(1,5),(-4,4)])
        silk("e7946c",[(-4,-1),(0,-2),(3,-1),(1,2),(-2,3)])
        pixel(x-6,y+12,"f4ce96"); pixel(x+8,y+8,"ecbc88")
    }

    func drawRockyScarfBody(center c:Int, side:Bool, cell:Int?) {
        let center = cell == nil ? c : c-3
        let far = side ? 0.42 : (cell == nil ? 1.0 : 0.7)
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        func panel(_ color:String,_ points:[(Int,Int)]) {
            poly(color,points.map { x,y in (center + (x < 0 ? Int((Double(x)*far).rounded()) : x),y) })
        }
        panel("38586c",[(-30,117),(-19,115),(0,120),(20,115),(30,118),(26,148),(25,hem),(-26,hem),(-25,148)])
        // A navy tailored suit sits inside an open blue brocade dressing gown.
        panel("202d40",[(-15,117),(-10,117),(0,119),(12,116),(17,116),(10,144),(5,hem),(-10,hem),(-13,146)])
        panel("cbc7b8",[(-8,117),(1,119),(9,117),(6,128),(0,140),(-5,129)])
        panel("323945",[(-2,118),(3,119),(3,122),(1,124),(4,131),(1,139),(-2,132),(0,124)])
        for d in [-1,1] {
            func sidePanel(_ color:String,_ points:[(Int,Int)]) {panel(color,points.map{($0.0*d,$0.1)})}
            sidePanel("1e3343",[(15,116),(21,115),(13,144),(9,hem),(4,hem),(8,146)])
            sidePanel("789597",[(17,117),(19,116),(11,146),(7,hem),(5,hem),(9,146)])
            // One winding jacquard sprig on each outer panel, with alternating
            // gold blossoms and muted coral petals rather than scattered dots.
            sidePanel("829b88",[(22,125),(24,128),(22,134),(17,143),(17,150),(20,155),
                                   (22,161),(20,170),(18,172),(20,162),(18,156),(15,151),(15,143),(21,132)])
            for (x,y) in [(21,132),(16,145),(21,160)] {
                sidePanel("bfa87c",[(x-1,y),(x-6,y-2),(x-5,y-5),(x-2,y-4),(x+1,y-2)])
                sidePanel("819993",[(x,y+2),(x+2,y-3),(x+6,y-4),(x+5,y-1)])
                sidePanel("d49c84",[(x-1,y-1),(x+1,y-3),(x+3,y-2),(x+2,y+1),(x,y+2)])
            }
            sidePanel("a4a59b",[(12,hem-4),(24,hem-4),(24,hem-2),(12,hem-2)])
        }
    }
}

extension Canvas {
    func drawRockyRollers(cell: Int?) {
        // Axes point from a rolled-up lock to the visible open end. Rollers
        // nearest the temples turn downwards and the far ones shorten in profile.
        typealias Roller = (x:Int,y:Int,dx:Int,dy:Int,length:Int)
        let rollers: [Roller]
        switch cell {
        case 0?,1?,2?:
            rollers = [(84,43,-4,1,13),(99,44,4,1,15),(73,51,-4,2,14),
                       (91,51,-4,1,17),(109,55,4,2,16),(123,62,2,3,15)]
        case 3?:
            rollers = [(69,47,-3,2,13),(83,41,-4,1,16),(100,41,4,1,16),
                       (63,54,-2,3,13),(87,49,-4,1,16),(107,49,4,1,16),(124,57,2,3,16)]
        default:
            rollers = [(69,47,-4,2,15),(84,40,-4,1,16),(100,40,4,1,16),
                       (54,57,-2,3,15),(78,48,-4,1,17),(101,48,4,1,17),(124,55,2,3,16)]
        }
        for r in rollers {
            let norm = (Double(r.dx*r.dx+r.dy*r.dy)).squareRoot()
            let ux = Double(r.dx)/norm, uy = Double(r.dy)/norm
            let half = r.length/2
            func fabric(_ color:String, _ vertices:[(Int,Int)]) {
                // Keep the local top edge lit on either side of the head.
                let orient = r.dx < 0 ? -1.0 : 1.0
                let points = vertices.map { a,b -> (Int,Int) in
                    let along = Double(a), across = Double(b)*orient
                    let x = Double(r.x)+ux*along-uy*across
                    let y = Double(r.y)+uy*along+ux*across
                    return (Int(x.rounded()),Int(y.rounded()))
                }
                poly(color,points)
            }
            fabric("4d303e",[(-half-2,-3),(-half,-6),(half-1,-6),(half+3,-3),
                             (half+3,3),(half,6),(-half,5),(-half-2,3)])
            fabric("ed84aa",[(-half-1,-3),(-half,-5),(half,-5),(half+2,-2),
                             (half+2,3),(half,5),(-half,4),(-half-1,2)])
            // Dark wound hair takes up the middle, exposing pink mesh at the ends.
            fabric("5d3945",[(-half+2,-4),(-half+5,-5),(half-3,-4),(half-4,4),
                             (-half+5,4),(-half+2,2)])
            fabric("a26371",[(-half+3,-3),(-half+6,-4),(half-4,-3),(half-5,-1),(-half+4,-1)])
            // A narrow sprung clasp crosses the roll between its end flanges.
            fabric("ffc3d2",[(-half+1,-4),(half-1,-4),(half-2,-2),(-half,-2)])
            fabric("bf527b",[(half-4,-3),(half-2,-5),(half+1,-5),(half+3,-2),
                             (half+3,2),(half+1,5),(half-2,5),(half-4,3)])
            fabric("ffb7cf",[(half-3,-2),(half-2,-4),(half,-4),(half+2,-2),
                             (half+2,2),(half,4),(half-2,3),(half-3,2)])
            fabric("74384f",[(half-2,-1),(half-1,-2),(half+1,-1),(half+1,2),(half-1,2),(half-2,1)])
        }
    }
}
