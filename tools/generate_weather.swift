// Additive pixel accessories and sparse weather decoration for Yecatz.
// Run from repository root. Existing character images are read, never rewritten.
import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let output = root.appendingPathComponent("Assets/Weather", isDirectory: true)
let previews = root.appendingPathComponent("previews", isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: previews, withIntermediateDirectories: true)

func bitmap(_ width: Int, _ height: Int) -> NSBitmapImageRep {
    let b = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bitmapFormat: .alphaNonpremultiplied,
        bytesPerRow: width * 4, bitsPerPixel: 32)!
    memset(b.bitmapData!, 0, b.bytesPerRow * height)
    return b
}
func load(_ relative: String) throws -> NSBitmapImageRep {
    let original = NSBitmapImageRep(data: try Data(contentsOf: root.appendingPathComponent(relative)))!.cgImage!
    let b = bitmap(original.width, original.height)
    let ctx = CGContext(data: b.bitmapData, width: original.width, height: original.height, bitsPerComponent: 8,
        bytesPerRow: b.bytesPerRow, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(original, in: CGRect(x: 0, y: 0, width: original.width, height: original.height))
    return b
}
func save(_ image: NSBitmapImageRep, _ path: URL) throws {
    try image.representation(using: .png, properties: [:])!.write(to: path)
}
struct Canvas {
    let image: NSBitmapImageRep
    var offsetX = 0
    func pixel(_ x: Int, _ y: Int, _ hex: String, alpha: UInt8 = 255) {
        let x = x + offsetX
        guard x >= 0, x < image.pixelsWide, y >= 0, y < image.pixelsHigh else { return }
        let v = UInt32(hex, radix: 16)!
        let p = image.bitmapData! + y * image.bytesPerRow + x * 4
        p[0] = UInt8((v >> 16) & 255); p[1] = UInt8((v >> 8) & 255)
        p[2] = UInt8(v & 255); p[3] = alpha
    }
    func rect(_ color: String, _ x: Int, _ y: Int, _ w: Int, _ h: Int, alpha: UInt8 = 255) {
        for yy in y..<(y+h) { for xx in x..<(x+w) { pixel(xx, yy, color, alpha: alpha) } }
    }
    func stamp(_ rows: [String], _ palette: [Character: String], x: Int, y: Int, scaleX: Double = 1, alpha: UInt8 = 255) {
        for (row, line) in rows.enumerated() { for (column, symbol) in line.enumerated() {
            if let color = palette[symbol] {
                pixel(x + Int((Double(column) * scaleX).rounded()), y + row, color, alpha: alpha)
            }
        } }
    }
}

let names = ["leaf", "lemon", "maple", "frost", "drop"]
let colors: [Character: String] = [
    "o": "272329", "b": "b79860", "B": "e0c58a",
    "g": "4f7957", "G": "7ca15d", "h": "b8cc88",
    "y": "b99a3f", "Y": "e3be51", "H": "fff1a4",
    "r": "8b4c36", "R": "cf7547", "S": "f2b968",
    "c": "5f8b9f", "C": "a7c8cc", "W": "eef5e7",
    "d": "426977", "D": "78b7c8", "L": "c3e6dd"
]
let pins: [String: [String]] = [
    "leaf": [
        "        oo   ",
        "       oGGo  ",
        "      oGhGGo ",
        "      oGGgo  ",
        "       ogo   ",
        "   oo  bB    ",
        "  oGGo b     ",
        " oGhGGoB     ",
        "  oGGgbB     ",
        "   oooBo     ",
        "      Bo     ",
        "     oBo     ",
        "     oo      "
    ],
    "lemon": [
        "      oo     ",
        "     oGGo    ",
        "  oooogoo    ",
        " ooYYYYYoo   ",
        " oYHHYYYYyo  ",
        "oYHHYYYYYYyo ",
        "oYYYYYYYYYyo ",
        " oYYYYYYYYoo ",
        "  oYYYYYyoo  ",
        "   oooooo    "
    ],
    "maple": [
        "      o      ",
        "     oRo     ",
        "  o  oRRo o  ",
        "  oRoRRRoRo  ",
        "oRRRRRRRRRRo ",
        " oRRRSSSRRo  ",
        "  oRRSSSRRo  ",
        " oRRRRSRRRRo ",
        "  oooBSooo   ",
        "     oBo     ",
        "      Bo     ",
        "      oo     "
    ],
    "frost": [
        "     c c     ",
        "     CWC     ",
        " c   cWc   c ",
        " CW   W   WC ",
        "  CW  W  WC  ",
        "c  CWWWWWC  c",
        "CWWWWWWWWWWWC",
        "c  CWWWWWC  c",
        "  CW  W  WC  ",
        " CW   W   WC ",
        " c   cWc   c ",
        "     CWC     ",
        "     c c     "
    ],
    "drop": [
        "      o      ",
        "     oDo     ",
        "    oDDDo    ",
        "    oDLDo    ",
        "   oDLLDDo   ",
        "  oDLLDDDdo  ",
        "  oDLDDDDdo  ",
        "  oDDDDDDdo  ",
        "   oDDDddo   ",
        "    oodoo    ",
        "     ooo     "
    ]
]

for sprite in ["cat", "cat-blink", "cat-entry"] {
    let original = try load("Assets/\(sprite).png")
    let entry = sprite == "cat-entry", cells = entry ? 4 : 1
    for name in names {
        let small = bitmap(180 * cells, 220)
        for cell in 0..<cells {
            let side = entry && cell < 3
            let x = entry ? (side ? 87 : 98) : 106
            Canvas(image: small, offsetX: cell * 180).stamp(pins[name]!, colors,
                x: x, y: 127, scaleX: side ? 0.77 : 1)
        }
        let layer = bitmap(original.pixelsWide, original.pixelsHigh)
        var counts = Array(repeating: 0, count: cells)
        for y in 0..<layer.pixelsHigh { for x in 0..<layer.pixelsWide {
            let sx = x * small.pixelsWide / layer.pixelsWide
            let sy = y * 220 / layer.pixelsHigh
            let src = small.bitmapData! + sy * small.bytesPerRow + sx * 4
            guard src[3] != 0 else { continue }
            precondition((120..<145).contains(sy), "A weather pin must never reach the head or hands")
            let base = original.bitmapData! + y * original.bytesPerRow + x * 4
            guard base[3] != 0 else { continue }
            let dst = layer.bitmapData! + y * layer.bytesPerRow + x * 4
            dst[0] = src[0]; dst[1] = src[1]; dst[2] = src[2]; dst[3] = base[3]
            counts[min(cells - 1, x * cells / layer.pixelsWide)] += 1
        } }
        precondition(counts.allSatisfy { $0 > 50 }, "Every entry frame needs its own pin")
        try save(layer, output.appendingPathComponent("\(sprite)-pin-\(name).png"))
        print("\(sprite)-pin-\(name): \(layer.pixelsWide)×\(layer.pixelsHigh), per-frame coverage \(counts)")
    }
}

let moods = ["sun", "moon", "cloud", "rain", "snow", "fog", "storm"]
let weatherColors: [Character: String] = ["o":"888b8c", "C":"e1e5de", "W":"f7f4e9", "S":"bfcdd0"]
let cloud = [
    "        ooooooo       ",
    "      ooWWWWWWWoo     ",
    "   oooWWWWWWWWWWWoo   ",
    " ooWWWWWWWWWWWWWWWWoo ",
    "oWWWWWWWWWWWWWWWWWWWWo",
    "oCCCCCCCCCCCCCCCCCCCCo",
    " oSSSSSSSSSSSSSSSSSSo ",
    "  oooooooooooooooooo  "
]
func spark(_ canvas: Canvas, _ x: Int, _ y: Int, _ color: String, small: Bool = false) {
    let reach = small ? 1 : 2
    canvas.rect(color, x, y-reach, 1, reach*2+1, alpha: 205)
    canvas.rect(color, x-reach, y, reach*2+1, 1, alpha: 205)
}
func background(_ name: String) -> NSBitmapImageRep {
    let image = bitmap(220, 265), c = Canvas(image: image)
    switch name {
    case "sun":
        c.stamp(["   ooooo   "," ooYYYYYoo "," oYYYYYYYo ","oYYYHHYYYYo","oYYHHYYYYYo","oYYYYYYYYYo"," oYYYYYYYo "," ooYYYYYoo ","   ooooo   "],
            ["o":"b99b62","Y":"ecc77d","H":"fff0ba"], x: 20, y: 92, alpha: 225)
        c.rect("c9a96c",25,85,1,3,alpha:210); c.rect("c9a96c",25,105,1,3,alpha:210)
        c.rect("c9a96c",13,96,3,1,alpha:210); c.rect("c9a96c",35,96,3,1,alpha:210)
        c.pixel(17,89,"c9a96c",alpha:210); c.pixel(33,104,"c9a96c",alpha:210)
        spark(c,192,158,"c5ae7b"); spark(c,180,207,"d0bb91",small:true)
    case "moon":
        c.stamp(["    oooooo   ","  ooWWWWo    "," ooWWWWo     ","oWWWWW o     ","oWWWWo       ","oWWWWo       ","oWWWWWo      "," ooWWWWWoo   ","  ooWWWWWWoo ","    ooooooo  "],
            ["o":"9a9b9d","W":"e2dcc2"], x: 20, y: 92, alpha: 225)
        spark(c,41,83,"b8b4a0",small:true); spark(c,193,153,"b9bec6")
        spark(c,181,202,"b5bac0",small:true)
    case "cloud":
        c.stamp(cloud,weatherColors,x:13,y:94,alpha:220)
        c.stamp(cloud,weatherColors,x:180,y:175,alpha:190)
        c.rect("c7cfca",24,113,11,1,alpha:140)
    case "rain":
        c.stamp(cloud,weatherColors,x:12,y:89,alpha:220)
        for (x,y) in [(18,104),(27,111),(36,104),(188,170),(199,188)] {
            c.rect("8baeb8",x,y,1,4,alpha:205); c.pixel(x-1,y+4,"a9c8ca",alpha:190)
        }
        c.rect("abc2c3",185,208,13,1,alpha:140)
    case "snow":
        c.stamp(cloud,weatherColors,x:12,y:89,alpha:200)
        for (x,y) in [(20,112),(35,123),(190,167),(181,208)] {
            spark(c,x,y,"9eafb8")
            c.pixel(x-1,y-1,"d1ddd9",alpha:220); c.pixel(x+1,y+1,"d1ddd9",alpha:220)
        }
    case "fog":
        for (x,y,w) in [(11,94,27),(17,100,28),(7,106,24),(17,112,22),(181,173,26),(174,179,29),(185,185,24)] {
            c.rect("9faeae",x,y,w,1,alpha:150)
            c.rect("d6ded6",x+4,y+1,max(3,w-7),1,alpha:130)
        }
    case "storm":
        c.stamp(cloud,["o":"777f8b","C":"a8b2bd","W":"c7cfd2","S":"8997a4"],x:12,y:89,alpha:220)
        c.stamp(["   YY ","  YY  "," YYY  ","YYYYYY","   YY ","  YY  ","  Y   "],
                ["Y":"ddbd7d"],x:21,y:103,alpha:225)
        for (x,y) in [(185,169),(196,183)] { c.rect("8ba1b3",x,y,1,4,alpha:185) }
        spark(c,182,211,"a8b1b4",small:true)
    default: preconditionFailure("Unknown weather background")
    }
    var count = 0
    for y in 0..<265 { for x in 0..<220 {
        let alpha = image.bitmapData![y*image.bytesPerRow+x*4+3]
        if alpha > 0 {
            precondition(y >= 70 && y < 235 && (x < 52 || x >= 170), "Keep cat, text and buttons clear")
            count += 1
        }
    } }
    precondition(count > 30 && count < 1000, "The weather backdrop must remain sparse")
    return image
}
for mood in moods { try save(background(mood), output.appendingPathComponent("backdrop-\(mood).png")) }

// Preview export uses the same PNG pixels with nearest-neighbour sampling at the
// actual desktop size. This is not another sprite or a replacement character.
func compose(_ target: NSBitmapImageRep, _ source: NSBitmapImageRep, x: Int, y: Int, width: Int, height: Int, cell: Int = 0, cells: Int = 1) {
    let cellWidth = source.pixelsWide / cells
    for yy in 0..<height { for xx in 0..<width {
        let sx = cell*cellWidth + xx*cellWidth/width, sy = yy*source.pixelsHigh/height
        let src = source.bitmapData! + sy*source.bytesPerRow + sx*4
        let dst = target.bitmapData! + (y+yy)*target.bytesPerRow + (x+xx)*4
        let a = Int(src[3])
        for channel in 0..<3 { dst[channel] = UInt8((Int(src[channel])*a+Int(dst[channel])*(255-a))/255) }
        dst[3] = 255
    } }
}
func preview(_ columns: Int, _ rows: Int) -> NSBitmapImageRep {
    let image = bitmap(columns*220, rows*265)
    Canvas(image:image).rect("ede9e1",0,0,image.pixelsWide,image.pixelsHigh)
    return image
}
let base = try load("Assets/cat.png")
let pinPreview = preview(5,1)
for (i,pin) in names.enumerated() {
    compose(pinPreview,base,x:i*220+20,y:41,width:180,height:220)
    compose(pinPreview,try load("Assets/Weather/cat-pin-\(pin).png"),x:i*220+20,y:41,width:180,height:220)
}
try save(pinPreview,previews.appendingPathComponent("weather-pins.png"))
let entryBase = try load("Assets/cat-entry.png")
let entryPreview = preview(4,5)
for (row,pin) in names.enumerated() {
    let overlay = try load("Assets/Weather/cat-entry-pin-\(pin).png")
    for cell in 0..<4 {
        compose(entryPreview,entryBase,x:cell*220+20,y:row*265+41,width:180,height:220,cell:cell,cells:4)
        compose(entryPreview,overlay,x:cell*220+20,y:row*265+41,width:180,height:220,cell:cell,cells:4)
    }
}
try save(entryPreview,previews.appendingPathComponent("weather-entry.png"))
let backgroundPreview = preview(7,1)
for (i,mood) in moods.enumerated() {
    compose(backgroundPreview,background(mood),x:i*220,y:0,width:220,height:265)
    compose(backgroundPreview,base,x:i*220+20,y:41,width:180,height:220)
    compose(backgroundPreview,try load("Assets/Weather/cat-pin-\(names[i % names.count]).png"),x:i*220+20,y:41,width:180,height:220)
}
try save(backgroundPreview,previews.appendingPathComponent("weather-backdrops.png"))

// One documentation image illustrates the actual season/weather/temperature
// rules. Labels belong only to the preview, never to the desktop backdrop.
let scenes = [
    ("SPRING 14C", "sun", "leaf", "waistcoat", ""),
    ("SUMMER 28C", "sun", "lemon", "", ""),
    ("AUTUMN 12C", "cloud", "maple", "waistcoat", ""),
    ("SNOW 3C", "snow", "frost", "", "scarf-charcoal"),
    ("RAIN 18C", "rain", "drop", "", ""),
    ("NIGHT 20C", "moon", "lemon", "", "")
]
let rulePreview = bitmap(660, 600)
Canvas(image:rulePreview).rect("ede9e1",0,0,660,600)
for (i, scene) in scenes.enumerated() {
    let x = (i % 3) * 220, y = (i / 3) * 300 + 35
    compose(rulePreview,background(scene.1),x:x,y:y,width:220,height:265)
    compose(rulePreview,base,x:x+20,y:y+41,width:180,height:220)
    if !scene.3.isEmpty {
        compose(rulePreview,try load("Assets/Wardrobe/cat-clothes-\(scene.3).png"),x:x+20,y:y+41,width:180,height:220)
    }
    if !scene.4.isEmpty {
        compose(rulePreview,try load("Assets/Wardrobe/cat-accessory-\(scene.4).png"),x:x+20,y:y+41,width:180,height:220)
    }
    compose(rulePreview,try load("Assets/Weather/cat-pin-\(scene.2).png"),x:x+20,y:y+41,width:180,height:220)
}
let glyphs: [Character: [String]] = [
    "A":["01110","10001","10001","11111","10001","10001","10001"],
    "C":["01111","10000","10000","10000","10000","10000","01111"],
    "E":["11111","10000","10000","11110","10000","10000","11111"],
    "G":["01111","10000","10000","10111","10001","10001","01111"],
    "H":["10001","10001","10001","11111","10001","10001","10001"],
    "I":["11111","00100","00100","00100","00100","00100","11111"],
    "M":["10001","11011","10101","10101","10001","10001","10001"],
    "N":["10001","11001","11001","10101","10011","10011","10001"],
    "O":["01110","10001","10001","10001","10001","10001","01110"],
    "P":["11110","10001","10001","11110","10000","10000","10000"],
    "R":["11110","10001","10001","11110","10100","10010","10001"],
    "S":["01111","10000","10000","01110","00001","00001","11110"],
    "T":["11111","00100","00100","00100","00100","00100","00100"],
    "U":["10001","10001","10001","10001","10001","10001","01110"],
    "W":["10001","10001","10001","10101","10101","11011","10001"],
    "0":["01110","10001","10011","10101","11001","10001","01110"],
    "1":["00100","01100","00100","00100","00100","00100","01110"],
    "2":["01110","10001","00001","00010","00100","01000","11111"],
    "3":["11110","00001","00001","01110","00001","00001","11110"],
    "4":["00010","00110","01010","10010","11111","00010","00010"],
    "8":["01110","10001","10001","01110","10001","10001","01110"]
]
for (i, scene) in scenes.enumerated() {
    let x = (i % 3) * 220 + (220 - scene.0.count * 12) / 2
    let y = (i / 3) * 300 + 12
    for (index, symbol) in scene.0.enumerated() {
        guard let rows = glyphs[symbol] else { continue }
        for (row,line) in rows.enumerated() { for (column,bit) in line.enumerated() where bit == "1" {
            Canvas(image:rulePreview).rect("655d65",x+index*12+column*2,y+row*2,2,2)
        } }
    }
}
let media = root.appendingPathComponent("docs/media",isDirectory:true)
try FileManager.default.createDirectory(at:media,withIntermediateDirectories:true)
try save(rulePreview,media.appendingPathComponent("weather-outfits.png"))
print("Weather assets verified: 15 full-size overlays + 7 transparent 220×265 backdrops; original assets unchanged.")
