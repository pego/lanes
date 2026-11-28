// Draws site/og.png, the 1200x630 card social networks show for the landing
// page: the logo, the headline and the hero's track of lanes. The type
// matches the page: Inter from site/fonts, with the hero's weight, tracking
// and coral "lane" with its azure full stop.
//   swift scripts/og-image.swift site/og.png
import AppKit
import CoreText

let out = CommandLine.arguments[1]
let W: CGFloat = 1200, H: CGFloat = 630

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let bg = rgb(0x1B1320), ink = rgb(0xF6F1F7), muted = rgb(0xB6A9BB)
let coral = rgb(0xF47369), peach = rgb(0xFFA48A), azure = rgb(0x88DCFF)

// Inter, straight from the page's own font file, at a given weight. The
// optical size follows the point size, as the browser does (14–32).
let fontURL = URL(fileURLWithPath: "site/fonts/Inter.woff2") as CFURL
guard let base = (CTFontManagerCreateFontDescriptorsFromURL(fontURL) as? [CTFontDescriptor])?.first else {
    fatalError("Can't read site/fonts/Inter.woff2")
}
func inter(_ size: CGFloat, _ weight: CGFloat) -> CTFont {
    let axes: [NSNumber: NSNumber] = [
        NSNumber(value: 0x77676874): NSNumber(value: Double(weight)),            // wght
        NSNumber(value: 0x6F70737A): NSNumber(value: Double(min(32, max(14, size)))), // opsz
    ]
    let d = CTFontDescriptorCreateCopyWithAttributes(base, [kCTFontVariationAttribute: axes] as CFDictionary)
    return CTFontCreateWithFontDescriptor(d, size, nil)
}
func line(_ s: String, _ font: CTFont, _ color: CGColor, tracking: CGFloat) -> CTLine {
    let size = CTFontGetSize(font)
    let attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        NSAttributedString.Key(kCTKernAttributeName as String): size * tracking,
    ]
    return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
}
func width(_ l: CTLine) -> CGFloat { CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)) }

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

// Background and the two glows of the hero.
ctx.setFillColor(bg)
ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
func glow(_ c: CGColor, at p: CGPoint, radius: CGFloat, alpha: CGFloat) {
    let g = CGGradient(colorsSpace: cs, colors: [c.copy(alpha: alpha)!, c.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(g, startCenter: p, startRadius: 0, endCenter: p, endRadius: radius, options: [])
}
glow(coral, at: CGPoint(x: 220, y: H - 190), radius: 620, alpha: 0.20)
glow(azure, at: CGPoint(x: 1020, y: 120), radius: 560, alpha: 0.12)

// The track, as in the hero: one lane per account, numbered, in its color,
// with its app's badge (the glyph from site/images on a plate in the lane's
// color) and its meter.
func glyph(_ app: String, _ color: CGColor, side: Int) -> CGImage? {
    guard let src = NSImage(contentsOfFile: "site/images/glyph-\(app).png")?
            .cgImage(forProposedRect: nil, context: nil, hints: nil),
          let g = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    g.interpolationQuality = .high
    g.draw(src, in: CGRect(x: 0, y: 0, width: side, height: side))
    g.setBlendMode(.sourceIn)
    g.setFillColor(color)
    g.fill(CGRect(x: 0, y: 0, width: side, height: side))
    return g.makeImage()
}
let lanes: [(num: String, app: String, name: String, color: UInt32, used: CGFloat)] = [
    ("01", "claude", "Personal", 0xF47369, 0.34),
    ("02", "claude", "Work", 0x4FA8F0, 0.72),
    ("03", "chatgpt", "Work Research", 0x4FA8F0, 0.18),
    ("04", "chatgpt", "Client Acme", 0xF2A93B, 0.51),
    ("05", "claude", "Studio", 0x3DBE7A, 0.09),
]
let track = CGRect(x: 636, y: 112, width: 540, height: 390)
let rowH = track.height / CGFloat(lanes.count)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 50, color: rgb(0x000000, 0.5))
ctx.addPath(CGPath(roundedRect: track, cornerWidth: 22, cornerHeight: 22, transform: nil))
ctx.setFillColor(rgb(0x2A2030, 1))
ctx.fillPath()
ctx.restoreGState()
ctx.addPath(CGPath(roundedRect: track.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 22, cornerHeight: 22, transform: nil))
ctx.setStrokeColor(rgb(0xFFFFFF, 0.09))
ctx.setLineWidth(1)
ctx.strokePath()
for (i, l) in lanes.enumerated() {
    let c = rgb(l.color)
    let mid = track.maxY - rowH * (CGFloat(i) + 0.5)
    if i > 0 {
        ctx.saveGState()
        ctx.setStrokeColor(rgb(0xFFFFFF, 0.10))
        ctx.setLineDash(phase: 0, lengths: [7, 5])
        ctx.move(to: CGPoint(x: track.minX + 18, y: mid + rowH / 2))
        ctx.addLine(to: CGPoint(x: track.maxX - 18, y: mid + rowH / 2))
        ctx.strokePath()
        ctx.restoreGState()
    }
    let num = line(l.num, inter(24, 800), c, tracking: -0.02)
    ctx.textPosition = CGPoint(x: track.minX + 22, y: mid - 9)
    CTLineDraw(num, ctx)
    // The badge: plate, then glyph.
    let b = CGRect(x: track.minX + 66, y: mid - 19, width: 38, height: 38)
    ctx.addPath(CGPath(roundedRect: b, cornerWidth: 9, cornerHeight: 9, transform: nil))
    ctx.setFillColor(c)
    ctx.fillPath()
    if let gl = glyph(l.app, l.app == "claude" ? rgb(0xF9F9F9) : rgb(0x1D1F28), side: 76) {
        ctx.draw(gl, in: b)
    }
    let name = line(l.name, inter(19, 650), ink, tracking: -0.01)
    ctx.textPosition = CGPoint(x: track.minX + 118, y: mid - 7)
    CTLineDraw(name, ctx)
    // The meter, with its runner.
    let bar = CGRect(x: track.minX + 300, y: mid - 4, width: track.width - 300 - 28, height: 8)
    ctx.addPath(CGPath(roundedRect: bar, cornerWidth: 4, cornerHeight: 4, transform: nil))
    ctx.setFillColor(rgb(0xFFFFFF, 0.10))
    ctx.fillPath()
    let fill = CGRect(x: bar.minX, y: bar.minY, width: bar.width * l.used, height: bar.height)
    ctx.addPath(CGPath(roundedRect: fill, cornerWidth: 4, cornerHeight: 4, transform: nil))
    ctx.setFillColor(c)
    ctx.fillPath()
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 14, color: c)
    ctx.setFillColor(c)
    ctx.fillEllipse(in: CGRect(x: fill.maxX - 8, y: mid - 8, width: 16, height: 16))
    ctx.restoreGState()
}

// Logo and wordmark.
let left: CGFloat = 68
if let logo = NSImage(contentsOfFile: "docs/images/logo.svg") {
    logo.draw(in: NSRect(x: left - 8, y: H - 66 - 64, width: 64, height: 64))
}
let mark = line("Lanes", inter(34, 750), ink, tracking: -0.02)
ctx.textPosition = CGPoint(x: left + 66, y: H - 66 - 44)
CTLineDraw(mark, ctx)

// Headline: Inter 800, the hero's -0.035em, three lines at 0.98 leading.
let size: CGFloat = 78
let font = inter(size, 800)
let lead = size * 0.98
let top = H - 236
func draw(_ s: String, _ color: CGColor, x: CGFloat, y: CGFloat) -> CGFloat {
    let l = line(s, font, color, tracking: -0.035)
    ctx.textPosition = CGPoint(x: x, y: y)
    CTLineDraw(l, ctx)
    return width(l)
}
_ = draw("Every AI", ink, x: left, y: top)
_ = draw("account in its", ink, x: left, y: top - lead)
let y3 = top - lead * 2
var x = left + draw("own ", ink, x: left, y: y3)

// "lane" in the coral-to-peach sweep, clipped to its glyphs.
let laneLine = line("lane", font, ink, tracking: -0.035)
let laneW = width(laneLine)
ctx.saveGState()
ctx.setTextDrawingMode(.clip)
ctx.textPosition = CGPoint(x: x, y: y3)
CTLineDraw(laneLine, ctx)
let sweep = CGGradient(colorsSpace: cs, colors: [coral, peach] as CFArray, locations: [0.15, 0.85])!
ctx.drawLinearGradient(sweep, start: CGPoint(x: x, y: 0), end: CGPoint(x: x + laneW, y: 0), options: [])
ctx.restoreGState()
ctx.setTextDrawingMode(.fill)
x += laneW
_ = draw(".", azure, x: x, y: y3)

// Footnote.
let foot = line("Claude & ChatGPT on macOS · Free and open source", inter(22, 500), muted, tracking: 0)
ctx.textPosition = CGPoint(x: left, y: 68)
CTLineDraw(foot, ctx)
// The app icons are on the card, so the disclaimer is too.
let legal = line("Independent project, not affiliated with Anthropic or OpenAI", inter(15, 500), muted.copy(alpha: 0.8)!, tracking: 0)
ctx.textPosition = CGPoint(x: track.maxX - width(legal), y: 74)
CTLineDraw(legal, ctx)

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
