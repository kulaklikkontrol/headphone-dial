import AppKit
// Renders the app icon from plain vector paths (no SF Symbols: their license forbids use in app icons).
// Usage: swift tools/make_icon.swift <out-dir>
//   writes AppIcon.iconset/*.png (for iconutil) and AppIcon.appiconset/*.png + Contents.json (for Xcode).

let out = CommandLine.arguments[1]
let iconset = "\(out)/AppIcon.iconset"
let appiconset = "\(out)/AppIcon.appiconset"
for d in [iconset, appiconset] { try? FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: true) }

func render(_ px: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let k = CGFloat(px) / 1024
    let t = NSAffineTransform(); t.scale(by: k); t.concat()

    // Background squircle (macOS icon grid: 824pt body inside 1024 canvas)
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let bg = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.shadowBlurRadius = 24
    shadow.set()
    NSColor.black.setFill(); bg.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors: [NSColor(calibratedRed: 0.17, green: 0.19, blue: 0.24, alpha: 1),
                        NSColor(calibratedRed: 0.05, green: 0.05, blue: 0.08, alpha: 1)])!.draw(in: bg, angle: -90)

    // Soft accent glow behind the headphones
    NSGraphicsContext.saveGraphicsState()
    bg.addClip()
    NSGradient(colors: [NSColor(calibratedRed: 0.30, green: 0.50, blue: 1.0, alpha: 0.35),
                        NSColor(calibratedRed: 0.30, green: 0.50, blue: 1.0, alpha: 0.0)])!
        .draw(fromCenter: NSPoint(x: 512, y: 470), radius: 0, toCenter: NSPoint(x: 512, y: 470), radius: 420, options: [])
    NSGraphicsContext.restoreGraphicsState()

    let beige = NSColor(calibratedRed: 0.95, green: 0.84, blue: 0.68, alpha: 1)
    let beigeDark = NSColor(calibratedRed: 0.80, green: 0.66, blue: 0.50, alpha: 1)

    // Headband: thick arc
    let band = NSBezierPath()
    band.appendArc(withCenter: NSPoint(x: 512, y: 480), radius: 250, startAngle: 168, endAngle: 12, clockwise: true)
    band.lineWidth = 58
    band.lineCapStyle = .round
    beige.setStroke(); band.stroke()

    // Ear cups
    func cup(_ x: CGFloat) {
        let outer = NSBezierPath(roundedRect: NSRect(x: x, y: 300, width: 150, height: 250), xRadius: 70, yRadius: 70)
        NSGradient(colors: [beige, beigeDark])!.draw(in: outer, angle: -90)
        let pad = NSBezierPath(roundedRect: NSRect(x: x + 30, y: 335, width: 90, height: 180), xRadius: 45, yRadius: 45)
        NSColor(calibratedRed: 0.10, green: 0.10, blue: 0.13, alpha: 0.85).setFill(); pad.fill()
    }
    cup(237); cup(637)

    // Sound waves between the cups
    let blue = NSColor(calibratedRed: 0.45, green: 0.66, blue: 1.0, alpha: 1)
    for (i, r) in [CGFloat(40), 78].enumerated() {
        let w = NSBezierPath()
        w.appendArc(withCenter: NSPoint(x: 512, y: 425), radius: r, startAngle: 215, endAngle: 145, clockwise: true)
        let w2 = NSBezierPath()
        w2.appendArc(withCenter: NSPoint(x: 512, y: 425), radius: r, startAngle: -35, endAngle: 35, clockwise: false)
        for p in [w, w2] {
            p.lineWidth = 22; p.lineCapStyle = .round
            blue.withAlphaComponent(i == 0 ? 1 : 0.6).setStroke(); p.stroke()
        }
    }
    let dot = NSBezierPath(ovalIn: NSRect(x: 497, y: 410, width: 30, height: 30))
    blue.setFill(); dot.fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func save(_ rep: NSBitmapImageRep, _ path: String) {
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

var images: [String] = []
for (size, scale) in [(16,1),(16,2),(32,1),(32,2),(128,1),(128,2),(256,1),(256,2),(512,1),(512,2)] {
    let name = scale == 1 ? "icon_\(size)x\(size).png" : "icon_\(size)x\(size)@2x.png"
    let rep = render(size * scale)
    save(rep, "\(iconset)/\(name)")
    save(rep, "\(appiconset)/\(name)")
    images.append("""
        { "filename" : "\(name)", "idiom" : "mac", "scale" : "\(scale)x", "size" : "\(size)x\(size)" }
    """)
}
let json = """
{
  "images" : [
\(images.joined(separator: ",\n"))
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
"""
try! json.write(toFile: "\(appiconset)/Contents.json", atomically: true, encoding: .utf8)
save(render(1024), "\(out)/AppIcon-1024.png")
