// Draws the app icon and writes Assets/AppIcon.icns plus site/icon.png.
// Run: swift scripts/make-icon.swift   (from the repo root)
import AppKit

let canvas: CGFloat = 1024

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func drawIcon() -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext

    // macOS icon grid: an 824pt body centred on the 1024 canvas.
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let squircle = NSBezierPath(roundedRect: body, xRadius: 186, yRadius: 186)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    color(0xB5532A).setFill()
    squircle.fill()
    ctx.restoreGState()

    NSGradient(colors: [color(0xF6C27A), color(0xE08A45), color(0xA4471F)], atLocations: [0, 0.5, 1], colorSpace: .sRGB)!
        .draw(in: squircle, angle: -90)

    // Soft top sheen, like light on glass.
    ctx.saveGState()
    squircle.addClip()
    NSGradient(colors: [NSColor.white.withAlphaComponent(0.35), NSColor.white.withAlphaComponent(0)])!
        .draw(in: NSBezierPath(ovalIn: NSRect(x: 40, y: 560, width: 944, height: 520)), relativeCenterPosition: NSPoint(x: 0, y: 0.4))
    ctx.restoreGState()

    // Frosted glass panel: the launcher window.
    let panelRect = NSRect(x: 214, y: 250, width: 596, height: 470)
    let panel = NSBezierPath(roundedRect: panelRect, xRadius: 92, yRadius: 92)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: color(0x5A2410, 0.35).cgColor)
    NSColor.white.withAlphaComponent(0.26).setFill()
    panel.fill()
    ctx.restoreGState()
    NSGradient(colors: [NSColor.white.withAlphaComponent(0.30), NSColor.white.withAlphaComponent(0.06)])!.draw(in: panel, angle: -90)
    NSColor.white.withAlphaComponent(0.65).setStroke()
    panel.lineWidth = 5
    panel.stroke()

    // Search-bar line at the top of the panel.
    let bar = NSBezierPath(roundedRect: NSRect(x: 282, y: 628, width: 300, height: 26), xRadius: 13, yRadius: 13)
    NSColor.white.withAlphaComponent(0.75).setFill()
    bar.fill()

    // The tamarind pod: three lobes along a gentle arc, with a short stem.
    let lobes: [(CGFloat, CGFloat, CGFloat)] = [(362, 380, 70), (476, 418, 78), (596, 446, 72)]
    let spine = NSBezierPath()
    spine.move(to: NSPoint(x: lobes[0].0, y: lobes[0].1))
    spine.curve(to: NSPoint(x: lobes[2].0, y: lobes[2].1), controlPoint1: NSPoint(x: 420, y: 412), controlPoint2: NSPoint(x: 540, y: 446))
    let joined = (spine.cgPath.copy(strokingWithWidth: 112, lineCap: .round, lineJoin: .round, miterLimit: 1))
    var podPath = joined
    for (x, y, r) in lobes { podPath = podPath.union(CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2), transform: nil)) }
    let pod = NSBezierPath(cgPath: podPath)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: color(0x3A1608, 0.45).cgColor)
    color(0x6B3417).setFill()
    pod.fill()
    ctx.restoreGState()
    ctx.saveGState()
    pod.addClip()
    NSGradient(colors: [color(0xA0582A), color(0x5E2B12)])!.draw(in: pod.bounds, angle: -70)
    ctx.restoreGState()
    for (x, y, r) in lobes {
        let shine = NSBezierPath(ovalIn: NSRect(x: x - r * 0.55, y: y + r * 0.15, width: r * 0.7, height: r * 0.42))
        NSColor.white.withAlphaComponent(0.28).setFill()
        shine.fill()
    }
    let stem = NSBezierPath()
    stem.move(to: NSPoint(x: 662, y: 470))
    stem.curve(to: NSPoint(x: 742, y: 548), controlPoint1: NSPoint(x: 706, y: 492), controlPoint2: NSPoint(x: 730, y: 516))
    stem.lineWidth = 16
    stem.lineCapStyle = .round
    color(0x5E2B12).setStroke()
    stem.stroke()

    // Hairline rim so the edge stays crisp on any wallpaper.
    NSColor.white.withAlphaComponent(0.22).setStroke()
    let rim = NSBezierPath(roundedRect: body.insetBy(dx: 2, dy: 2), xRadius: 184, yRadius: 184)
    rim.lineWidth = 4
    rim.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func resized(_ rep: NSBitmapImageRep, to size: Int) -> Data {
    let out = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: out)
    NSGraphicsContext.current?.imageInterpolation = .high
    rep.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    return out.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let master = drawIcon()
let iconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try resized(master, to: base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try resized(master, to: base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try fm.createDirectory(atPath: "Assets", withIntermediateDirectories: true)
try resized(master, to: 512).write(to: URL(fileURLWithPath: "site/icon.png"))
try resized(master, to: 1024).write(to: URL(fileURLWithPath: "Assets/AppIcon-1024.png"))

let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconset.path, "-o", "Assets/AppIcon.icns"]
try task.run()
task.waitUntilExit()
print(task.terminationStatus == 0 ? "Wrote Assets/AppIcon.icns, Assets/AppIcon-1024.png, site/icon.png" : "iconutil failed")
