"""Render actual AppKit interaction code at 10 fps for visual review (macOS)."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
HARNESS = r'''import ImageIO
import UniformTypeIdentifiers
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let cat = NSImage(contentsOf: root.appendingPathComponent("Assets/cat.png"))!
private let actions: [(String, Interaction)] = [("wave", .wave),("flower", .flower),("tear", .tear),("hug", .hug),("monster", .monster),("coffee", .coffee),("tidy", .tidy),("note", .note)]
private func render(_ action: Interaction, _ frame: Int) -> CGImage {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 440, pixelsHigh: 530, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let graphics = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = graphics
    graphics.cgContext.scaleBy(x: 2, y: 2)
    graphics.imageInterpolation = .none
    fill(NSRect(x:0,y:0,width:220,height:265),NSColor(srgbRed:0.97,green:0.96,blue:0.94,alpha:1))
    action.draw(cat:cat,frame:frame)
    NSGraphicsContext.restoreGraphicsState()
    return rep.cgImage!
}
assert(Set(InteractionArt.sprites.keys) == ["paw", "palm", "rose", "cup", "steam", "note", "heart", "bubble", "star", "pop", "tear"])
for (name, action) in actions {
    assert(NSBitmapImageRep(cgImage:render(action,0)).representation(using:.png,properties:[:]) == NSBitmapImageRep(cgImage:render(action,action.frameCount-1)).representation(using:.png,properties:[:]), "Animation must finish in its starting pose")
    let url = root.appendingPathComponent("previews/interaction-\(name).gif")
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, action.frameCount + 10, nil)!
    CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    for frame in 0..<(action.frameCount + 10) {
        let image = render(action,min(frame,action.frameCount - 1))
        CGImageDestinationAddImage(dest,image,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.1,kCGImagePropertyGIFUnclampedDelayTime:0.1]] as CFDictionary)
        if frame == 9 {
            let png = NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!
            try png.write(to:root.appendingPathComponent("previews/interaction-\(name).png"))
        }
    }
    guard CGImageDestinationFinalize(dest) else { fatalError("GIF encoding failed") }
    print(name,action.frameCount)
}

let trashURL = root.appendingPathComponent("previews/interaction-trash.gif")
let trash = CGImageDestinationCreateWithURL(trashURL as CFURL, UTType.gif.identifier as CFString, 44, nil)!
CGImageDestinationSetProperties(trash,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
for frame in 0..<44 {
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:440,pixelsHigh:530,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx=NSGraphicsContext(bitmapImageRep:rep)!
    NSGraphicsContext.current=ctx;ctx.cgContext.scaleBy(x:2,y:2);ctx.imageInterpolation = .none
    fill(NSRect(x:0,y:0,width:220,height:265),NSColor(srgbRed:0.97,green:0.96,blue:0.94,alpha:1))
    TrashPerformance(cat:cat,time:Double(frame)*0.1).draw()
    NSGraphicsContext.restoreGraphicsState()
    CGImageDestinationAddImage(trash,rep.cgImage!,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.1]] as CFDictionary)
    if frame==12 || frame==19 {try rep.representation(using:.png,properties:[:])!.write(to:root.appendingPathComponent("previews/trash-\(frame).png"))}
}
assert(CGImageDestinationFinalize(trash))

let trioURL = root.appendingPathComponent("previews/interactions.gif")
private let groups: [[Interaction]] = [[.wave, .flower, .hug], [.coffee, .tidy, .note]]
let groupFrames = 34
let totalFrames = groupFrames * groups.count
let trio = CGImageDestinationCreateWithURL(trioURL as CFURL, UTType.gif.identifier as CFString, totalFrames, nil)!
CGImageDestinationSetProperties(trio,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
for frame in 0..<totalFrames {
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:660,pixelsHigh:265,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    let ctx=NSGraphicsContext(bitmapImageRep:rep)!.cgContext
    ctx.interpolationQuality = .none
    for (index, action) in groups[frame / groupFrames].enumerated() {
        let step = min(frame % groupFrames, action.frameCount - 1)
        ctx.draw(render(action, step), in: CGRect(x: index * 220, y: 0, width: 220, height: 265))
    }
    CGImageDestinationAddImage(trio,rep.cgImage!,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.1]] as CFDictionary)
}
assert(CGImageDestinationFinalize(trio))
'''

if __name__ == "__main__":
    source = (ROOT / "macos" / "main.swift").read_text().split("final class PetView:")[0]
    (ROOT / "previews").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="yecatz-animation-") as directory:
        path = Path(directory)
        swift = path / "main.swift"
        swift.write_text(source + HARNESS)
        shutil.copyfile(ROOT / "Assets/Interactions.json", path / "Interactions.json")
        command = ["xcrun", "swiftc"]
        if os.environ.get("SDKROOT"):
            command += ["-sdk", os.environ["SDKROOT"]]
        sources = [ROOT / "macos" / name for name in ("DailyWeather.swift", "Weather.swift", "WardrobeCollection.swift")]
        subprocess.run(command + [str(swift), *map(str, sources), "-o", str(path / "preview")], check=True)
        subprocess.run([str(path / "preview")], cwd=ROOT, check=True)
