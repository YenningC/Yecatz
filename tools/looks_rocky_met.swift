// The two Met looks share the original fitted jacket and its moving sleeves.
// Template coordinates follow the torso centre; the blanket and kilt have
// separate silhouettes that can overhang the suit at their loose edges.
extension Canvas {
    func drawRockyMet(_ kind: String, center c: Int, side: Bool, cell: Int?) {
        let waist: (Int,Int)
        switch cell {
        case 0?: waist = (67,108)
        case 1?: waist = (71,110)
        case 2?: waist = (66,105)
        case 3?: waist = (63,108)
        default: waist = (60,120)
        }
        let hem = cell.map { $0 < 2 ? 170 : 173 } ?? 177
        func px(_ x: Int) -> Int {
            let scale = side ? (x < 0 ? 0.45 : 1.04) : (cell == nil ? 1.0 : (x < 0 ? 0.74 : 0.96))
            return c + Int((Double(x)*scale).rounded())
        }
        func panel(_ color: String, _ pts: [(Int,Int)]) {
            poly(color,pts.map { (px($0.0),$0.1) })
        }
        let dark = kind == "rocky-quilt" ? "2d2930" : "29292d"
        rect(dark,waist.0,148,waist.1-waist.0,hem-148)
        panel(dark,[(-26,119),(-18,115),(0,119),(19,115),(28,121),(24,hem),(-23,hem)])
        panel("aaa6a7",[(-19,115),(-6,118),(4,119),(17,116),(14,129),(1,153),(-12,133)])
        panel("eeebe4",[(-15,116),(-2,119),(3,119),(15,117),(11,129),(1,148),(-9,132)])
        for dir in [-1,1] {
            let points = [(17,115),(25,117),(25,121),(18,125),(22,128),(1,151),(9,133)]
            panel("424149",points.map { ($0.0*dir,$0.1) })
            panel("55535a",[(17*dir,117),(22*dir,118),(16*dir,124),(18*dir,124),(6*dir,141),(12*dir,129)])
        }
        if kind == "rocky-quilt" {
            // Satin bow tie still visible above the dipped blanket edge.
            panel("231f26",[(-9,120),(-3,121),(0,123),(3,121),(9,120),(8,126),(2,125),(-2,125),(-8,126)])
            panel("5b525a",[(-8,121),(-3,123),(-7,123)])
        } else {
            panel("262428",[(-4,119),(3,120),(4,122),(1,125),(4,137),(1,146),(-3,138),(-1,125),(-4,123)])
            panel("4f4c50",[(1,126),(2,128),(3,137),(2,139)])
            for y in [146,153] {
                rect("191c22",px(3),y,3,3)
                pixel(px(3),y,"77737a")
            }
        }

        let cloth = Canvas(image:bitmap(180,220))
        if kind == "rocky-quilt" {
            // A turned-back yellow binding tracks the diagonal where the quilt
            // opens at the neck. Grandmother's flower-garden blocks are woven
            // across the cloth, curving slightly at two downward folds.
            let edge = "66513d", binding = "dfb952", field = "dac595"
            func drape(_ col:String,_ pts:[(Int,Int)]) { cloth.poly(col,pts.map { (px($0.0),$0.1) }) }
            drape(edge,[(13,116),(23,114),(32,117),(39,124),(42,136),(44,hem-7),(39,hem-4),
                        (36,hem+8),(27,hem+14),(11,hem+11),(0,hem+6),(-15,hem+5),(-30,hem-1),
                        (-32,hem-11),(-26,hem-14),(-23,hem-24),(-19,145),(-9,146),(3,141),(14,132),(18,125)])
            drape(binding,[(14,117),(24,116),(31,119),(37,125),(40,138),(42,hem-9),(37,hem-5),
                           (34,hem+7),(26,hem+11),(12,hem+9),(0,hem+4),(-14,hem+3),(-28,hem-2),
                           (-30,hem-10),(-24,hem-14),(-21,hem-23),(-19,148),(-8,149),(5,144),(16,134),(21,125)])
            drape(field,[(21,119),(28,119),(35,124),(38,136),(39,hem-10),(34,hem-5),(32,hem+6),
                         (26,hem+9),(13,hem+7),(0,hem+2),(-14,hem+1),(-26,hem-3),(-28,hem-9),
                         (-22,hem-13),(-19,hem-22),(-18,151),(-7,152),(6,147),(19,136),(24,125)])
            // The other end is folded back over the far shoulder. Its ochre
            // underside and triangular fold keep the wrap readable from afar.
            drape(edge,[(-20,116),(-30,119),(-36,126),(-38,136),(-35,145),
                        (-30,153),(-30,160),(-23,155),(-20,144),(-24,130),(-16,119)])
            drape(binding,[(-22,118),(-29,121),(-34,126),(-36,136),(-33,144),
                           (-29,150),(-29,156),(-24,153),(-22,144),(-26,131),(-19,121)])
            drape(field,[(-26,121),(-31,124),(-33,131),(-33,137),(-28,146),
                         (-26,151),(-24,144),(-28,130),(-23,123)])
            // Join the shoulder roll across the back of the neck, behind the
            // shirt front, and leave a little bow tie visible in the opening.
            drape("b39150",[(11,117),(20,114),(29,116),(34,121),(30,121),(23,117),(16,119)])
            // Read and write only the field, leaving the gold binding intact.
            let flowers = [("a34c4a","c57b66","dfa240"),("476d77","69969a","d49c59"),
                           ("c68a56","d4a06d","59756d"),("747f53","95a06d","d7ae66"),
                           ("94708b","bc90a0","dfaf70")]
            let petals = ["  011100  "," 02111220 ","0221112220","2223332220","0223332200",
                          " 044344410"," 444144110"," 044111100","  001110  "].map { Array($0.utf8) }
            for y in 117...hem+11 {
                for x in px(-38)...px(43) {
                    let p = cloth.image.bitmapData! + y*cloth.image.bytesPerRow+x*4
                    guard p[3] != 0, p[0] == 0xda, p[1] == 0xc5 else { continue }
                    let projected = Int((Double(x-c)/(x < c && side ? 0.6 : 1.0)).rounded())+80
                    let fold = projected > 104 ? 3 : (projected > 79 ? 1 : 0)
                    let v = y-115 + projected/12 + fold
                    let blockRow = v/10, col = projected + (blockRow%2)*6
                    let blockCol = col/12, ix = col%12, iy=v%10
                    let palette = flowers[(blockRow*3+blockCol)%flowers.count]
                    // Interleave old printed cotton, plain pieces and little
                    // rosettes. The sawtooth blocks read as patchwork at 1×.
                    switch (blockRow + 2*blockCol)%4 {
                    case 0:
                        cloth.pixel(x,y, ix+iy < 10 ? palette.0 : palette.1)
                        if ix+iy==9 { cloth.pixel(x,y,"d4b77d") }
                    case 2:
                        cloth.pixel(x,y, (ix/3 + iy/3)%2==0 ? palette.1 : palette.0)
                        if iy==0 { cloth.pixel(x,y,"cca764") }
                    default:
                        if ix < 10, iy < 9 {
                            switch petals[iy][ix] {
                            case 49,50: cloth.pixel(x,y,palette.0)
                            case 51: cloth.pixel(x,y,palette.2)
                            case 52: cloth.pixel(x,y,palette.1)
                            default: break
                            }
                        }
                    }
                }
            }
            drape("b6954c",[(0,hem+2),(9,hem-14),(5,hem-3),(4,hem+3)])
            drape("c8a447",[(25,hem+8),(27,hem-10),(29,hem-16),(28,hem+7)])
            drape("f1d67d",[(14,117),(19,118),(23,125),(19,133),(11,141),(14,135),(20,126)])
        } else if kind == "rocky-kilt" {
            let left = waist.0-2, right = waist.1+3
            let top = hem-16, longPoint = hem+18
            // The short side reveals the left knee, the long flap drops beyond
            // the right knee. Pattern pitch follows the perspective of the hips.
            let silhouette = [(left+2,top+3),(right-5,top),(right+1,hem+3),(right,longPoint-2),
                              (right-7,longPoint),(right-15,longPoint-1),(c+3,hem+8),(c-6,hem+3),
                              (left+3,hem),(left-2,hem-3)]
            cloth.poly("382831",silhouette)
            for y in top+1..<longPoint {
                for x in left-2...right {
                    let p = cloth.image.bitmapData! + y*cloth.image.bytesPerRow+x*4
                    guard p[3] != 0,
                          cloth.image.bitmapData![(y+1)*cloth.image.bytesPerRow + x*4+3] != 0 else { continue }
                    let breadth = max(1,right-left)
                    let u = (x-left+3)*62/breadth + (y-top)/12
                    let v = y-top + (right-x)/15
                    let warp = u%13, weft = v%11
                    let broad = warp<4, cross = weft<3
                    let tone: String
                    if broad && cross { tone="32373b" }
                    else if broad { tone="485048" }
                    else if cross { tone="674148" }
                    else if warp==8 || weft==6 { tone = (warp==8 && weft==6) ? "f6cd99" : "ca8f70" }
                    else if warp==10 || weft==8 { tone="753a40" }
                    else { tone="a34847" }
                    cloth.pixel(x,y,tone)
                }
            }
            cloth.poly("59424a",[(right-17,top+3),(right-15,top+2),(right-13,longPoint-3),(right-15,longPoint-5)])
            // Two distinct belts and brushed metal buckles above the kilt.
            for i in 0...1 {
                let by = top-3+i*4, middle=c+i*5
                cloth.poly("211f24",[(left+4,by+1),(right-5,by-3),(right-4,by+1),(left+4,by+5)])
                cloth.rect("aa9a83",middle-3,by-1,7,4)
                cloth.rect("39343a",middle-1,by,3,2)
                cloth.pixel(middle-3,by-1,"ecd9b5")
            }
            let knee: (Int,Int)
            switch cell {
            case 0?: knee=(72,181)
            case 1?: knee=(74,182)
            case 2?: knee=(76,183)
            case 3?: knee=(74,184)
            default: knee=(73,184)
            }
            for (dx,dy) in [(0,0),(4,3),(-2,5),(1,7),(5,8),(-3,10)] {
                rect("c6c8c0",knee.0+dx,knee.1+dy,2,2)
                pixel(knee.0+dx,knee.1+dy,"fcf1d3")
            }
        } else { preconditionFailure("Unknown Rocky Met look") }

        for y in 114..<200 { for x in 30..<150 {
            let src = cloth.image.bitmapData! + y*cloth.image.bytesPerRow + x*4
            guard src[3] != 0 else { continue }
            let dst = image.bitmapData! + y*image.bytesPerRow + (x+offset)*4
            dst[0]=src[0]; dst[1]=src[1]; dst[2]=src[2]; dst[3]=254
        } }
    }
}
