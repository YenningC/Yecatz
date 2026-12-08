// Standalone pixel garment layers for three live shows. The cold white coat
// and black/red stage coat each open onto a vest; São Paulo uses a long robe.
extension Canvas {
    func drawWeekndTour(_ kind: String, center c: Int, side: Bool, cell: Int?) {
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let waist: (Int,Int)
        switch cell {
        case 0?: waist=(67,108)
        case 1?: waist=(71,110)
        case 2?: waist=(66,105)
        case 3?: waist=(63,108)
        default: waist=(60,120)
        }
        func project(_ x:Int) -> Int {
            let scale = side ? (x < 0 ? 0.52 : 1.05) : (cell == nil ? 1 : (x < 0 ? 0.80 : 0.96))
            return c + Int((Double(x)*scale).rounded())
        }
        func panel(_ color:String,_ points:[(Int,Int)]) {
            poly(color,points.map{(project($0.0),$0.1)})
        }
        let robe = kind == "wk-saopaulo", ivory = kind == "wk-chrome"
        let shell = robe ? "272329" : (ivory ? "dedbd2" : "29292e")
        let edge = ivory ? "66696b" : "201e26"
        let fold = ivory ? "bdbab6" : (robe ? "3b3036" : "393940")
        let lining = ivory ? "aaa9a7" : (robe ? "463535" : "982f40")
        let opening = robe ? 4 : 11
        let low = hem + (robe ? 16 : (ivory ? 11 : 13))
        // Tails follow the hip rather than the advancing foot. Give the
        // fore-shortened side a shorter folded hem and the near side a flare.
        let flap = Canvas(image:bitmap(180,220))
        for dir in [-1,1] {
            let outer = dir < 0 ? waist.0 : waist.1
            let inner = project(dir*(opening+1))
            let lower = low - (side && dir < 0 ? 5 : 0)
            flap.poly(edge,[(outer-dir*3,hem-19),(inner,hem-15),(inner-dir*4,hem+1),
                            (inner+dir*4,lower-3),(outer+dir*5,lower),(outer+dir*4,hem+4)])
            flap.poly(shell,[(outer-dir*3,hem-17),(inner+dir,hem-14),(inner-dir*2,hem),
                             (inner+dir*6,lower-5),(outer+dir*3,lower-2),(outer+dir*2,hem+3)])
            flap.poly(fold,[(outer-dir*5,hem-10),(outer-dir,hem+2),(outer+dir,lower-3),
                             (outer-dir*2,lower-3),(outer-dir*4,hem+5)])
            flap.poly(lining,[(inner+dir*3,hem-13),(inner+dir,hem+2),(inner+dir*6,lower-5),
                               (inner+dir*10,lower-4),(inner+dir*6,hem+4)])
            if robe {
                flap.poly("be9659",[(inner+dir*3,hem-13),(inner+dir*5,hem-12),(inner+dir*6,hem+2),
                                     (inner+dir*11,lower-4),(inner+dir*9,lower-4),(inner+dir*4,hem+2)])
            }
        }
        for y in hem-20...low { for x in waist.0-8...waist.1+8 {
            let src = flap.image.bitmapData! + y*flap.image.bytesPerRow+x*4
            guard src[3]>0 else { continue }
            let dst=image.bitmapData!+y*image.bytesPerRow+(offset+x)*4
            dst[0]=src[0]; dst[1]=src[1]; dst[2]=src[2]; dst[3]=254
        } }
        rect(shell,waist.0,146,waist.1-waist.0,hem-145)
        panel(shell,[(-25,116),(-15,116),(1,119),(19,115),(29,122),(24,137),(23,hem),(-24,hem),(-27,133)])
        if robe {
            // Rows of antique gold braid and an embroidered edge continue
            // from the shoulders all the way down the facing of the robe.
            panel("1c1c24",[(-16,117),(0,120),(14,117),(7,137),(1,146),(-9,133)])
            func braid(_ points:[(Int,Int)], dir:Int) {
                panel("614936",points.map{(($0.0+2)*dir,$0.1+1)})
                panel("b58c4c",points.map{($0.0*dir,$0.1)})
            }
            for dir in [-1,1] {
                let facing = [(18,115),(24,116),(13,133),(7,147),(6,156),(11,hem),
                              (6,hem),(2,157),(3,146),(9,130)]
                braid(facing,dir:dir)
                panel("e3bf77",[(18*dir,117),(21*dir,116),(11*dir,133),(6*dir,146),
                                (5*dir,153),(4*dir,146),(9*dir,132)])
                // Gold loops, connected by a vine, on each shoulder.
                for (x,y) in [(24,125),(20,131),(16,139)] {
                    panel("c79f61",[(x*dir,y-4),((x+3)*dir,y-2),((x+2)*dir,y+2),
                                    ((x-2)*dir,y+4),((x-4)*dir,y+1),((x-3)*dir,y-2)])
                    panel("493b35",[(x*dir,y-2),((x+1)*dir,y),((x-2)*dir,y+2),((x-2)*dir,y)])
                    pixel(project(x*dir),y-3,"edcf88")
                }
                panel("766044",[(11*dir,151),(14*dir,152),(12*dir,162),(10*dir,166),(11*dir,159)])
            }
            // Rolled hood right below the chin.
            panel("6e563b",[(-21,115),(-10,117),(1,123),(12,118),(22,115),(21,120),(11,124),(1,129),(-12,122)])
            panel("c59e62",[(-19,116),(-10,118),(1,124),(13,119),(20,117),(18,120),(1,127),(-11,120)])
        } else if ivory {
            // The folded storm hood is broad and soft. The quilted technical
            // layer beneath has an off-centre placket and two pocket flaps.
            panel("aaa9a8",[(-19,116),(0,119),(16,116),(18,132),(13,158),(14,hem-2),
                            (-11,hem-1),(-15,156),(-18,130)])
            panel("c9c8c0",[(-14,118),(0,120),(13,118),(13,133),(9,145),(9,hem-3),
                            (-8,hem-3),(-11,149),(-14,132)])
            for y in [131,141,152,164] {
                panel("acaeaa",[(-11,y),(-3,y+2),(11,y-1),(11,y+1),(-3,y+4),(-11,y+2)])
                panel("e6e3d9",[(-11,y-2),(-2,y),(11,y-3),(10,y-1),(-2,y+2),(-11,y)])
            }
            for dir in [-1,1] {
                panel("aba9a6",[(24*dir,117),(27*dir,120),(16*dir,135),(12*dir,160),
                                (13*dir,hem),(10*dir,hem),(9*dir,159),(12*dir,134)])
                panel("f0eee6",[(24*dir,118),(25*dir,120),(16*dir,133),(13*dir,147),
                                (12*dir,145),(13*dir,132)])
                panel("92969a",[(17*dir,147),(25*dir,145),(24*dir,151),(17*dir,154)])
                panel("f0ece2",[(17*dir,146),(25*dir,144),(24*dir,148),(17*dir,151)])
            }
            panel("a5a5a4",[(-25,117),(-20,114),(-9,117),(0,120),(13,116),(22,115),(25,119),
                            (17,126),(2,131),(-13,127),(-21,123)])
            panel("f3efe5",[(-23,117),(-19,115),(-8,119),(1,122),(14,118),(20,116),(23,118),
                            (14,123),(2,128),(-12,125)])
            panel("a2a2a0",[(2,128),(7,126),(6,hem-1),(4,hem)])
            rect("737981",project(5),142,2,4)
        } else if kind == "wk-stage" {
            panel("191a20",[(-20,115),(-9,117),(1,120),(13,116),(22,116),(21,145),
                            (15,hem-3),(-15,hem-2),(-20,145)])
            // Broad ribbed plate carrier beneath two red glimpses of lining.
            panel("42434a",[(-16,122),(-11,120),(-8,127),(7,127),(12,119),(17,121),
                            (12,135),(14,155),(11,164),(-11,165),(-15,155),(-12,135)])
            panel("2c2e37",[(-11,132),(-7,129),(8,129),(11,134),(8,143),(-8,144)])
            for y in [145,151,157] {
                panel("21232c",[(-12,y),(12,y-2),(11,y+2),(-12,y+4)])
                panel("56565a",[(-11,y),(11,y-2),(10,y),(-11,y+2)])
            }
            for dir in [-1,1] {
                panel("18191e",[(22*dir,115),(27*dir,119),(18*dir,129),(15*dir,157),(17*dir,hem),
                                (11*dir,hem),(10*dir,156),(14*dir,126)])
                panel("853648",[(23*dir,117),(25*dir,119),(18*dir,130),(15*dir,151),
                                (14*dir,hem),(12*dir,hem),(12*dir,153),(15*dir,129)])
                panel("bf4d59",[(21*dir,120),(17*dir,130),(15*dir,142),(15*dir,132)])
            }
            panel("3d3e46",[(-18,116),(-12,115),(-3,120),(3,120),(13,115),(19,116),(13,123),(3,126),(-6,125)])
            panel("22232a",[(-12,116),(-3,119),(3,119),(14,115),(11,119),(3,122),(-4,122)])
        } else { preconditionFailure("Unknown Weeknd tour look") }
    }
}
