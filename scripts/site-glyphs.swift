// Writes the app glyphs the website's replicas draw their lane badges with:
// site/images/glyph-<app>.png, the glyph alone as alpha (white), cropped to
// the icon's plate. The page paints the plate in the lane color and the
// glyph in the app's glyph color on top, as the app does (recolorPlate), so
// one file per app serves every color. Reads the installed apps' icons.
//   swift scripts/site-glyphs.swift site/images
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "site/images"
// Each app's plate and glyph colors: app/ClaudeProvider.swift, app/ChatGPTProvider.swift.
let apps: [(id: String, path: String, plate: [Double], glyph: [Double])] = [
    ("claude", "/Applications/Claude.app", [0.898, 0.398, 0.253], [0.975, 0.975, 0.975]),
    ("chatgpt", "/Applications/ChatGPT.app", [0.950, 0.950, 0.953], [0.113, 0.120, 0.157]),
]
let px = 512, side = 192
for app in apps {
    let icon = NSWorkspace.shared.icon(forFile: app.path)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: px * 4,
                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    icon.draw(in: CGRect(x: 0, y: 0, width: px, height: px))
    let src = ctx.data!.bindMemory(to: UInt8.self, capacity: px * px * 4)
    // The plate: where the icon is opaque.
    var minX = px, minY = px, maxX = 0, maxY = 0
    for y in 0..<px { for x in 0..<px where src[(y * px + x) * 4 + 3] > 250 {
        minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
    }}
    let d = (0..<3).map { app.glyph[$0] - app.plate[$0] }
    let dd = d.reduce(0) { $0 + $1 * $1 }
    let w = maxX - minX + 1, h = maxY - minY + 1
    let mask = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                         space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let dst = mask.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
    for y in 0..<h { for x in 0..<w {
        let i = ((y + minY) * px + x + minX) * 4
        let a = Double(src[i + 3])
        guard a > 0 else { continue }
        var t = 0.0
        for c in 0..<3 { t += (Double(src[i + c]) / a - app.plate[c]) * d[c] }
        let g = UInt8((min(max(t / dd, 0), 1) * a).rounded())
        let o = (y * w + x) * 4
        dst[o] = g; dst[o + 1] = g; dst[o + 2] = g; dst[o + 3] = g
    }}
    // Down to a size that stays sharp at the page's largest badge.
    let small = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                          space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    small.interpolationQuality = .high
    small.draw(mask.makeImage()!, in: CGRect(x: 0, y: 0, width: side, height: side))
    let rep = NSBitmapImageRep(cgImage: small.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/glyph-\(app.id).png"))
    print("glyph-\(app.id).png plate \(w)x\(h)")
}
