// Three landmarks on each scan line (near edge, nose and far edge) follow the
// head turn. The kittens' ears sit above the first row and are always exposed.
extension Canvas {
    func drawWeekndMask(_ id:String, cell:Int?) {
        typealias P = (Int,Int)
        typealias Row = (y:Int, left:Int, nose:Int, right:Int)
        let profile = cell.map { $0 < 3 } ?? false
        let rows: [Row]
        switch cell {
        case 0?,1?,2?:
            rows = [(43,81,84,96),(48,68,75,102),(57,59,61,120),(66,55,55,129),
                    (75,52,52,130),(83,42,45,131),(90,41,44,129),(99,45,48,125),
                    (106,50,54,117),(112,60,66,106),(115,72,75,96)]
        case 3?:
            rows = [(43,75,84,100),(48,64,77,110),(57,53,70,125),(66,46,66,131),
                    (75,44,65,132),(83,39,63,134),(90,40,64,132),(99,44,65,128),
                    (106,50,68,122),(112,59,72,111),(115,68,76,102)]
        default:
            rows = [(43,71,90,109),(48,61,90,118),(57,49,90,130),(66,47,90,132),
                    (75,44,90,134),(83,42,90,136),(90,44,90,135),(99,49,90,130),
                    (106,54,90,125),(112,64,90,116),(115,74,90,105)]
        }
        func point(_ x:Int,_ y:Int) -> P {
            let high = rows.firstIndex { $0.y >= y } ?? rows.count-1
            let low = max(0,high-1)
            let a = rows[low], b = rows[high]
            let t = Double(y-a.y)/Double(max(1,b.y-a.y))
            func lerp(_ u:Int, _ v:Int) -> Double { Double(u) + Double(v-u)*t }
            let nose = lerp(a.nose,b.nose)
            let width = x >= 0 ? lerp(a.right,b.right)-nose : nose-lerp(a.left,b.left)
            return (Int((nose+Double(x)*width/48).rounded()),y)
        }
        func panel(_ color:String,_ pts:[P]) { poly(color,pts.map{point($0.0,$0.1)}) }
        let rim: [P] = [(-46,47),(-43,45),(-30,43),(24,43),(43,45),(47,49),(47,57),
                        (48,66),(48,75),(48,83),(48,90),(48,99),(48,106),(46,112),
                        (25,115),(-23,115),(-46,112),(-48,106),(-48,99),(-48,90),
                        (-48,83),(-48,75),(-48,66),(-47,57)]
        func sided(_ color:String,_ pts:[P],_ side:Int) { panel(color,pts.map{($0.0*side,$0.1)}) }
        let sides = profile ? [1] : [-1,1]
        let eye = profile ? 13 : 23

        switch id {
        case "wk-dawn":
            // A swept-back grey temple and a combed brow above each original eye.
            for d in sides {
                sided("767774",[(35,59),(42,57),(47,59),(46,68),(47,76),(44,85),(38,89),
                                 (39,83),(34,85),(38,76),(36,77),(39,69),(35,72)],d)
                sided("bcc0b7",[(37,61),(43,59),(45,61),(43,72),(40,77),(41,70),(37,73),
                                 (40,65),(36,68)],d)
                sided("d9d8c9",[(41,62),(44,61),(42,67),(40,69)],d)
                sided("85847b",[(eye-11,66),(eye-6,62),(eye+1,60),(eye+9,61),(eye+13,65),
                                (eye+7,64),(eye+10,67),(eye+2,65),(eye-5,67),(eye-9,68)],d)
                sided("d8d6c8",[(eye-9,65),(eye-4,62),(eye+2,61),(eye+8,62),(eye+10,64),
                                (eye+4,63),(eye+5,65),(eye-2,64),(eye-6,66)],d)
            }
        case "wk-bandages":
            // Gauze overlaps the forehead and cheeks, leaving the original
            // eyes and a narrow opening at the lips. Stitches follow each wrap.
            panel("8e8981",[(-47,45),(-30,43),(35,43),(46,46),(47,59),(39,64),
                            (21,65),(0,68),(-22,65),(-44,63),(-47,56)])
            panel("e4dece",[(-45,47),(-28,44),(31,44),(45,47),(45,54),(15,56),(-22,60),(-46,58)])
            panel("c1b9ab",[(-45,47),(-16,48),(15,51),(43,54),(43,56),(8,53),(-19,50),(-45,49)])
            panel("f5efe2",[(-44,52),(-18,54),(8,56),(40,55),(45,56),(42,60),(15,62),
                            (-3,66),(-29,62),(-45,62)])
            for d in sides {
                sided("aea89c",[(36,63),(47,60),(48,84),(40,96),(30,91),(35,81),(39,76)],d)
                sided("e0dbce",[(39,64),(46,62),(46,72),(41,82),(36,84),(41,73)],d)
            }
            // The broad diagonal from the jaw to the opposite cheek sits
            // below the lids; the nose opening is a tiny triangular cutout.
            panel("a19c92",[(-47,79),(-24,80),(-4,84),(1,87),(6,83),(27,80),(46,78),
                            (47,88),(43,96),(21,99),(9,96),(-4,93),(-21,97),(-45,94)])
            panel("ece7d8",[(-46,81),(-26,82),(-5,85),(0,88),(-4,91),(-19,94),(-43,92),(-47,88)])
            panel("f4ecdf",[(4,88),(9,84),(25,82),(45,80),(46,86),(20,92),(7,94),(-3,92)])
            panel("bbb6aa",[(-45,85),(-26,88),(-15,91),(-23,91),(-43,88)])
            panel("ccc5b8",[(13,91),(27,86),(44,84),(43,86),(22,91),(12,93)])
            panel("a69e93",[(-46,94),(-26,96),(-8,100),(12,99),(32,95),(46,91),
                            (48,99),(47,107),(43,112),(23,115),(-26,115),(-46,111),(-48,102)])
            panel("efeadd",[(-45,96),(-30,98),(-7,102),(15,102),(38,96),(46,94),(46,100),
                            (24,105),(-7,108),(-32,105),(-45,102)])
            panel("ded9cc",[(-46,104),(-22,106),(1,107),(25,104),(43,102),(44,106),(33,111),
                            (17,113),(-26,113),(-44,110)])
        case "wk-chrome", "wk-gold":
            let gold = id == "wk-gold"
            let edge = gold ? "46352d" : "343a41", deep = gold ? "765338" : "53616b"
            let mid = gold ? "b98a4d" : "92a2a8", light = gold ? "e6bc71" : "c5d4d5"
            let flash = gold ? "fff1bb" : "f1f3e9"
            panel(edge,rim)
            panel(mid,rim.map{($0.0*94/100,max(45,min(113,$0.1)))})
            for d in sides {
                // Convex shell catches a bright upper highlight and a dark
                // band underneath; the muzzle and chin retain a feline contour.
                sided(deep,[(10,59),(32,50),(44,53),(45,62),(41,69),(30,72),
                             (17,69),(6,70),(2,66)],d)
                sided(light,[(6,57),(20,48),(31,46),(41,48),(38,51),(24,54),(12,61),(3,64)],d)
                sided(flash,[(15,55),(25,48),(34,47),(28,49),(17,56)],d)
                sided(edge,[(eye-13,71),(eye-8,68),(eye+4,66),(eye+13,67),(eye+14,70),
                            (eye+6,75),(eye-6,77),(eye-11,76)],d)
                sided("161b23",[(eye-9,72),(eye+3,69),(eye+10,68),(eye+6,72),(eye-8,75)],d)
                sided(flash,[(eye-10,71),(eye+2,67),(eye+9,67),(eye+6,68),(eye-8,72)],d)
                if gold {
                    // Separate cast cheek pieces converge towards the jaw. Keep
                    // a broad uninterrupted reflection at the centre of each.
                    sided(edge,[(39,71),(46,68),(46,89),(40,97),(21,108),(13,107),
                                (21,97),(27,89),(29,81)],d)
                    sided(deep,[(38,74),(43,72),(44,84),(39,93),(21,104),(28,92),(32,81)],d)
                    sided(light,[(15,79),(28,76),(36,74),(30,85),(22,95),(12,101),
                                 (10,97),(17,88)],d)
                    sided(flash,[(23,80),(32,77),(28,83),(18,91)],d)
                    sided(deep,[(4,87),(13,84),(15,88),(9,97),(3,98)],d)
                    // Interlocking flutes rise from the jaw into the gold crown.
                    sided(deep,[(6,45),(10,46),(15,56),(14,61),(10,55)],d)
                    sided(flash,[(11,46),(14,46),(19,55),(18,58)],d)
                    sided(edge,[(43,89),(42,98),(33,106),(19,111),(14,111),(30,104)],d)
                    sided(light,[(42,92),(38,100),(28,106),(22,107),(33,100)],d)
                    sided(deep,[(1,103),(10,105),(17,105),(13,109),(3,111)],d)
                } else {
                    sided(light,[(8,80),(21,77),(38,74),(44,72),(41,78),(28,84),(17,85),(4,88)],d)
                    sided(deep,[(3,89),(19,84),(32,82),(43,75),(44,83),(37,91),(24,95),
                                (9,95),(3,92)],d)
                    sided(flash,[(17,86),(30,82),(36,81),(29,85),(17,89),(10,90)],d)
                    sided(light,[(5,98),(18,98),(34,94),(44,87),(42,96),(27,103),(12,105),(3,103)],d)
                }
            }
            panel(light,[(-4,60),(0,56),(5,59),(5,73),(9,80),(7,85),(0,87),(-7,83),(-3,71)])
            panel(flash,[(-2,62),(1,59),(1,74),(-1,79),(-3,79)])
            panel(edge,[(-7,85),(0,84),(6,84),(4,87),(0,89)])
            panel(deep,[(-11,97),(-5,96),(0,97),(5,95),(12,95),(8,99),(0,101)])
            panel(edge,[(-27,106),(-14,109),(1,110),(17,108),(29,105),(22,111),(10,113),(-13,113)])
            panel(light,[(-11,109),(1,108),(12,107),(7,110),(-5,111)])
        default: return
        }
    }
}
