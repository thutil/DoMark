// Frames raw window captures into Mac App Store screenshots: 2880×1800, a soft gradient
// in the icon's colours, a headline and the window with a drop shadow.
//
// Usage: swift Scripts/frame-shots.swift <raw dir> <out dir>
// Each raw capture is listed in `shots` below with its caption.
import AppKit

struct Palette {
    let top: UInt32, bottom: UInt32      // base gradient
    let glows: [(UInt32, CGPoint, CGFloat)] // soft colour blobs: colour, centre (0–1), radius (px)
    let ink: UInt32, accent: UInt32
    let dark: Bool
}

struct Shot {
    let raw: String        // file in the raw dir
    let out: String        // file in the out dir
    let title: String
    let accent: String     // the part of the title drawn in the accent colour
    let subtitle: String
    let palette: Palette
}

let shots = [
    Shot(raw: "reading.png", out: "1-reading.png",
         title: "Markdown, beautifully read.", accent: "beautifully",
         subtitle: "A native Mac reader with real typography — Thai included.",
         palette: Palette(top: 0xFFF3EC, bottom: 0xFFD3CB,
                          glows: [(0xFF8A80, CGPoint(x: 0.08, y: 0.15), 1100),
                                  (0xFFC37A, CGPoint(x: 0.95, y: 0.85), 1000),
                                  (0xFF6F91, CGPoint(x: 0.9, y: 0.1), 800)],
                          ink: 0x3A1420, accent: 0xE0475F, dark: false)),
    Shot(raw: "split.png", out: "2-split.png",
         title: "Write on the left. Read on the right.", accent: "Read",
         subtitle: "Edit the source and watch the preview follow as you type.",
         palette: Palette(top: 0xF5F0FF, bottom: 0xFFE0E7,
                          glows: [(0xB79CFF, CGPoint(x: 0.1, y: 0.8), 1100),
                                  (0xFF8FA3, CGPoint(x: 0.92, y: 0.2), 1000),
                                  (0x8FD3FF, CGPoint(x: 0.5, y: 0.05), 700)],
                          ink: 0x24173F, accent: 0x7B5CE0, dark: false)),
    Shot(raw: "code.png", out: "3-code.png",
         title: "Code that looks like code.", accent: "looks like",
         subtitle: "Syntax highlighting for 15 languages, in light and dark.",
         palette: Palette(top: 0x120D20, bottom: 0x2B1438,
                          glows: [(0xFF4F75, CGPoint(x: 0.1, y: 0.9), 1100),
                                  (0x6A4CFF, CGPoint(x: 0.92, y: 0.75), 1100),
                                  (0xFF9A5C, CGPoint(x: 0.85, y: 0.05), 700)],
                          ink: 0xFFFFFF, accent: 0xFF8AA0, dark: true)),
    Shot(raw: "math.png", out: "4-math.png",
         title: "Math, drawn natively.", accent: "natively",
         subtitle: "LaTeX formulas and tables — no web view, no waiting.",
         palette: Palette(top: 0xEEF7FF, bottom: 0xFFE6DE,
                          glows: [(0x7CC4FF, CGPoint(x: 0.05, y: 0.2), 1100),
                                  (0xFF9E8A, CGPoint(x: 0.95, y: 0.9), 1000),
                                  (0xA89CFF, CGPoint(x: 0.95, y: 0.1), 700)],
                          ink: 0x12233D, accent: 0x2F7BD8, dark: false)),
    Shot(raw: "folder.png", out: "5-folder.png",
         title: "Your whole notes folder.", accent: "whole",
         subtitle: "Open a folder, browse every file, jump between them with ⌘[ and ⌘].",
         palette: Palette(top: 0x17111F, bottom: 0x3A1730,
                          glows: [(0xFF7A4F, CGPoint(x: 0.92, y: 0.9), 1100),
                                  (0xC2477A, CGPoint(x: 0.05, y: 0.7), 1100),
                                  (0x5B6CFF, CGPoint(x: 0.1, y: 0.05), 700)],
                          ink: 0xFFFFFF, accent: 0xFFB08A, dark: true)),
]

let args = CommandLine.arguments
guard args.count == 3 else {
    print("usage: swift frame-shots.swift <raw dir> <out dir>")
    exit(1)
}
let rawDir = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args[2])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let size = NSSize(width: 2880, height: 1800)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let icon = NSImage(contentsOfFile: "Icon/Domark.icns")

func render(_ shot: Shot) throws {
    let rawURL = rawDir.appending(path: shot.raw)
    guard let window = NSImage(contentsOf: rawURL) else {
        print("⚠️  skipped \(shot.raw) — not found")
        return
    }
    // NSImage reports points; use the real pixel size of the capture
    let rep = window.representations.first!
    let windowPixels = NSSize(width: rep.pixelsWide, height: rep.pixelsHigh)
    if windowPixels.width < 1800 {
        print("⚠️  \(shot.raw) is only \(Int(windowPixels.width)) px wide — captured on a non-Retina screen, so it will look soft")
    }
    let p = shot.palette

    // RGB with no alpha — the App Store rejects screenshots that have an alpha channel
    let cg = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                       bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: false)
    defer { NSGraphicsContext.restoreGraphicsState() }
    cg.interpolationQuality = .high

    // Background — a base gradient with soft glows of colour drifting across it
    NSGradient(colors: [color(p.top), color(p.bottom)])!
        .draw(in: NSRect(origin: .zero, size: size), angle: -90)
    for (hex, at, radius) in p.glows {
        let centre = CGPoint(x: at.x * size.width, y: (1 - at.y) * size.height)
        let glow = NSGradient(colors: [color(hex, p.dark ? 0.55 : 0.6), color(hex, 0)])!
        glow.draw(fromCenter: centre, radius: 0, toCenter: centre, radius: radius, options: [])
    }

    // Badge — app icon and name in a frosted pill
    let badgeFont = NSFont.systemFont(ofSize: 40, weight: .semibold)
    let badgeText = NSAttributedString(string: "Domark", attributes: [
        .font: badgeFont, .foregroundColor: color(p.ink, 0.9), .kern: 0.5,
    ])
    let iconSize: CGFloat = 64
    let badgeWidth = 28 + iconSize + 18 + badgeText.size().width + 36
    let badge = NSRect(x: (size.width - badgeWidth) / 2, y: size.height - 170, width: badgeWidth, height: 92)
    color(p.dark ? 0xFFFFFF : 0xFFFFFF, p.dark ? 0.10 : 0.55).setFill()
    NSBezierPath(roundedRect: badge, xRadius: 46, yRadius: 46).fill()
    color(p.dark ? 0xFFFFFF : 0x000000, p.dark ? 0.16 : 0.06).setStroke()
    let outline = NSBezierPath(roundedRect: badge.insetBy(dx: 1, dy: 1), xRadius: 45, yRadius: 45)
    outline.lineWidth = 2
    outline.stroke()
    icon?.draw(in: NSRect(x: badge.minX + 28, y: badge.midY - iconSize / 2, width: iconSize, height: iconSize))
    badgeText.draw(at: NSPoint(x: badge.minX + 28 + iconSize + 18, y: badge.midY - badgeText.size().height / 2))

    // Headline, with one phrase in the accent colour
    let center = NSMutableParagraphStyle()
    center.alignment = .center
    let title = NSMutableAttributedString(string: shot.title, attributes: [
        .font: NSFont.systemFont(ofSize: 124, weight: .heavy),
        .foregroundColor: color(p.ink),
        .paragraphStyle: center,
        .kern: -2.5,
    ])
    if let range = shot.title.range(of: shot.accent) {
        title.addAttribute(.foregroundColor, value: color(p.accent), range: NSRange(range, in: shot.title))
    }
    let subtitle = NSAttributedString(string: shot.subtitle, attributes: [
        .font: NSFont.systemFont(ofSize: 50, weight: .medium),
        .foregroundColor: color(p.ink, p.dark ? 0.72 : 0.66),
        .paragraphStyle: center,
    ])
    title.draw(in: NSRect(x: 100, y: size.height - 350, width: size.width - 200, height: 160))
    subtitle.draw(in: NSRect(x: 100, y: size.height - 440, width: size.width - 200, height: 70))

    // Window — large, its bottom running off the edge so it reads as a real screen
    let maxWidth: CGFloat = 2400
    let top = size.height - 520
    let scale = min(maxWidth / windowPixels.width, (top + 160) / windowPixels.height)
    let drawSize = NSSize(width: windowPixels.width * scale, height: windowPixels.height * scale)
    let frame = NSRect(x: (size.width - drawSize.width) / 2, y: top - drawSize.height,
                       width: drawSize.width, height: drawSize.height)

    // Two shadows: a wide soft one for depth, a tight one to seat the window
    for (alpha, blur, offset) in [(p.dark ? 0.6 : 0.22, 140.0, -60.0), (p.dark ? 0.5 : 0.18, 30.0, -8.0)] {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(alpha)
        shadow.shadowBlurRadius = blur
        shadow.shadowOffset = NSSize(width: 0, height: offset)
        shadow.set()
        window.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
    }
    window.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1)

    let png = NSBitmapImageRep(cgImage: cg.makeImage()!).representation(using: .png, properties: [:])!
    let outURL = outDir.appending(path: shot.out)
    try png.write(to: outURL)
    print("▸ \(outURL.path)")
}

for shot in shots { try render(shot) }
