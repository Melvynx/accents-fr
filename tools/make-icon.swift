// Draws the Accents FR icon (Vercel style: black tile, hairline border, Geist "é")
// into an .iconset folder. Usage: swift make-icon.swift <output.iconset>

import AppKit

let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func font(_ name: String, _ size: CGFloat) -> NSFont {
  NSFont(name: name, size: size) ?? .systemFont(ofSize: size, weight: .regular)
}

func draw(_ px: Int) -> Data {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let s = CGFloat(px) / 1024

  // Tile on the macOS icon grid: 824pt square, 100pt margin
  let tile = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
  let path = NSBezierPath(roundedRect: tile, xRadius: 185 * s, yRadius: 185 * s)
  NSColor.black.setFill()
  path.fill()
  NSColor(white: 0.149, alpha: 1).setStroke() // #262626 hairline
  path.lineWidth = max(1, 6 * s)
  path.stroke()

  let center = NSMutableParagraphStyle()
  center.alignment = .center

  let letter = NSAttributedString(string: "é", attributes: [
    .font: font("Geist-Regular", 560 * s),
    .foregroundColor: NSColor(white: 0.929, alpha: 1), // #ededed
    .kern: -0.055 * 560 * s,
    .paragraphStyle: center,
  ])
  let size = letter.size()
  letter.draw(in: NSRect(x: tile.minX, y: tile.midY - size.height / 2 + 40 * s, width: tile.width, height: size.height))

  let label = NSAttributedString(string: "FR", attributes: [
    .font: font("GeistMono-Medium", 76 * s),
    .foregroundColor: NSColor(white: 0.4, alpha: 1), // #666
    .kern: 12 * s,
    .paragraphStyle: center,
  ])
  label.draw(in: NSRect(x: tile.minX, y: tile.minY + 95 * s, width: tile.width, height: 100 * s))

  NSGraphicsContext.restoreGraphicsState()
  return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
  try! draw(base).write(to: URL(fileURLWithPath: "\(out)/icon_\(base)x\(base).png"))
  try! draw(base * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(base)x\(base)@2x.png"))
}
