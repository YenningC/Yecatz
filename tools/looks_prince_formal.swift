// Two stage costumes, cut to the same shoulders, cuffs and soles as Yecatz.
extension Canvas {
    func drawPrinceFormal(_ id: String, center c: Int, side: Bool, cell: Int?) {
        let purple = id == "pr-purple"
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        let cx = c - (cell == nil ? 0 : 3)
        let far = side ? 0.45 : (cell == nil ? 1.0 : 0.7)
        let waist: (left:Int,right:Int)
        let cuffs: [(x:Int,y:Int,tilt:Int)]
        let legs: [(hip:Int,ankle:Int,y:Int)]
        switch cell {
        case 0?:
            waist = (67,108); cuffs = [(52,144,5),(122,151,-4)]
            legs = [(81,64,190),(97,108,193)]
        case 1?:
            waist = (71,110); cuffs = [(56,139,5),(119,149,-4)]
            legs = [(82,70,191),(99,109,192)]
        case 2?:
            waist = (66,105); cuffs = [(56,155,0),(112,155,1)]
            legs = [(78,77,195),(97,100,195)]
        case 3?:
            waist = (63,108); cuffs = [(53,155,0),(116,155,0)]
            legs = [(75,74,195),(98,99,195)]
        default:
            waist = (60,120); cuffs = [(51,159,0),(128,159,0)]
            legs = [(74,72,198),(106,108,198)]
        }
        func x(_ dx:Int) -> Int { cx + Int((Double(dx) * (dx < 0 ? far : 1)).rounded()) }
        func panel(_ color:String, _ points:[(Int,Int)]) { poly(color,points.map { (x($0.0),$0.1) }) }
        func paired(_ color:String, _ points:[(Int,Int)]) {
            for d in [-1,1] { panel(color,points.map { (d*$0.0,$0.1) }) }
        }
        let cloth = purple ? "714da3" : "eb7532"
        rect(cloth,waist.left,150,waist.right-waist.left,hem-149)
        panel(cloth,[(-22,115),(-11,117),(0,120),(11,117),(21,115),(28,127),
                     (23,143),(25,hem),(-24,hem),(-25,143),(-28,129)])
        if purple {
            // The back vent separates two tails as the near leg steps out. The
            // lining can be seen on the lifted rear corner of the side profile.
            let left = waist.left, right = waist.right
            let lift = cell == 0 ? 7 : (cell == 1 ? 5 : 0)
            poly("3a2b4e",[(left,hem-5),(cx-4,hem-5),(cx-11,hem+8),(left+4,hem+15),
                           (left-6-lift,hem+13-lift),(left-4,hem+3)])
            poly(cloth,[(left+1,hem-5),(cx-6,hem-5),(cx-13,hem+6),(left+4,hem+13),
                        (left-4-lift,hem+12-lift),(left-2,hem+2)])
            poly("53386d",[(left+4,hem-4),(left+9,hem-3),(left+4,hem+11),(left-2-lift,hem+10-lift)])
            poly("392a49",[(cx+6,hem-4),(right-2,hem-6),(right+1,hem+1),(right+6+lift,hem+9-lift),
                           (right-1,hem+14),(cx+11,hem+8)])
            poly(cloth,[(cx+7,hem-4),(right-4,hem-5),(right-1,hem+2),(right+4+lift,hem+8-lift),
                        (right-1,hem+12),(cx+12,hem+7)])
            poly("9363b8",[(right-6,hem-4),(right-3,hem),(right+2+lift,hem+8-lift),(right-2,hem+10)])
            // The compositing pass preserves this tail silhouette beyond the trousers.
            for row in (hem+1)...(hem+15) { for col in (left-14)...(right+14) {
                let a = image.bitmapData! + row*image.bytesPerRow + (offset+col)*4 + 3
                if a.pointee != 0 { a.pointee = 254 }
            } }
            panel("44344e",[(-15,116),(-7,118),(2,119),(14,116),(12,134),(6,148),(5,hem+1),
                           (-5,hem+1),(-6,153),(-11,137)])
            panel("ded6d7",[(-14,116),(-5,118),(2,119),(13,116),(10,133),(7,142),(3,154),
                           (-4,153),(-9,139)])
            // Three overlapping jabot tiers with alternating pointed hems.
            for (y,width) in [(120,11),(128,9),(137,7)] {
                panel("b7afbd",[(-width,y),(width,y-2),(width-1,y+4),(width-4,y+6),(1,y+9),
                                (-3,y+6),(-width+3,y+7)])
                panel("f8efe7",[(-width,y),(-2,y+2),(width,y-2),(width-2,y+3),(width-5,y+4),
                                (0,y+7),(-3,y+4),(-width+2,y+5)])
                panel("fffbec",[(-width+1,y),(-2,y+2),(width-1,y-2),(2,y+2),(-4,y+3)])
            }
            paired("4c365f",[(14,116),(24,114),(27,119),(22,126),(17,126),(22,129),
                               (16,137),(9,150),(12,131)])
            paired("9066b5",[(15,116),(23,115),(24,119),(19,125),(14,127),(19,129),
                               (13,137),(10,145),(13,131)])
            // Prince's right shoulder carries the asymmetric silver studs.
            panel("534660",[(-14,116),(-23,115),(-31,120),(-32,124),(-25,127),(-17,124)])
            for (px,py) in [(-28,121),(-24,119),(-20,118),(-27,125),(-23,123),(-19,122)] {
                let sx=x(px)
                rect("b9b8c1",sx-1,py,2,2); pixel(sx-1,py,"fff9e8")
            }
            for y in [154,162,170] where y < hem-2 {
                rect("aaa5ba",x(10),y,2,3); pixel(x(10),y,"f4e8dc")
            }
            for (x0,y,t) in cuffs {
                poly("bdb6c3",[(x0-7,y-5-t),(x0+6,y-5+t),(x0+7,y+4+t),(x0+2,y+3),
                               (x0-1,y+5),(x0-4,y+3),(x0-7,y+4-t)])
                poly("f3ece6",[(x0-6,y-4-t),(x0+5,y-4+t),(x0+6,y+2+t),(x0+2,y+1),
                               (x0,y+3),(x0-4,y+1),(x0-6,y+2-t)])
            }
        } else {
            // A liquid-lamé tunic drapes from the neckline, with continuous
            // ribbon-shaped highlights across each half instead of sequins.
            panel("a34d29",[(-17,116),(-7,119),(0,120),(10,117),(17,115),(15,122),
                            (8,127),(0,130),(-11,125)])
            panel("f39446",[(-15,116),(-4,119),(1,121),(13,117),(15,117),(11,122),(0,127),(-8,123)])
            panel("ffd488",[(-13,117),(-5,120),(1,122),(12,118),(9,121),(1,124),(-7,122)])
            panel("d56630",[(-22,126),(-12,128),(-9,139),(-2,149),(-1,154),(-8,147),(-16,137)])
            panel("ffae59",[(-23,125),(-15,129),(-13,135),(-8,141),(-7,144),(-13,139),(-19,134)])
            panel("ffc378",[(-23,125),(-16,128),(-14,132),(-17,130)])
            panel("c05b2c",[(13,128),(23,123),(22,132),(14,143),(4,148),(9,140)])
            panel("ffab55",[(13,131),(23,125),(20,132),(14,137),(10,139)])
            panel("ffcb7b",[(15,132),(21,128),(17,133),(14,135)])
            panel("db672e",[(-23,158),(-15,152),(-8,154),(-1,158),(2,160),(-8,157),(-18,158)])
            panel("ffa951",[(-22,160),(-14,157),(-7,158),(-14,159),(-18,162)])
            panel("f69a49",[(4,167),(14,163),(22,156),(23,158),(16,166),(8,168)])
            rect("b8572c",waist.left,hem-2,waist.right-waist.left,3)
            rect("f29244",waist.left+2,hem-3,waist.right-waist.left-4,1)
            // Close-spaced wood beads sit over the orange cloth.
            for (px,y) in [(-12,119),(-11,122),(-9,125),(-7,128),(-4,131),(-1,133),
                           (2,133),(5,131),(8,128),(10,125),(12,122),(13,119)] {
                rect("654536",x(px)-1,y,3,3)
                pixel(x(px)-1,y,"b5855c")
            }
            for (hip,ankle,bottom) in legs {
                let start=hem+1
                poly("bd5b31",[(hip-6,start),(hip+4,start),(ankle+7,bottom-2),(ankle+13,bottom),
                               (ankle+8,bottom+2),(ankle-10,bottom),(ankle-12,bottom-2)])
                poly("eb893d",[(hip-5,start),(hip+1,start),(ankle+2,bottom-5),(ankle+10,bottom),
                               (ankle+6,bottom+1),(ankle-9,bottom-2)])
                poly("ffb15d",[(hip-3,start),(hip-1,start),(ankle-1,bottom-8),(ankle+4,bottom-3),
                               (ankle+1,bottom-3),(ankle-4,bottom-7)])
            }
            for (wx,y,t) in cuffs {
                poly("d56a30",[(wx-6,y-5-t),(wx+6,y-5+t),(wx+7,y+3+t),(wx-7,y+3-t)])
                poly("ffb765",[(wx-6,y-4-t),(wx+5,y-3+t),(wx+6,y-1+t),(wx-4,y-2-t)])
            }
        }
    }
}
