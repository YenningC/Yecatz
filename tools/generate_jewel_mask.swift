// Run from the repository root after compiling with the macOS SDK.
// The generated texture supplies facets; the original sprite supplies every silhouette pixel.
import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let assets = root.appendingPathComponent("Assets")
let output = assets.appendingPathComponent("Wardrobe")
let material = try load(root.appendingPathComponent("tools/materials/diamond-pave.png"), size: 128)
let phases = 12
func bitmap(_ w: Int, _ h: Int) -> NSBitmapImageRep {
    let b = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                            isPlanar: false, colorSpaceName: .deviceRGB, bitmapFormat: .alphaNonpremultiplied, bytesPerRow: w * 4, bitsPerPixel: 32)!
    memset(b.bitmapData!, 0, b.bytesPerRow * h)
    return b
}
func load(_ url: URL, size: Int? = nil) throws -> NSBitmapImageRep {
    let source = NSBitmapImageRep(data: try Data(contentsOf: url))!.cgImage!
    let width = size ?? source.width, height = size ?? source.height
    let result = bitmap(width, height)
    let ctx = CGContext(data: result.bitmapData!, width: width, height: height,
                        bitsPerComponent: 8, bytesPerRow: result.bytesPerRow,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
    return result
}
func rgba(_ image: NSBitmapImageRep, _ x: Int, _ y: Int) -> (Double, Double, Double, Double) {
    let p = image.bitmapData! + y * image.bytesPerRow + x * 4
    return (Double(p[0]) / 255, Double(p[1]) / 255, Double(p[2]) / 255, Double(p[3]) / 255)
}
func put(_ image: NSBitmapImageRep, _ x: Int, _ y: Int, _ r: Double, _ g: Double, _ b: Double, _ a: Double) {
    let p = image.bitmapData! + y * image.bytesPerRow + x * 4
    p[0] = UInt8(clamp(r) * 255); p[1] = UInt8(clamp(g) * 255)
    p[2] = UInt8(clamp(b) * 255); p[3] = UInt8(clamp(a) * 255)
}
func save(_ image: NSBitmapImageRep, _ name: String) throws {
    try image.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name + ".png"))
}
func clamp(_ x: Double, _ lo: Double = 0, _ hi: Double = 1) -> Double { min(hi, max(lo, x)) }
func gaussian(_ x: Double, _ y: Double, _ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double) -> Double {
    exp(-pow((x - cx) / rx, 2) - pow((y - cy) / ry, 2))
}
for name in ["cat", "cat-blink", "cat-entry"] {
    let original = try load(assets.appendingPathComponent(name + ".png"))
    let w = original.pixelsWide, h = original.pixelsHigh
    let cells = name == "cat-entry" ? 4 : 1
    let cellWidth = w / cells
    let layer = bitmap(w, h), erase = bitmap(w, h)
    let sparks = (0..<phases).map { _ in bitmap(w, h) }
    // Positions remain on the same stones throughout the cycle, with a soft rise and fall.
    let glints: [(Double, Double, Double)] = [(59, 35, 0), (85, 54, 0.30), (118, 75, 0.62), (72, 95, 0.86)]
    for y in 0..<Int(ceil(Double(h) * 115 / 220)) {
        for x in 0..<w {
            let alpha = rgba(original, x, y).3
            guard alpha > 0 else { continue }
            let cell = x / cellWidth
            // Facet blocks match the sprite's native pixel grid; no photographic subpixel noise.
            let xx = floor(Double(x % cellWidth) / Double(cellWidth) * 180 / 1.5) * 1.5 + 0.75
            let yy = floor(Double(y) / Double(h) * 220 / 1.5) * 1.5 + 0.75
            let side = cells == 4 && cell < 3
            let center = side ? 95.0 : (cells == 4 ? 91.0 : 90.0)
            let nx = clamp((xx - center) / 52, -1, 1)
            let ny = clamp((yy - 75) / 43, -1, 1)
            let dome = sqrt(max(0, 1 - nx * nx - ny * ny * 0.45))
            var light = 0.20 + 0.74 * dome - 0.19 * nx - 0.10 * ny
            if yy < 57 {
                let earLight = 0.72 - 0.10 * nx - 0.06 * (57 - yy) / 38
                    - 0.12 * gaussian(xx, yy, side ? 109 : 51, 40, 7, 15)
                    - 0.12 * gaussian(xx, yy, 130, 40, 7, 15)
                let earBlend = clamp((57 - yy) / 14)
                light = light * (1 - earBlend) + earLight * earBlend
            }
            // Shallow brow and muzzle relief under an opaque, continuous covering; no eye holes.
            if yy > 48 {
                light -= 0.17 * gaussian(xx, yy, center - 21, 73, 14, 6)
                light -= 0.17 * gaussian(xx, yy, center + 21, 73, 14, 6)
                light += 0.12 * gaussian(xx, yy, center - 3, 86, 10, 13)
                light -= 0.08 * gaussian(xx, yy, center, 103, 24, 5)
            }
            // Keep the original edge/ear shape and define it with a narrow silver rim.
            var edge = false
            let step = max(1, cellWidth / 180)
            for (dx, dy) in [(-step, 0), (step, 0), (0, -step), (0, step)] {
                let px = x + dx, py = y + dy
                if px < cell * cellWidth || px >= (cell + 1) * cellWidth || py < 0 || py >= h
                    || rgba(original, px, py).3 < 0.25 { edge = true }
            }
            if edge { light *= 0.55 }
            // Project a stable material atlas around the head; the three walking cells share it.
            let u = clamp(0.5 + asin(nx * 0.86) / 2.2)
            let v = clamp((yy - 15) / 102)
            let tx = min(material.pixelsWide - 1, Int(u * Double(material.pixelsWide - 1)))
            let ty = min(material.pixelsHigh - 1, Int(v * Double(material.pixelsHigh - 1)))
            let m = rgba(material, tx, ty)
            let luminance = m.0 * 0.3 + m.1 * 0.55 + m.2 * 0.15
            let value = clamp((0.14 + luminance * 0.86) * light)
            let quantized = round(value * 10) / 10
            put(layer, x, y, quantized * 0.95, quantized * 0.98, quantized + 0.026, alpha)
            // Fully remove the old head only where the replacement exists; alpha applied once.
            put(erase, x, y, 1, 1, 1, 1)
            for (gx, gy, phase) in glints {
                let adjustedX = gx + (side ? 6 : 0)
                let distance = abs(xx - adjustedX) + abs(yy - gy)
                guard distance < 3.5 else { continue }
                let core = abs(xx - adjustedX) < 0.65 && abs(yy - gy) < 0.65
                let cross = (abs(xx - adjustedX) < 0.45 || abs(yy - gy) < 0.45) && distance < 2.5
                guard core || cross else { continue }
                for frame in 0..<phases {
                    let cycle = Double(frame) / Double(phases)
                    let d = min(abs(cycle - phase), 1 - abs(cycle - phase))
                    let brightness = pow(max(0, 1 - d / 0.22), 2)
                    if brightness > 0 {
                        put(sparks[frame], x, y, 0.97, 0.99, 1, alpha * brightness * (core ? 1 : 0.65))
                    }
                }
            }
        }
    }
    try save(layer, name + "-clothes-jewel")
    try save(erase, name + "-clothes-jewel-erase")
    for frame in 0..<phases {
        let compact = bitmap(180 * cells, 220)
        for py in 0..<220 { for px in 0..<(180 * cells) {
            let c = rgba(sparks[frame], min(w-1, Int((Double(px)+0.5) * Double(w) / Double(180*cells))), min(h-1, Int((Double(py)+0.5) * Double(h)/220)))
            put(compact, px, py, c.0, c.1, c.2, c.3)
        } }
        try save(compact, name + "-clothes-jewel-spark-\(frame)")
    }
    print("Generated \(name): fitted silver pavé + \(phases) glint frames")
}
