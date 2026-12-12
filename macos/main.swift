import Cocoa
import CoreText

private enum PixelType {
    static let font: NSFont = {
        if let url = Bundle.main.url(forResource: "pixel-zh-hans", withExtension: "ttf"),
           let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
           let descriptor = descriptors.first,
           let name = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            if let font = NSFont(name: name, size: 12) { return font }
        }
        return NSFont.monospacedSystemFont(ofSize: 12, weight: .medium)
    }()

    static func drawBubble(_ text: String) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: NSColor(srgbRed: 0.18, green: 0.13, blue: 0.16, alpha: 1)
        ]
        let string = text as NSString
        let size = string.size(withAttributes: attributes)
        let width = min(214, max(56, ceil(size.width) + 20))
        let x = floor((220 - width) / 2)
        let y: CGFloat = 232
        let border = NSColor(srgbRed: 0.18, green: 0.13, blue: 0.16, alpha: 1)
        let paper = NSColor(srgbRed: 1, green: 0.96, blue: 0.90, alpha: 1)
        fill(NSRect(x: x, y: y + 2, width: width, height: 22), border)
        fill(NSRect(x: x + 2, y: y, width: width - 4, height: 26), border)
        fill(NSRect(x: x + 2, y: y + 4, width: width - 4, height: 18), paper)
        fill(NSRect(x: x + 4, y: y + 2, width: width - 8, height: 22), paper)
        fill(NSRect(x: 106, y: y - 4, width: 8, height: 4), border)
        fill(NSRect(x: 108, y: y - 2, width: 4, height: 6), paper)
        string.draw(at: NSPoint(x: floor((220 - size.width) / 2), y: floor(y + (26 - size.height) / 2)),
                    withAttributes: attributes)
    }
}

private func fill(_ rect: NSRect, _ color: NSColor) {
    color.setFill()
    NSBezierPath(rect: rect).fill()
}

private func polygon(_ points: [NSPoint]) -> NSBezierPath {
    let path = NSBezierPath()
    path.move(to: points[0])
    for point in points.dropFirst() { path.line(to: point) }
    path.close()
    return path
}

private func drawPixels(_ rows: [String], x: CGFloat, y: CGFloat, unit: CGFloat, colors: [Character: NSColor]) {
    for (row, line) in rows.reversed().enumerated() {
        for (column, pixel) in line.enumerated() {
            guard let color = colors[pixel] else { continue }
            fill(NSRect(x: x + CGFloat(column) * unit, y: y + CGFloat(row) * unit, width: unit, height: unit), color)
        }
    }
}

private func pixelColor(_ hex: String) -> NSColor? {
    guard let rgb = UInt32(hex, radix: 16) else { return nil }
    return NSColor(srgbRed: CGFloat(rgb >> 16 & 255) / 255,
                   green: CGFloat(rgb >> 8 & 255) / 255,
                   blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

// Both desktop clients draw the same small sprites. Paws inherit the selected gloves.
private struct InteractionArt {
    let rows: [String]
    let colors: [Character: NSColor]

    static let sprites: [String: Self] = {
        struct Pattern: Decodable {
            let rows: [String]
            let colors: [String: String]?
        }
        guard let url = Bundle.main.url(forResource: "Interactions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let patterns = try? JSONDecoder().decode([String: Pattern].self, from: data) else { return [:] }
        return patterns.mapValues { pattern in
            var colors: [Character: NSColor] = [:]
            for (key, value) in pattern.colors ?? [:] {
                guard let code = key.first else { continue }
                colors[code] = pixelColor(String(value.dropFirst()))
            }
            return Self(rows: pattern.rows, colors: colors)
        }
    }()

    static func draw(_ name: String, x: CGFloat, y: CGFloat, unit: CGFloat,
                     alpha: CGFloat = 1, tint: [Character: NSColor]? = nil) {
        guard alpha > 0, let art = sprites[name] else { return }
        NSGraphicsContext.saveGraphicsState()
        let context = NSGraphicsContext.current?.cgContext
        context?.setShouldAntialias(false)
        context?.setAlpha(alpha)
        drawPixels(art.rows, x: x, y: y, unit: unit, colors: tint ?? art.colors)
        NSGraphicsContext.restoreGraphicsState()
    }
}

private enum Wardrobe {
    static var reading = false
    static var weather: WeatherLook?
    static private(set) var series = WardrobeCollection.allLooks.first { $0.id == UserDefaults.standard.string(forKey: "wardrobe.series") }
    static var lightPhase = 0
    static func setSeries(_ look: WardrobeLook?) {
        series = look
        if let look { UserDefaults.standard.set(look.id, forKey: "wardrobe.series") }
        else { UserDefaults.standard.removeObject(forKey: "wardrobe.series") }
    }
    static var pin: String? { series == nil && !secretStyle ? weather?.pin : nil }
    static var suit: String { series == nil ? saved("suit", default: "original") : "original" }
    static var tie: String { series == nil ? saved("tie", default: "original") : "original" }
    static var neck: String { series == nil ? saved("neck", default: (secretStyle ? nil : weather?.neck) ?? "none") : "none" }
    static var pocket: String { series == nil ? saved("pocket") : "none" }
    static var coat: String { series?.id ?? saved("coat", default: (secretStyle ? nil : weather?.coat) ?? "none") }
    static var gloves: String { series.map { $0.gloves ?? "none" } ?? saved("gloves") }
    static var mask: String { series.map { $0.id == "ye-yeezus" ? "jewel" : "none" } ?? saved("mask") }
    static var secretStyle: Bool { series == nil && UserDefaults.standard.bool(forKey: "wardrobe.secretStyle") }

    private static func saved(_ key: String, default fallback: String = "none") -> String {
        UserDefaults.standard.string(forKey: "wardrobe." + key) ?? fallback
    }
    static let dropoutPack = Bundle.main.url(forResource: "cat-dropout-pack", withExtension: "png", subdirectory: "Wardrobe")
        .flatMap(NSImage.init(contentsOf:))
    private static let entryDropoutPack = Bundle.main.url(forResource: "cat-entry-dropout-pack", withExtension: "png", subdirectory: "Wardrobe")
        .flatMap(NSImage.init(contentsOf:))

    static func choice(_ key: String) -> String {
        if key == "series" { return series?.id ?? "none" }
        if series == nil && (key == "neck" || key == "coat") { return saved(key, default: "auto") }
        switch key {
        case "suit": return suit
        case "tie": return tie
        case "neck": return neck
        case "pocket": return pocket
        case "coat": return coat
        case "gloves": return gloves
        case "mask": return mask
        default: return "none"
        }
    }

    static var coatFabric: NSColor? {
        if let series { return pixelColor(series.fabric) }
        switch coat {
        case "dropout-polo": return NSColor(srgbRed: 233/255, green: 144/255, blue: 165/255, alpha: 1)
        case "tyler-jacket": return NSColor(srgbRed: 148/255, green: 54/255, blue: 51/255, alpha: 1)
        case "parade-jacket": return NSColor(srgbRed: 223/255, green: 211/255, blue: 185/255, alpha: 1)
        case "silver-racer": return NSColor(srgbRed: 174/255, green: 187/255, blue: 200/255, alpha: 1)
        default: return nil
        }
    }

    static var fabric: NSColor {
        if let coatFabric { return coatFabric }
        switch suit {
        case "navy": return NSColor(srgbRed: 0.204, green: 0.27, blue: 0.40, alpha: 1)
        case "wine": return NSColor(srgbRed: 0.33, green: 0.185, blue: 0.235, alpha: 1)
        case "green": return NSColor(srgbRed: 0.20, green: 0.28, blue: 0.25, alpha: 1)
        default: return NSColor(srgbRed: 0.204, green: 0.192, blue: 0.208, alpha: 1)
        }
    }

    static func styled(_ name: String, secretStage: Int = 3) -> NSImage {
        let original = NSImage(contentsOf: Bundle.main.url(forResource: name, withExtension: "png")!)!
        guard pin != nil || suit != "original" || tie != "original" || neck != "none" || pocket != "none" || coat != "none" || gloves != "none" || mask != "none" || (secretStyle && secretStage > 0) || (reading && name != "cat-entry") else { return original }
        let result = NSImage(size: original.size)
        result.lockFocus()
        if coat == "dropout-polo", let pack = name == "cat-entry" ? entryDropoutPack : dropoutPack {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.imageInterpolation = .none
            pack.draw(in: NSRect(origin: .zero, size: original.size), from: .zero, operation: .sourceOver, fraction: 1)
            NSGraphicsContext.restoreGraphicsState()
        }
        original.draw(in: NSRect(origin: .zero, size: original.size))
        if mask == "jewel", let url = Bundle.main.url(forResource: "\(name)-clothes-jewel-erase", withExtension: "png", subdirectory: "Wardrobe"), let eraser = NSImage(contentsOf: url) {
            eraser.draw(in: NSRect(origin: .zero, size: original.size), from: .zero, operation: .destinationOut, fraction: 1)
        }
        for (part, value) in [("suit", suit), ("tie", tie)] where value != "original" {
            if let url = Bundle.main.url(forResource: "\(name)-\(part)-\(value)", withExtension: "png", subdirectory: "Wardrobe"),
               let layer = NSImage(contentsOf: url) {
                layer.draw(in: NSRect(origin: .zero, size: original.size))
            }
        }
        if coat != "none", let url = Bundle.main.url(forResource: "\(name)-clothes-\(coat)", withExtension: "png", subdirectory: "Wardrobe"), let layer = NSImage(contentsOf: url) {
            layer.draw(in: NSRect(origin: .zero, size: original.size))
        }
        if let pin, let url = Bundle.main.url(forResource: "\(name)-pin-\(pin)", withExtension: "png", subdirectory: "Weather"), let layer = NSImage(contentsOf: url) {
            layer.draw(in: NSRect(origin: .zero, size: original.size))
        }
        for value in [neck, pocket] where value != "none" {
            if let url = Bundle.main.url(forResource: "\(name)-accessory-\(value)", withExtension: "png", subdirectory: "Wardrobe"),
               let layer = NSImage(contentsOf: url) {
                layer.draw(in: NSRect(origin: .zero, size: original.size))
            }
        }
        for value in [gloves, mask] where value != "none" {
            if let url = Bundle.main.url(forResource: "\(name)-clothes-\(value)", withExtension: "png", subdirectory: "Wardrobe"), let layer = NSImage(contentsOf: url) {
                layer.draw(in: NSRect(origin: .zero, size: original.size))
            }
        }
        if secretStyle && secretStage > 0 {
            let prefix = name == "cat-entry" ? "entry-" : ""
            for layerName in ["headphones", "glasses", "gold-chain"].prefix(secretStage) {
                if let url = Bundle.main.url(forResource: prefix + layerName, withExtension: "png", subdirectory: "Easter"),
                   let layer = NSImage(contentsOf: url) {
                    layer.draw(in: NSRect(origin: .zero, size: original.size))
                }
            }
        }
        if reading && name != "cat-entry", let url = Bundle.main.url(forResource: "reading-glasses", withExtension: "png"), let layer = NSImage(contentsOf: url) {
            layer.draw(in: NSRect(origin: .zero, size: original.size))
        }
        result.unlockFocus()
        return result
    }
    // Load only the selected collection's small transparent effects when changing outfits.
    // The same front layers can be composed onto the standing and blinking bodies.
    static func effectLayers(_ name: String) -> [[NSImage]] {
        guard let series, series.frames > 0 else { return [] }
        let effects = series.effects.filter { !(reading && $0 == "eyes") }
        guard !effects.isEmpty else { return [] }
        return (0..<series.frames).map { phase in
            effects.compactMap { effect in
                let filename = "\(name)-\(series.id)-\(effect)-\(phase)"
                return Bundle.main.url(forResource: filename, withExtension: "png", subdirectory: "Wardrobe/Looks")
                    .flatMap(NSImage.init(contentsOf:))
            }
        }
    }

    static func frames(_ name: String, stage: Int, layers: [[NSImage]]) -> [NSImage] {
        let base = styled(name, secretStage: stage)
        guard layers.contains(where: { !$0.isEmpty }) else { return [base] }
        let size = NSSize(width: name == "cat-entry" ? 720 : 180, height: 220)
        // Keep the combined cache at twice the desktop size instead of caching four
        // copies of each original full-resolution sprite.
        let canvasSize = NSSize(width: size.width * 2, height: size.height * 2)
        let target = NSRect(origin: .zero, size: canvasSize)
        return layers.map { overlays in
            let image = NSImage(size: canvasSize)
            image.lockFocus()
            NSGraphicsContext.current?.imageInterpolation = .none
            base.draw(in: target)
            for overlay in overlays { overlay.draw(in: target) }
            image.unlockFocus()
            image.size = size
            return image
        }
    }

}

private struct PetPose {
    static let spriteRect = NSRect(x: 20, y: 4, width: 180, height: 220)
    private static let operaDrape = Bundle.main.url(forResource: "cat-opera-drape", withExtension: "png", subdirectory: "Wardrobe")
        .flatMap(NSImage.init(contentsOf:))
    private static let restingArm = [
        NSPoint(x: 52, y: 44), NSPoint(x: 80, y: 44),
        NSPoint(x: 80, y: 63), NSPoint(x: 82, y: 79),
        NSPoint(x: 85, y: 94), NSPoint(x: 88, y: 109),
        NSPoint(x: 52, y: 109)
    ]
    private static let jacketEdge = [
        NSPoint(x: 77, y: 45), NSPoint(x: 77, y: 67),
        NSPoint(x: 79, y: 84), NSPoint(x: 83, y: 100),
        NSPoint(x: 87, y: 109), NSPoint(x: 96, y: 109),
        NSPoint(x: 96, y: 45)
    ]
    private static let seam = NSColor(srgbRed: 0.075, green: 0.064, blue: 0.075, alpha: 1)
    private static var sleeveFabric: NSColor { Wardrobe.series?.sleeves.flatMap(pixelColor) ?? Wardrobe.fabric }
    private static var fabricLight: NSColor {
        Wardrobe.suit == "original" && Wardrobe.coatFabric == nil
            ? NSColor(srgbRed: 0.25, green: 0.235, blue: 0.25, alpha: 1)
            : (sleeveFabric.blended(withFraction: 0.2, of: .white) ?? sleeveFabric)
    }
    private static let cuff = NSColor(srgbRed: 0.95, green: 0.89, blue: 0.86, alpha: 1)

    private static var pawColors: [Character: NSColor] {
      if Wardrobe.gloves != "none" {
        if Wardrobe.gloves == "glove-gold" {
            return ["#": NSColor(srgbRed: 0.25, green: 0.17, blue: 0.10, alpha: 1),
                    "o": NSColor(srgbRed: 0.81, green: 0.61, blue: 0.32, alpha: 1),
                    "s": NSColor(srgbRed: 0.52, green: 0.35, blue: 0.18, alpha: 1),
                    "p": NSColor(srgbRed: 1, green: 0.87, blue: 0.58, alpha: 1)]
        }
        let white = Wardrobe.gloves == "glove-white"
        return ["#": NSColor(white: 0.13, alpha: 1),
                "o": NSColor(white: white ? 0.87 : 0.24, alpha: 1),
                "s": NSColor(white: white ? 0.68 : 0.16, alpha: 1),
                "p": NSColor(white: white ? 0.96 : 0.34, alpha: 1)]
      }
      return [
        "#": NSColor(srgbRed: 0.20, green: 0.12, blue: 0.08, alpha: 1),
        "o": NSColor(srgbRed: 0.83, green: 0.55, blue: 0.31, alpha: 1),
        "s": NSColor(srgbRed: 0.66, green: 0.39, blue: 0.22, alpha: 1),
        "p": NSColor(srgbRed: 1, green: 0.69, blue: 0.64, alpha: 1)
      ]
    }

    let cat: NSImage
    let leftAngle: CGFloat
    let rightAngle: CGFloat

    func draw(openLeftPaw: Bool = false, clawReach: CGFloat = 0,
              props: (NSPoint, NSPoint) -> Void = { _, _ in }) {
        let left = Arm(bend: leftAngle, mirrored: false)
        let right = Arm(bend: -rightAngle, mirrored: true)
        drawBody(arms: [left, right])
        left.drawSleeve()
        right.drawSleeve()
        props(left.grip, right.grip)
        left.drawPaw(open: openLeftPaw, claws: clawReach)
        right.drawPaw(open: false, claws: clawReach)
    }

    private func drawBody(arms: [Arm]) {
        let mask = NSBezierPath(rect: Self.spriteRect)
        for arm in arms where arm.isMoving {
            let resting = polygon(Self.restingArm.map(arm.screenPoint))
            mask.append(resting)

            // The sleeve hides this edge of the jacket in the original pose.
            NSGraphicsContext.saveGraphicsState()
            resting.addClip()
            if Wardrobe.coat == "dropout-polo" {
                Wardrobe.dropoutPack?.draw(in: Self.spriteRect, from: .zero, operation: .sourceOver, fraction: 1)
            }
            Self.seam.setFill()
            polygon(Self.jacketEdge.map(arm.screenPoint)).fill()
            Wardrobe.fabric.setFill()
            polygon(Self.jacketEdge.map { arm.screenPoint(NSPoint(x: $0.x + 2, y: $0.y + 2)) }).fill()
            if arm.mirrored, Wardrobe.coat == "opera-cape" {
                Self.operaDrape?.draw(in: Self.spriteRect, from: .zero, operation: .sourceOver, fraction: 1)
            }
            NSGraphicsContext.restoreGraphicsState()
        }
        NSGraphicsContext.saveGraphicsState()
        mask.windingRule = .evenOdd
        mask.addClip()
        cat.draw(in: Self.spriteRect, from: .zero, operation: .sourceOver, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
    }

    private struct Arm {
        let bend: CGFloat
        let mirrored: Bool
        let shoulder = NSPoint(x: 83, y: 103)

        var isMoving: Bool { abs(bend) >= 0.5 }
        var forearmAngle: CGFloat { max(-164, -3 + 1.10 * bend) }
        var elbow: NSPoint { advance(shoulder, length: 23, angle: -22 + 0.27 * bend) }
        var wrist: NSPoint { advance(elbow, length: 20, angle: forearmAngle) }

        var grip: NSPoint {
            if !isMoving { return screenPoint(NSPoint(x: 71, y: 53)) }
            return screenPoint(advance(wrist, length: 6, angle: forearmAngle))
        }

        func screenPoint(_ point: NSPoint) -> NSPoint {
            mirrored ? NSPoint(x: 220 - point.x, y: point.y) : point
        }

        private func advance(_ start: NSPoint, length: CGFloat, angle: CGFloat) -> NSPoint {
            let radians = angle * .pi / 180
            return NSPoint(x: start.x + length * sin(radians), y: start.y - length * cos(radians))
        }

        private func moveToWrist(angle: CGFloat) {
            let position = screenPoint(wrist)
            let pose = NSAffineTransform()
            pose.translateX(by: position.x, yBy: position.y)
            if mirrored { pose.scaleX(by: -1, yBy: 1) }
            pose.rotate(byDegrees: angle)
            pose.concat()
        }

        func drawSleeve() {
            guard isMoving else { return }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.cgContext.setShouldAntialias(false)
            // One filled bend shares the outline at the elbow, with no cut edge between bones.
            let sleeve = NSBezierPath()
            sleeve.move(to: screenPoint(shoulder))
            sleeve.line(to: screenPoint(elbow))
            sleeve.line(to: screenPoint(wrist))
            sleeve.lineCapStyle = .round
            sleeve.lineJoinStyle = .round
            seam.setStroke()
            sleeve.lineWidth = 17
            sleeve.stroke()
            sleeveFabric.setStroke()
            sleeve.lineWidth = 13
            sleeve.stroke()

            let fold = NSBezierPath()
            fold.move(to: screenPoint(advance(shoulder, length: 5, angle: -22 + 0.27 * bend)))
            fold.line(to: screenPoint(advance(elbow, length: 4, angle: 65 + 0.27 * bend)))
            fold.lineWidth = 2
            fabricLight.setStroke()
            fold.stroke()

            moveToWrist(angle: forearmAngle)
            if let bands = Wardrobe.series?.cuffBands, !bands.isEmpty {
                fill(NSRect(x: -8, y: -3, width: 16, height: CGFloat(bands.count * 2 + 3)), seam)
                for (index, hex) in bands.reversed().enumerated() {
                    fill(NSRect(x: -6, y: CGFloat(index * 2 - 1), width: 12, height: 2), pixelColor(hex) ?? cuff)
                }
            } else {
                fill(NSRect(x: -8, y: -3, width: 16, height: 8), seam)
                fill(NSRect(x: -6, y: -1, width: 12, height: 4), cuff)
            }
            NSGraphicsContext.restoreGraphicsState()
        }

        func drawPaw(open: Bool, claws: CGFloat) {
            guard isMoving else { return }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.cgContext.setShouldAntialias(false)
            moveToWrist(angle: forearmAngle + (open ? -9 : 0))
            let unit: CGFloat = open ? 1.55 : 1.35
            InteractionArt.draw(open ? "palm" : "paw", x: -6 * unit, y: 1 - (open ? 11 : 9) * unit,
                                unit: unit, tint: pawColors)
            if Wardrobe.series?.id == "ye-glow" {
                let bright = (Wardrobe.lightPhase + (mirrored ? 2 : 0)) % 4
                for i in 0..<3 {
                    let light = i == bright ? NSColor(white: 0.97, alpha: 1)
                        : NSColor(srgbRed: 0.96, green: 0.19, blue: 0.14, alpha: 1)
                    fill(NSRect(x: CGFloat(i * 3 - 4), y: -6, width: 2, height: 2), light)
                }
            }
            // The claw tips extend from the fingers and follow the wrist.
            if claws > 0 {
                NSColor(srgbRed: 1, green: 0.92, blue: 0.75, alpha: claws).setFill()
                for offset: CGFloat in [-4, 0, 4] {
                    polygon([
                        NSPoint(x: offset - 1, y: -10),
                        NSPoint(x: offset + 2, y: -10),
                        NSPoint(x: offset + 1, y: -10 - 8 * claws)
                    ]).fill()
                }
            }
            NSGraphicsContext.restoreGraphicsState()
        }
    }
}

private struct TrashPerformance {
    static let duration: TimeInterval = 3.4
    let cat: NSImage
    let time: TimeInterval

    private func ease(_ start: Double, _ end: Double) -> CGFloat {
        let p = min(1, max(0, (time - start) / (end - start)))
        return CGFloat(p * p * (3 - 2 * p))
    }

    func draw() {
        let lift = ease(0.25, 0.95) * (1 - ease(2.5, 3.3))
        let tear = ease(1.45, 1.85)
        let angle = (108 - 46 * tear) * lift
        PetPose(cat: cat, leftAngle: angle, rightAngle: -angle).draw { left, right in
            let alpha = ease(0.2, 0.55) * (1 - ease(2.15, 2.65))
            drawPaper(at: left, leftHalf: true, alpha: alpha)
            drawPaper(at: right, leftHalf: false, alpha: alpha)
        }
        guard !Wardrobe.secretStyle, Wardrobe.series?.effects.contains("eyes") != true else { return }
        let on = ease(0, 0.35) * (1 - ease(2.9, 3.3))
        let ink = NSColor(white: 0.07, alpha: on)
        fill(NSRect(x: 71, y: 158, width: 78, height: 3), ink)
        for x: CGFloat in [73, 121] {
            ink.setFill()
            polygon([NSPoint(x:x,y:160),NSPoint(x:x+26,y:160),
                     NSPoint(x:x+23,y:149),NSPoint(x:x+19,y:146),
                     NSPoint(x:x+6,y:146),NSPoint(x:x+3,y:149)]).fill()
            fill(NSRect(x:x+5,y:155,width:7,height:2),NSColor(white:0.75,alpha:on*0.4))
        }
    }

    private func drawPaper(at paw: NSPoint, leftHalf: Bool, alpha: CGFloat) {
        guard alpha > 0 else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current?.cgContext.setShouldAntialias(false)
        let transform = NSAffineTransform()
        transform.translateX(by: paw.x, yBy: paw.y + 4)
        if !leftHalf { transform.scaleX(by: -1, yBy: 1) }
        transform.concat()
        let edge = [NSPoint(x:-14,y:0),NSPoint(x:0,y:0),NSPoint(x:-1,y:5),
                    NSPoint(x:1,y:10),NSPoint(x:-1,y:16),NSPoint(x:1,y:21),
                    NSPoint(x:0,y:27),NSPoint(x:-14,y:27)]
        NSColor(srgbRed:0.94,green:0.90,blue:0.81,alpha:alpha).setFill()
        polygon(edge).fill()
        for y: CGFloat in [8,13,18] {
            fill(NSRect(x:-11,y:y,width:8,height:1),NSColor(white:0.36,alpha:alpha*0.5))
        }
        NSGraphicsContext.restoreGraphicsState()
    }
}

fileprivate enum Interaction {
    case wave, flower, tear, monster, hug, coffee, tidy, note

    static let frameDuration: TimeInterval = 0.1
    var frameCount: Int {
        switch self {
        case .wave, .tear: return 24
        case .flower, .coffee: return 28
        case .hug, .note: return 26
        case .monster: return 18
        case .tidy: return 20
        }
    }
    var duration: TimeInterval { Double(frameCount) * Self.frameDuration }

    static func random() -> Self {
        if Int.random(in: 0..<25) == 0 { return .monster }
        return [Self.wave, .flower, .tear, .coffee, .tidy, .note].randomElement()!
    }

    var dialogue: String {
        switch self {
        case .wave: return "Hi，I'm Yecatz"
        case .flower: return "Enjoy Ur Day :)"
        case .tear: return "I hate being bi-polar..."
        case .monster: return "I'm motfuc Monster！"
        case .hug: return "抱一下。"
        case .coffee: return "先续一杯。"
        case .tidy: return "领带不能乱。"
        case .note: return "今天不必满分。"
        }
    }

    func draw(cat: NSImage, frame: Int) {
        let time = CGFloat(frame) * 0.1
        switch self {
        case .wave:
            let lift = envelope(time, rise: 0.5, hold: 1.8, end: 2.3)
            let sweep = smooth(time, 0.5, 1.5)
            let gesture = 13 * sin(sweep * .pi * 3) * (1 - 0.4 * sweep)
            PetPose(cat: cat, leftAngle: -132 * lift + gesture, rightAngle: 0).draw(openLeftPaw: lift > 0.7)
        case .flower:
            let amount = envelope(time, rise: 0.7, hold: 1.9, end: 2.7)
            let offer = envelope(time, rise: 1.0, hold: 1.9, end: 2.5)
            PetPose(cat: cat, leftAngle: 0, rightAngle: -88 * amount - 5 * offer).draw { _, paw in
                let unit = 1.33 + 0.46 * offer
                InteractionArt.draw("rose", x: paw.x - 13.5 * unit, y: paw.y - 6 * unit,
                                    unit: unit, alpha: min(1, 2 * amount))
                let glint = smooth(time, 0.8, 1.1) * (1 - smooth(time, 1.1, 1.5))
                InteractionArt.draw("star", x: paw.x - 19 * unit, y: paw.y + 12 * unit, unit: 1.3, alpha: glint)
            }
        case .tear:
            cat.draw(in: PetPose.spriteRect, from: .zero, operation: .sourceOver, fraction: 1)
            drawTear(frame: frame)
        case .monster:
            drawMonster(cat: cat, frame: frame)
        case .coffee, .tidy, .note:
            let end = CGFloat(frameCount - 1) * 0.1
            let t = envelope(time, rise: 0.6, hold: end - 0.7, end: end)
            let sip = smooth(time, 0.6, 1.1) * (1 - smooth(time, 1.6, 2.0))
            let tug = smooth(time, 0.6, 0.8) * (1 - smooth(time, 0.8, 1.1))
            let left: CGFloat = self == .tidy ? 125 * t - 10 * tug : 0
            let right: CGFloat = self == .coffee ? -120 * t - 30 * sip : (self == .note ? -100 * t : 0)
            PetPose(cat: cat, leftAngle: left, rightAngle: right).draw { _, paw in
                if self == .coffee { drawCup(at: paw, time: time, sip: sip, alpha: min(1, t * 3)) }
                if self == .note {
                    let offer = envelope(time, rise: 0.9, hold: 1.8, end: end)
                    let unit = 1.22 + 0.36 * offer
                    InteractionArt.draw("note", x: paw.x - 15 * unit, y: paw.y - 3 * unit,
                                        unit: unit, alpha: min(1, t * 3))
                }
            }
            if self == .tidy {
                let glint = smooth(time, 1.2, 1.5) * (1 - smooth(time, 1.5, 1.8))
                InteractionArt.draw("star", x: 109, y: 93, unit: 1.5, alpha: glint)
            }
        case .hug:
            cat.draw(in: PetPose.spriteRect, from: .zero, operation: .sourceOver, fraction: 1)
            drawHeartsAndBubbles(frame: frame)
        }
    }

    private func smooth(_ time: CGFloat, _ start: CGFloat, _ end: CGFloat) -> CGFloat {
        let p = min(1, max(0, (time - start) / (end - start)))
        return p * p * (3 - 2 * p)
    }

    private func envelope(_ time: CGFloat, rise: CGFloat, hold: CGFloat, end: CGFloat) -> CGFloat {
        smooth(time, 0, rise) * (1 - smooth(time, hold, end))
    }

    private func drawCup(at paw: NSPoint, time: CGFloat, sip: CGFloat, alpha: CGFloat) {
        guard alpha > 0 else { return }
        NSGraphicsContext.saveGraphicsState()
        let pose = NSAffineTransform()
        pose.translateX(by: paw.x, yBy: paw.y)
        pose.rotate(byDegrees: 8 * sip)
        pose.concat()
        InteractionArt.draw("cup", x: -20, y: -3, unit: 1.6, alpha: alpha)
        NSGraphicsContext.restoreGraphicsState()
        for i in 0..<2 {
            let age = (time + CGFloat(i) * 0.5).truncatingRemainder(dividingBy: 1)
            let fade = smooth(age, 0, 0.3) * (1 - smooth(age, 0.55, 1))
            let x = paw.x - 16 + CGFloat(i * 8) + 1.5 * sin(age * .pi * 2)
            InteractionArt.draw("steam", x: x, y: paw.y + 20 + 10 * age, unit: 1.25, alpha: fade * alpha * 0.85)
        }
    }

    private func drawTear(frame: Int) {
        // Yecatz's right eye is on the viewer's left.
        let time = CGFloat(frame) * 0.1
        let growth = smooth(time, 0, 0.7)
        let fall = smooth(time, 1.0, 2.2)
        let unit = 0.65 + 1.18 * growth
        let x = 87 - 4.5 * unit - 4 * fall
        let y = 145 - 12 * unit - 69 * fall
        let alpha = smooth(time, 0, 0.3) * (1 - smooth(time, 1.9, 2.3))
        InteractionArt.draw("tear", x: x, y: y, unit: unit, alpha: alpha)
    }

    private func drawMonster(cat: NSImage, frame: Int) {
        let time = CGFloat(frame) * 0.1
        let reach = smooth(time, 0.3, 0.8) * (1 - smooth(time, 1.0, 1.7))
        let claws = envelope(time, rise: 0.6, hold: 1.0, end: 1.7)
        NSGraphicsContext.saveGraphicsState()
        let lunge = NSAffineTransform()
        lunge.translateX(by: 110, yBy: 13 + 2 * reach)
        lunge.scale(by: 1 + 0.055 * reach)
        lunge.translateX(by: -110, yBy: -13)
        lunge.concat()
        let angle = 129 * claws
        PetPose(cat: cat, leftAngle: -angle, rightAngle: angle).draw(clawReach: claws)

        let heat = envelope(time, rise: 0.3, hold: 1.0, end: 1.7)
        let red = NSColor(srgbRed: 0.69, green: 0.02, blue: 0.09, alpha: heat)
        fill(NSRect(x: 71, y: 158, width: 78, height: 3), red)
        for x: CGFloat in [73, 121] {
            red.setFill()
            polygon([
                NSPoint(x: x, y: 160), NSPoint(x: x + 26, y: 160),
                NSPoint(x: x + 23, y: 149), NSPoint(x: x + 19, y: 146),
                NSPoint(x: x + 6, y: 146), NSPoint(x: x + 3, y: 149)
            ]).fill()
            let flameRows = frame.isMultiple(of: 2)
                ? ["..r....", "..r.r..", ".rRrr..", "rrRRrr.", ".rRRRr."]
                : ["....r..", ".r..r..", ".rrRr..", "rrRRRr.", ".rRRrr."]
            drawPixels(flameRows, x: x + 6, y: 153, unit: 1.8 + reach * 0.2, colors: [
                "r": NSColor(srgbRed: 1, green: 0.17, blue: 0.11, alpha: heat),
                "R": NSColor(srgbRed: 1, green: 0.72, blue: 0.23, alpha: heat)
            ])
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawHeartsAndBubbles(frame: Int) {
        let origins: [(CGFloat, CGFloat)] = [(47, 104), (160, 112), (44, 145), (165, 76), (38, 82), (168, 153)]
        for (i, origin) in origins.enumerated() {
            let age = CGFloat(frame) * 0.1 - CGFloat(i) * 0.13
            guard age >= 0, age <= 1.8 else { continue }
            let side: CGFloat = i.isMultiple(of: 2) ? -1 : 1
            let x = origin.0 + side * 7 * sin(age * .pi / 1.8)
            let y = origin.1 + 30 * age
            let alpha = smooth(age, 0, 0.25) * (1 - smooth(age, 1.45, 1.8))
            if i < 3 {
                let unit = 1.2 + 0.35 * sin(age * .pi / 1.8)
                InteractionArt.draw("heart", x: x, y: y, unit: unit, alpha: alpha)
            } else {
                let pop = age >= 1.35
                InteractionArt.draw(pop ? "pop" : "bubble", x: x, y: y, unit: pop ? 1.8 : 1.45, alpha: alpha)
            }
        }
    }

}

final class PetView: NSView {
    private var idleFrames: [NSImage] = []
    private var blinkFrames: [NSImage] = []
    private var entryFrames: [NSImage] = []
    private lazy var jewelSparks: [NSImage?] = (0..<12).map { index in
        Bundle.main.url(forResource: "cat-clothes-jewel-spark-\(index)", withExtension: "png", subdirectory: "Wardrobe").flatMap(NSImage.init(contentsOf:))
    }
    private lazy var entryJewelSparks: [NSImage?] = (0..<12).map { index in
        Bundle.main.url(forResource: "cat-entry-clothes-jewel-spark-\(index)", withExtension: "png", subdirectory: "Wardrobe").flatMap(NSImage.init(contentsOf:))
    }

    private var secretStart: TimeInterval?
    private var secretStage = 3

    func equipSecretStyle() {
        Wardrobe.setSeries(nil)
        UserDefaults.standard.set(true, forKey: "wardrobe.secretStyle")
        secretStart = ProcessInfo.processInfo.systemUptime
        secretStage = 0
        cancelInteraction()
        refreshWardrobe()
    }

    func refreshWardrobe() {
        let frontLayers = Wardrobe.effectLayers("cat")
        idleFrames = Wardrobe.frames("cat", stage: secretStage, layers: frontLayers)
        blinkFrames = Wardrobe.frames("cat-blink", stage: secretStage, layers: frontLayers)
        entryFrames = Wardrobe.frames("cat-entry", stage: secretStage, layers: Wardrobe.effectLayers("cat-entry"))
        needsDisplay = true
    }
    var weatherBackdrop: NSImage?
    func setWeather(_ look: WeatherLook?) {
        guard Wardrobe.weather != look else { return }
        Wardrobe.weather = look
        weatherBackdrop = look.flatMap { Bundle.main.url(forResource: "backdrop-" + $0.backdrop, withExtension: "png", subdirectory: "Weather") }.flatMap(NSImage.init(contentsOf:))
        if Wardrobe.series == nil { refreshWardrobe() } else { needsDisplay = true }
    }
    private var trashAnimationStart: TimeInterval?
    private var trashAnimationTimer: Timer?
    private var clickAnimation: (action: Interaction, start: TimeInterval)?
    private var pendingSingleClick: Timer?
    var entryFrame: Int?
    var entryLift: CGFloat = 0
    var message = "Hi，I'm Yecatz"
    var transferAcceptsFiles = true
    var transferState: TransferSession.State = .idle {
        didSet {
            if transferState != .idle {
                cancelInteraction()
                messageUntil = .distantPast
            }
            needsDisplay = true
        }
    }
    var tick = 0
    var nextBlink = Date().addingTimeInterval(Double.random(in: 2...5))
    var blinkUntil: Date = .distantPast
    func animate() {
        tick += 1
        if let start = secretStart {
            let stage = min(3, Int((ProcessInfo.processInfo.systemUptime - start) / 0.30) + 1)
            if stage != secretStage {
                secretStage = stage
                refreshWardrobe()
            }
            if stage == 3 { secretStart = nil }
        }
        let now = Date()
        if now >= nextBlink {
            blinkUntil = now.addingTimeInterval(0.18)
            nextBlink = now.addingTimeInterval(Double.random(in: 3...7))
        }
        if trashAnimationStart == nil { needsDisplay = true }
    }
    var messageUntil: Date = .distantPast
    var dragOffset: NSPoint?
    var moved = false
    private var chatButtonPressed = false
    private var hovering = false
    private var hoverTracking: NSTrackingArea?
    static let chatButtonRect = NSRect(x: 186, y: 234, width: 26, height: 17)
    static let readingButtonRect = NSRect(x: 154, y: 234, width: 26, height: 17)
    private static let transferBoxRect = NSRect(x: 82, y: 58, width: 56, height: 38)
    override var isOpaque: Bool { false }
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        refreshWardrobe()
        registerForDraggedTypes([.fileURL])
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        refreshWardrobe()
        registerForDraggedTypes([.fileURL])
    }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTracking { removeTrackingArea(hoverTracking) }
        let area = NSTrackingArea(rect: bounds,
                                  options: [.mouseEnteredAndExited, .activeAlways],
                                  owner: self,
                                  userInfo: nil)
        addTrackingArea(area)
        hoverTracking = area
    }
    override func mouseEntered(with event: NSEvent) {
        hovering = true
        needsDisplay = true
    }
    override func mouseExited(with event: NSEvent) {
        hovering = false
        needsDisplay = true
    }
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if transferState != .idle {
            guard transferState == .connected, transferAcceptsFiles,
                  let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
                  urls.count == 1 else { return [] }
            return .copy
        }
        if Wardrobe.reading {
            guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], urls.count == 1 else { return [] }
            return .copy
        }
        return sender.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) ? .delete : []
    }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty else { return false }
        if transferState != .idle {
            guard transferState == .connected, transferAcceptsFiles, urls.count == 1,
                  Self.transferBoxRect.contains(convert(sender.draggingLocation, from: nil)) else { return false }
            (NSApp.delegate as? AppDelegate)?.sendTransferFile(urls[0])
            return true
        }
        if Wardrobe.reading {
            guard urls.count == 1 else { return false }
            (NSApp.delegate as? AppDelegate)?.summarizeFile(urls[0])
            return true
        }
        var failures = 0
        var successes = 0
        for url in urls {
            do { try FileManager.default.trashItem(at: url, resultingItemURL: nil); successes += 1 }
            catch { failures += 1 }
        }
        if successes > 0 {
            (NSApp.delegate as? AppDelegate)?.cancelEntry()
            cancelInteraction()
            startTrashAnimation()
        }
        message = failures == 0 ? "已放入废纸篓" : "已移除 \(successes)，失败 \(failures)"
        messageUntil = Date().addingTimeInterval(4)
        needsDisplay = true
        return successes > 0
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        if transferState != .idle {
            guard transferState == .connected, transferAcceptsFiles,
                  Self.transferBoxRect.contains(convert(sender.draggingLocation, from: nil)) else { return [] }
            return draggingEntered(sender)
        }
        return draggingEntered(sender)
    }

    private func startTrashAnimation() {
        trashAnimationStart = ProcessInfo.processInfo.systemUptime
        trashAnimationTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self, let start = self.trashAnimationStart else {
                    timer.invalidate()
                    return
                }
                if ProcessInfo.processInfo.systemUptime - start >= TrashPerformance.duration {
                    self.trashAnimationStart = nil
                    self.trashAnimationTimer = nil
                    timer.invalidate()
                }
                self.needsDisplay = true
            }
        }
        trashAnimationTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.current?.imageInterpolation = .none
        weatherBackdrop?.draw(in: bounds, from: .zero, operation: .sourceOver, fraction: 1)
        let uptime = ProcessInfo.processInfo.systemUptime
        let phase = tick / 4
        Wardrobe.lightPhase = phase % 4
        let cat = idleFrames[phase % idleFrames.count]
        let blinkCat = blinkFrames[phase % blinkFrames.count]
        let entryCat = entryFrames[phase % entryFrames.count]
        let breath = CGFloat(sin(Double(tick) * 0.10))
        let height: CGFloat = 220 + breath * 2
        let width: CGFloat = 180 + breath * 0.8
        NSGraphicsContext.saveGraphicsState()
        if transferState == .connected {
            PetPose(cat: cat, leftAngle: 25, rightAngle: -25).draw { _, _ in
                let outline = NSColor(srgbRed: 0.26, green: 0.16, blue: 0.10, alpha: 1)
                let cardboard = NSColor(srgbRed: 0.72, green: 0.49, blue: 0.30, alpha: 1)
                let light = NSColor(srgbRed: 0.84, green: 0.64, blue: 0.42, alpha: 1)
                fill(NSRect(x: 82, y: 58, width: 56, height: 38), outline)
                fill(NSRect(x: 84, y: 60, width: 52, height: 34), cardboard)
                fill(NSRect(x: 84, y: 87, width: 52, height: 7), light)
                fill(NSRect(x: 106, y: 60, width: 8, height: 34), light)
                fill(NSRect(x: 105, y: 87, width: 10, height: 7), outline.withAlphaComponent(0.38))
                fill(NSRect(x: 88, y: 64, width: 8, height: 2), outline.withAlphaComponent(0.45))
            }
        } else if let start = trashAnimationStart {
            TrashPerformance(cat: cat, time: uptime - start).draw()
        } else if let click = clickAnimation,
                  uptime - click.start < click.action.duration {
            let frame = Int((uptime - click.start) / Interaction.frameDuration)
            click.action.draw(cat: cat, frame: min(click.action.frameCount - 1, frame))
        } else if let entryFrame = entryFrame {
            let cellWidth = entryCat.size.width / 4
            let source = NSRect(x: CGFloat(entryFrame) * cellWidth, y: 0, width: cellWidth, height: entryCat.size.height)
            let target = NSRect(x: 20, y: 2 + entryLift, width: 180, height: 220)
            entryCat.draw(in: target, from: source, operation: .sourceOver, fraction: 1)
        } else {
            let image = Date() < blinkUntil ? blinkCat : cat
            image.draw(in: NSRect(x: (220 - width) / 2, y: 4, width: width, height: height), from: .zero, operation: .sourceOver, fraction: 1)
        }
        if Wardrobe.mask == "jewel" {
            // Twelve light phases, each held for 200 ms, make a quiet 2.4-second cycle.
            let sparkleFrame = (tick / 4) % 12
            if let frame = entryFrame, transferState == .idle, trashAnimationStart == nil, !interactionActive,
               let sparkle = entryJewelSparks[sparkleFrame] {
                let cellWidth = sparkle.size.width / 4
                sparkle.draw(in: NSRect(x: 20, y: 2 + entryLift, width: 180, height: 220),
                             from: NSRect(x: CGFloat(frame) * cellWidth, y: 0, width: cellWidth, height: sparkle.size.height),
                             operation: .sourceOver, fraction: 1)
            } else if let sparkle = jewelSparks[sparkleFrame] {
                let fixed = transferState != .idle || trashAnimationStart != nil || interactionActive
                let target = fixed ? PetPose.spriteRect : NSRect(x: (220 - width) / 2, y: 4, width: width, height: height)
                if let click = clickAnimation, click.action == .monster,
                   uptime - click.start < click.action.duration {
                    let time = CGFloat(Int((uptime - click.start) / Interaction.frameDuration)) * 0.1
                    func ease(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
                        let p = min(1, max(0, (time - start) / (end - start)))
                        return p * p * (3 - 2 * p)
                    }
                    let reach = ease(0.3, 0.8) * (1 - ease(1.0, 1.7))
                    NSGraphicsContext.saveGraphicsState()
                    let transform = NSAffineTransform()
                    transform.translateX(by: 110, yBy: 13 + 2 * reach)
                    transform.scale(by: 1 + 0.055 * reach)
                    transform.translateX(by: -110, yBy: -13)
                    transform.concat()
                    sparkle.draw(in: target, from: .zero, operation: .sourceOver, fraction: 1)
                    NSGraphicsContext.restoreGraphicsState()

                } else {
                    sparkle.draw(in: target, from: .zero, operation: .sourceOver, fraction: 1)
                }
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        if Date() < messageUntil {
            PixelType.drawBubble(message)
        } else if showsChatButton {
            drawChatButton()
            drawReadingButton()
        }
    }

    private var interactionActive: Bool {
        guard let click = clickAnimation else { return false }
        return ProcessInfo.processInfo.systemUptime - click.start
            < click.action.duration
    }

    private var showsChatButton: Bool {
        transferState == .idle && hovering && Date() >= messageUntil && !interactionActive && trashAnimationStart == nil
    }


    private func drawChatButton() {
        let rect = Self.chatButtonRect
        let ink = NSColor(srgbRed: 0.18, green: 0.14, blue: 0.16, alpha: 1)
        let paper = NSColor(srgbRed: 0.99, green: 0.97, blue: 0.92, alpha: 0.94)
        let pill = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
        paper.setFill()
        pill.fill()
        ink.withAlphaComponent(0.72).setStroke()
        pill.lineWidth = 1
        pill.stroke()
        let dot: CGFloat = 3
        for index in 0..<3 {
            let centerX = rect.midX + CGFloat(index - 1) * 6
            fill(NSRect(x: centerX - dot / 2, y: rect.midY - dot / 2 + 0.5, width: dot, height: dot), ink)
        }
    }

    private func drawReadingButton() {
        let rect = Self.readingButtonRect
        let ink = NSColor(srgbRed: 0.18, green: 0.14, blue: 0.16, alpha: 1)
        (Wardrobe.reading ? NSColor(srgbRed: 0.92, green: 0.79, blue: 0.60, alpha: 1) : NSColor(srgbRed: 0.99, green: 0.97, blue: 0.92, alpha: 0.94)).setFill()
        let pill = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
        pill.fill(); ink.withAlphaComponent(0.72).setStroke(); pill.lineWidth = 1; pill.stroke()
        for x: CGFloat in [rect.minX + 4, rect.minX + 15] {
            let lens = NSBezierPath(rect: NSRect(x: x, y: rect.minY + 5, width: 7, height: 6))
            ink.setStroke(); lens.lineWidth = 1; lens.stroke()
        }
        fill(NSRect(x: rect.minX + 11, y: rect.minY + 8, width: 4, height: 1), ink)
    }

    func cancelInteraction() {
        pendingSingleClick?.invalidate()
        pendingSingleClick = nil
        clickAnimation = nil
    }

    fileprivate func play(_ action: Interaction) {
        guard transferState == .idle, trashAnimationStart == nil else { return }
        clickAnimation = (action, ProcessInfo.processInfo.systemUptime)
        message = action.dialogue
        messageUntil = Date().addingTimeInterval(3)
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        if transferState != .idle {
            (NSApp.delegate as? AppDelegate)?.cancelEntry()
            dragOffset = event.locationInWindow
            moved = false
            return
        }
        let point = convert(event.locationInWindow, from: nil)
        if Self.readingButtonRect.contains(point), showsChatButton {
            chatButtonPressed = true
            (NSApp.delegate as? AppDelegate)?.cancelEntry()
            Wardrobe.reading.toggle()
            refreshWardrobe()
            return
        }
        if Self.chatButtonRect.contains(point), showsChatButton {
            chatButtonPressed = true
            (NSApp.delegate as? AppDelegate)?.showChat()
            return
        }
        (NSApp.delegate as? AppDelegate)?.cancelEntry()
        if event.clickCount > 1 {
            pendingSingleClick?.invalidate()
            pendingSingleClick = nil
        }
        dragOffset = event.locationInWindow
        moved = false
    }
    override func mouseDragged(with event: NSEvent) {
        guard let window = window, let offset = dragOffset else { return }
        let mouse = NSEvent.mouseLocation
        window.setFrameOrigin(NSPoint(x: mouse.x - offset.x, y: mouse.y - offset.y))
        moved = true
        (NSApp.delegate as? AppDelegate)?.chatMoved()
    }
    override func mouseUp(with event: NSEvent) {
        defer { dragOffset = nil }
        if chatButtonPressed {
            chatButtonPressed = false
            return
        }
        guard transferState == .idle, !moved, trashAnimationStart == nil else { return }
        pendingSingleClick?.invalidate()
        pendingSingleClick = nil
        if event.clickCount == 1 && event.modifierFlags.contains(.option) {
            play(.monster)
        } else if event.clickCount == 2 {
            play(.hug)
        } else if event.clickCount == 1 {
            let timer = Timer(timeInterval: NSEvent.doubleClickInterval, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.pendingSingleClick = nil
                    self?.play(.random())
                }
            }
            pendingSingleClick = timer
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    override func rightMouseUp(with event: NSEvent) {
        guard transferState == .idle else { return }
        (NSApp.delegate as? AppDelegate)?.showChat()
    }

    func transferNotice(_ text: String) {
        message = String(text.prefix(19))
        messageUntil = Date().addingTimeInterval(5)
        needsDisplay = true
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var status: NSStatusItem!
    var timer: Timer?
    var pet: PetView!
    var chat: ChatController!
    private let dailyWeather = DailyWeather()
    private var weatherTimer: Timer?
    private let transfer = TransferSession()
    private let relayTransfer = CrocTransfer()
    private var updateTask: Task<Void, Never>?
    private var wardrobeChoices = [NSMenuItem]()
    private var updateMenuItem: NSMenuItem?
    private var updateInstalling = false
    var entryStart: Date?
    var entryFrom: CGFloat = 0
    var entryTo: CGFloat = 0
    let walkDuration: TimeInterval = 2.0
    let stepFrames = [0, 2, 1, 2]
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1024, height: 768)
        window = NSWindow(contentRect: NSRect(x: screen.maxX - 240, y: screen.minY + 15, width: 220, height: 265), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        pet = PetView(frame: NSRect(x: 0, y: 0, width: 220, height: 265))
        window.contentView = pet
        chat = ChatController()
        chat.attach(to: window)
        chat.onFavoriteOutfit = { [weak self] in
            guard let self, self.pet.transferState == .idle else { return }
            self.cancelEntry()
            self.pet.equipSecretStyle()
            self.updateWardrobeChecks()
        }
        configureTransfer()
        configureRelayTransfer()
        dailyWeather.onLook = { [weak self] look in self?.pet.setWeather(look) }
        dailyWeather.refresh()
        weatherTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.dailyWeather.refresh() }
        }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.toolTip = "Yecatz"
        status.button?.setAccessibilityLabel("Yecatz")
        if let tie = NSImage(named: "tie-status") {
            tie.isTemplate = true
            tie.size = NSSize(width: 18, height: 18)
            status.button?.image = tie
            status.button?.imagePosition = .imageOnly
        } else {
            status.button?.title = "Yecatz"
        }
        let menu = NSMenu()
        menu.addItem(menuItem("和 Yecatz 聊天", action: #selector(showChat)))
        menu.addItem(menuItem("聊天设置…", action: #selector(openChatSettings)))
        menu.addItem(menuItem("打开记忆文件", action: #selector(openMemoryFile)))
        let fileItem = NSMenuItem(title: "传文件", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "传文件")
        fileMenu.addItem(menuItem("寄文件…", action: #selector(sendAcrossNetworks)))
        fileMenu.addItem(menuItem("收文件…", action: #selector(receiveAcrossNetworks)))
        fileMenu.addItem(menuItem("取消传输", action: #selector(disconnectTransfer)))
        fileMenu.addItem(.separator())
        let localItem = NSMenuItem(title: "同网直连（兼容旧版）", action: nil, keyEquivalent: "")
        let localMenu = NSMenu(title: "同网直连")
        localMenu.addItem(menuItem("生成连接码…", action: #selector(hostTransfer)))
        localMenu.addItem(menuItem("输入连接码…", action: #selector(joinTransfer)))
        localItem.submenu = localMenu
        fileMenu.addItem(localItem)
        fileItem.submenu = fileMenu
        menu.addItem(fileItem)
        let interactionItem = NSMenuItem(title: "互动", action: nil, keyEquivalent: "")
        let interactionMenu = NSMenu(title: "互动")
        for (title, value) in [("喝杯咖啡", "coffee"), ("整理领带", "tidy"), ("递张便签", "note"), ("抱抱", "hug")] {
            let item = menuItem(title, action: #selector(chooseInteraction(_:)))
            item.representedObject = value
            interactionMenu.addItem(item)
        }
        interactionItem.submenu = interactionMenu
        menu.addItem(interactionItem)
        let wardrobeItem = NSMenuItem(title: "衣橱", action: nil, keyEquivalent: "")
        let wardrobeMenu = NSMenu(title: "衣橱")
        let automatic = menuItem("随天气搭配", action: #selector(toggleWeather(_:)))
        automatic.state = dailyWeather.enabled ? .on : .off
        wardrobeMenu.addItem(automatic)
        wardrobeMenu.addItem(menuItem("天气城市…", action: #selector(chooseWeatherCity)))
        wardrobeMenu.addItem(.separator())
        let collections = WardrobeCollection.bundled.map { collection in
            (collection.title, "series", [("恢复日常穿搭", "none")] + collection.looks.map { ($0.label, $0.id) })
        }
        for (title, key, choices) in collections + [
            ("西装颜色", "suit", [("原色", "original"), ("深海蓝", "navy"), ("酒红", "wine"), ("墨绿", "green")]),
            ("领带颜色", "tie", [("原色", "original"), ("暗红", "red"), ("蓝色", "blue"), ("金色", "gold")]),
            ("颈部配饰", "neck", [("按天气", "auto"), ("不佩戴", "none"), ("酒红围巾", "scarf-wine"), ("奶油围巾", "scarf-cream"), ("黑色领结", "bow-black"), ("暗红领结", "bow-red"), ("炭灰围巾", "scarf-charcoal"), ("象牙白领结", "bow-ivory")]),
            ("口袋巾", "pocket", [("不佩戴", "none"), ("象牙白", "pocket-white"), ("暗红", "pocket-red")]),
            ("上装", "coat", [("按天气", "auto"), ("不佩戴", "none"), ("礼服", "formal"), ("燕尾服", "tails"), ("双排扣西装", "double-breasted"), ("马甲", "waistcoat"), ("歌剧披风", "opera-cape"), ("白金仪仗礼服", "parade-jacket"), ("银翼赛车夹克", "silver-racer"), ("Tyler 红皮衣", "tyler-jacket"), ("Dropout 粉色 Polo", "dropout-polo")]),
            ("手套", "gloves", [("不佩戴", "none"), ("白色", "glove-white"), ("黑色", "glove-black")]),
            ("口罩", "mask", [("不佩戴", "none"), ("黑色", "walker"), ("镶钻全脸面罩", "jewel")])
        ] {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            let submenu = NSMenu(title: title)
            for (label, value) in choices {
                let choice = menuItem(label, action: #selector(chooseWardrobe(_:)))
                choice.representedObject = ["key": key, "value": value]
                wardrobeChoices.append(choice)
                submenu.addItem(choice)
            }
            item.submenu = submenu
            wardrobeMenu.addItem(item)
        }
        updateWardrobeChecks()
        wardrobeItem.submenu = wardrobeMenu
        menu.addItem(wardrobeItem)
        let updateItem = menuItem("检查更新…", action: #selector(checkForUpdates))
        updateMenuItem = updateItem
        menu.addItem(updateItem)
        menu.addItem(.separator())
        menu.addItem(menuItem("显示 Yecatz", action: #selector(showPet)))
        menu.addItem(menuItem("隐藏 Yecatz", action: #selector(hidePet)))
        menu.addItem(menuItem("再走进来一次", action: #selector(replayEntry)))
        menu.addItem(.separator())
        menu.addItem(menuItem("退出 Yecatz", action: #selector(quit), key: "q"))
        status.menu = menu
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.advance() }
        }
        if let timer = timer { RunLoop.main.add(timer, forMode: .common) }
        replayEntry()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            MacUpdateInstaller.acknowledgeLaunch()
            if let failure = MacUpdateInstaller.launchFailure() {
                let alert = NSAlert()
                alert.messageText = "更新已恢复"
                alert.informativeText = failure
                alert.runModal()
            } else {
                self?.checkUpdates(manual: false)
            }
        }
    }
    private func menuItem(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.attributedTitle = NSAttributedString(string: title, attributes: [.font: PixelType.font])
        return item
    }

    @objc private func chooseInteraction(_ item: NSMenuItem) {
        guard pet.transferState == .idle else { return }
        let actions: [String: Interaction] = ["coffee": .coffee, "tidy": .tidy, "note": .note, "hug": .hug]
        guard let name = item.representedObject as? String, let action = actions[name] else { return }
        cancelEntry()
        pet.play(action)
    }

    @objc private func toggleWeather(_ item: NSMenuItem) {
        UserDefaults.standard.set(dailyWeather.enabled, forKey: "weather.look.disabled")
        item.state = dailyWeather.enabled ? .on : .off
        dailyWeather.refresh()
    }

    @objc private func chooseWeatherCity() {
        let city = NSTextField(string: dailyWeather.city)
        city.placeholderString = "自动"
        city.frame = NSRect(x: 0, y: 0, width: 220, height: 24)
        let dialog = NSAlert()
        dialog.messageText = "天气城市"
        dialog.informativeText = "输入城市名，或留空按网络地址估算所在城市。"
        dialog.accessoryView = city
        dialog.addButton(withTitle: "保存")
        dialog.addButton(withTitle: "取消")
        dialog.window.initialFirstResponder = city
        NSApp.activate(ignoringOtherApps: true)
        guard dialog.runModal() == .alertFirstButtonReturn else { return }
        let name = city.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { UserDefaults.standard.removeObject(forKey: "weather.city") }
        else if let valid = WeatherIntent.cityName(name) { UserDefaults.standard.set(valid, forKey: "weather.city") }
        else { pet.transferNotice("请输入城市名。"); return }
        dailyWeather.refresh()
    }

    private func updateWardrobeChecks() {
        for item in wardrobeChoices {
            guard let info = item.representedObject as? [String: String], let key = info["key"] else { continue }
            item.state = Wardrobe.choice(key) == info["value"] ? .on : .off
        }
    }
    @objc private func chooseWardrobe(_ item: NSMenuItem) {
        guard let info = item.representedObject as? [String: String],
              let key = info["key"], let value = info["value"] else { return }
        if key == "series" {
            let look = WardrobeCollection.allLooks.first { $0.id == value }
            guard value == "none" || look != nil else { return }
            Wardrobe.setSeries(look)
        } else {
            Wardrobe.setSeries(nil)
            if value == "auto" {
                UserDefaults.standard.removeObject(forKey: "wardrobe." + key)
            } else {
                UserDefaults.standard.set(value, forKey: "wardrobe." + key)
            }
            UserDefaults.standard.set(false, forKey: "wardrobe.secretStyle")
        }
        updateWardrobeChecks()
        pet.refreshWardrobe()
    }

    func advance() {
        pet.animate()
        if let start = entryStart {
            let elapsed = max(0, Date().timeIntervalSince(start))
            let progress = min(1, elapsed / walkDuration)
            let distance = progress * (1.35 - 0.35 * progress)
            window.setFrameOrigin(NSPoint(x: entryFrom + (entryTo - entryFrom) * distance, y: window.frame.origin.y))
            chat.parentMoved()
            if elapsed < walkDuration {
                let step = Int(elapsed / 0.12) % stepFrames.count
                pet.entryFrame = stepFrames[step]
                pet.entryLift = step.isMultiple(of: 2) ? 0 : 2
            } else if elapsed < walkDuration + 0.18 {
                pet.entryFrame = 2
                pet.entryLift = 0
            } else if elapsed < walkDuration + 0.38 {
                pet.entryFrame = 3
                pet.entryLift = 0
            } else {
                cancelEntry()
            }
        }
    }
    func cancelEntry() {
        entryStart = nil
        pet.entryFrame = nil
        pet.entryLift = 0
        pet.needsDisplay = true
    }
    @objc func replayEntry() {
        chat.hideAll()
        pet.cancelInteraction()
        let frame = (window.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1024, height: 768)
        entryFrom = frame.maxX
        entryTo = max(frame.minX, frame.maxX - window.frame.width - 20)
        window.setFrameOrigin(NSPoint(x: entryFrom, y: frame.minY + 15))
        chat.parentMoved()
        pet.entryFrame = 0
        pet.entryLift = 0
        pet.needsDisplay = true
        entryStart = Date()
        window.orderFrontRegardless()
    }
    @objc func showPet() { window.orderFrontRegardless() }
    @objc func showChat() { if pet.transferState == .idle { chat.showComposer() } }
    func summarizeFile(_ url: URL) { chat.summarizeFile(url) }
    @objc func openChatSettings() { chat.showSettings() }
    @objc func openMemoryFile() { chat.openMemoryFile() }
    func sendTransferFile(_ url: URL) {
        if relayTransfer.state != .idle { relayTransfer.send(url) }
        else { transfer.sendFile(url) }
    }

    private func configureRelayTransfer() {
        relayTransfer.onState = { [weak self] state in
            guard let self else { return }
            if state != .idle {
                self.cancelEntry()
                self.chat.hideAll()
            }
            self.pet.transferAcceptsFiles = state == .ready
            self.pet.transferState = state == .idle ? .idle : .connected
        }
        relayTransfer.onNotice = { [weak self] in self?.pet.transferNotice($0) }
        relayTransfer.onCode = { code in
            let field = NSTextField(string: code)
            field.isEditable = false
            field.isSelectable = true
            field.font = NSFont.monospacedSystemFont(ofSize: 24, weight: .medium)
            field.alignment = .center
            field.frame = NSRect(x: 0, y: 0, width: 240, height: 34)
            let alert = NSAlert()
            alert.messageText = "包裹准备好了"
            alert.informativeText = "让对方在“收文件”里输入这八位数字。发送期间保持 Yecatz 开着。"
            alert.accessoryView = field
            alert.addButton(withTitle: "复制连接码")
            alert.addButton(withTitle: "关闭")
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(code, forType: .string)
            }
        }
    }

    @objc private func sendAcrossNetworks() {
        guard !updateInstalling else { pet.transferNotice("更新准备好了再寄。"); return }
        guard pet.transferState == .idle else { pet.transferNotice("先结束当前传输。"); return }
        relayTransfer.prepareToSend()
    }

    @objc private func receiveAcrossNetworks() {
        guard !updateInstalling else { pet.transferNotice("更新准备好了再收。"); return }
        guard pet.transferState == .idle else { pet.transferNotice("先结束当前传输。"); return }
        let field = NSTextField(string: "")
        field.placeholderString = "八位数字"
        field.font = PixelType.font
        field.frame = NSRect(x: 0, y: 0, width: 240, height: 26)
        let alert = NSAlert()
        alert.messageText = "收一个包裹"
        alert.informativeText = "输入对方的连接码。"
        alert.accessoryView = field
        alert.addButton(withTitle: "选择保存位置")
        alert.addButton(withTitle: "取消")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let code = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard CrocTransfer.validCode(code) else { pet.transferNotice("连接码是 8 位数字。"); return }
        let panel = NSOpenPanel()
        panel.title = "包裹放在哪里？"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let directory = panel.url else { return }
        guard !updateInstalling, pet.transferState == .idle else { return }
        relayTransfer.receive(code: code, to: directory)
    }

    private func configureTransfer() {
        transfer.onState = { [weak self] state in
            guard let self else { return }
            guard self.relayTransfer.state == .idle else { return }
            if state != .idle {
                self.cancelEntry()
                self.chat.hideAll()
            }
            self.pet.transferState = state
            self.pet.transferAcceptsFiles = state == .connected
        }
        transfer.onMessage = { [weak self] in self?.pet.transferNotice($0) }
        transfer.onCode = { code in
            let field = NSTextField(string: code)
            field.isEditable = false
            field.isSelectable = true
            field.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
            field.frame = NSRect(x: 0, y: 0, width: 370, height: 26)
            let alert = NSAlert()
            alert.messageText = "Yecatz 连接码"
            alert.informativeText = "将八位数字私下发给对方，5 分钟内有效。短码不适合传输敏感文件。"
            alert.accessoryView = field
            alert.addButton(withTitle: "复制连接码")
            alert.addButton(withTitle: "关闭")
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(code, forType: .string)
            }
        }
        transfer.confirmPair = { name, finish in
            let alert = NSAlert()
            alert.messageText = "有一只 Yecatz 想连接"
            alert.informativeText = "设备：\(name)\n请确认是你分享连接码的对象。"
            alert.addButton(withTitle: "连接")
            alert.addButton(withTitle: "拒绝")
            NSApp.activate(ignoringOtherApps: true)
            finish(alert.runModal() == .alertFirstButtonReturn)
        }
        transfer.chooseDestination = { name, size, finish in
            let panel = NSSavePanel()
            panel.title = "接收文件"
            panel.message = "对方向你发送文件（\(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))）。选择保存位置后开始接收。"
            panel.nameFieldStringValue = name
            panel.canCreateDirectories = true
            NSApp.activate(ignoringOtherApps: true)
            finish(panel.runModal() == .OK ? panel.url : nil)
        }
    }

    @objc private func hostTransfer() {
        guard !updateInstalling else { pet.transferNotice("更新准备好了再连接。"); return }
        guard pet.transferState == .idle else { pet.transferNotice("先结束当前传输。"); return }
        transfer.startHosting()
    }

    @objc private func joinTransfer() {
        guard !updateInstalling else { pet.transferNotice("更新准备好了再连接。"); return }
        guard pet.transferState == .idle else { pet.transferNotice("先结束当前传输。"); return }
        let field = NSTextField(string: "")
        field.placeholderString = "输入八位数字"
        field.frame = NSRect(x: 0, y: 0, width: 370, height: 26)
        let alert = NSAlert()
        alert.messageText = "连接另一只 Yecatz"
        alert.informativeText = "输入对方生成的八位数字，双方需要处在可以互访的同一局域网。"
        alert.accessoryView = field
        alert.addButton(withTitle: "连接")
        alert.addButton(withTitle: "取消")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        guard let code = TransferCode(field.stringValue) else {
            pet.transferNotice("连接码不正确。")
            return
        }
        guard !updateInstalling, pet.transferState == .idle else { return }
        transfer.connect(code)
    }

    @objc private func disconnectTransfer() {
        relayTransfer.cancel()
        transfer.disconnect()
        pet.transferNotice("纸箱收好了。")
    }
    @objc private func checkForUpdates() { checkUpdates(manual: true) }

    private func checkUpdates(manual: Bool) {
        guard updateTask == nil,
              let owner = Bundle.main.object(forInfoDictionaryKey: "YecatzUpdateOwner") as? String,
              let repository = Bundle.main.object(forInfoDictionaryKey: "YecatzUpdateRepository") as? String,
              let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else { return }
        let checker = GitHubUpdateChecker(owner: owner, repository: repository)
        updateTask = Task { [weak self] in
            var installing = false
            defer {
                self?.updateTask = nil
                self?.updateInstalling = false
                self?.updateMenuItem?.title = "检查更新…"
            }
            do {
                let result = try await checker.check(current: current)
                let alert = NSAlert()
                switch result {
                case .update(let update):
                    alert.messageText = "Yecatz 有新版本"
                    alert.informativeText = "发现 macOS 版本 \(update.release.tag_name)，当前版本为 \(current)。更新将下载并重启 Yecatz，新版启动成功后自动清理被替换的旧应用。请先完成正在进行的文件传输。"
                    alert.addButton(withTitle: "下载并更新")
                    alert.addButton(withTitle: "稍后")
                    alert.addButton(withTitle: "查看更新说明")
                    let response = alert.runModal()
                    if response == .alertThirdButtonReturn {
                        NSWorkspace.shared.open(update.release.html_url)
                    } else if response == .alertFirstButtonReturn {
                        guard self?.pet.transferState == .idle else {
                            self?.pet.transferNotice("传完文件再更新。")
                            return
                        }
                        installing = true
                        self?.updateInstalling = true
                        self?.updateMenuItem?.title = "正在下载并准备更新…"
                        try await MacUpdateInstaller.install(update)
                        NSApp.terminate(nil)
                    }
                case .noCompatibleRelease(let latest):
                    guard manual else { return }
                    alert.messageText = "暂时没有适用的更新包"
                    alert.informativeText = latest.map { "GitHub 最新发布为 \($0)，尚未提供适合这台 Mac 的安装包。" } ?? "GitHub 尚未发布适合这台 Mac 的安装包。"
                    alert.addButton(withTitle: "好")
                    alert.runModal()
                case .current:
                    guard manual else { return }
                    alert.messageText = "已经是最新版本"
                    alert.informativeText = "当前版本：\(current)"
                    alert.addButton(withTitle: "好")
                    alert.runModal()
                }
            } catch {
                guard manual || installing else { return }
                let alert = NSAlert()
                alert.messageText = installing ? "更新未完成" : "暂时无法检查更新"
                alert.informativeText = error.localizedDescription
                alert.addButton(withTitle: "好")
                alert.runModal()
            }
        }
    }
    @objc func hidePet() {
        chat.hideAll()
        window.orderOut(nil)
    }
    func applicationWillTerminate(_ notification: Notification) {
        relayTransfer.shutdown()
        transfer.shutdown()
    }
    @objc func quit() { NSApp.terminate(nil) }
    func chatMoved() { chat.parentMoved() }
}
MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
