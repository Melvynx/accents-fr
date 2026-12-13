// Draw the same beveled key and italic letter at every icon size. No installed fonts required.
// Build together with Sources/Lettering.swift, then pass an output .iconset directory.
import AppKit

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
  NSColor(srgbRed: CGFloat(hex >> 16)/255, green: CGFloat(hex >> 8 & 255)/255,
          blue: CGFloat(hex & 255)/255, alpha: alpha)
}

func tile(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ radius: CGFloat) -> NSBezierPath {
  NSBezierPath(roundedRect: NSRect(x: x, y: y, width: size, height: size), xRadius: radius, yRadius: radius)
}

func gradient(_ path: NSBezierPath, _ colors: [Int], _ angle: CGFloat = 90) {
  NSGradient(colors: colors.map { color($0) })!.draw(in: path, angle: angle)
}

func stroke(_ path: NSBezierPath, _ hex: Int, _ opacity: CGFloat, _ width: CGFloat) {
  color(hex, opacity).setStroke()
  path.lineWidth = width
  path.stroke()
}

func draw(_ pixels: Int) -> Data {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  let context = NSGraphicsContext(bitmapImageRep: rep)!
  NSGraphicsContext.current = context
  let cg = context.cgContext
  let scale = CGFloat(pixels)/1024
  cg.translateBy(x: 0, y: CGFloat(pixels))
  cg.scaleBy(x: scale, y: -scale)
  let base = tile(100, 100, 824, 186)
  cg.saveGState()
  cg.setShadow(offset: CGSize(width: 0,height: -14*scale), blur: 24*scale, color: color(0x62200b, 0.28).cgColor)
  color(0xaf260d).setFill()
  base.fill()
  cg.restoreGState()
  gradient(base, [0xffae6c,0xf44618,0xcf2c0b,0x9a1e05])
  stroke(base,0x8d2109,0.28,3)
  let bevel = NSBezierPath(roundedRect: NSRect(x:108,y:102,width:808,height:793), xRadius:180,yRadius:180)
  gradient(bevel,[0xffc087,0xff7d43,0xd4320b,0xfd581e])
  let face = tile(121, 111, 782, 172)
  gradient(face,[0xff7e45,0xff5429,0xee3e19,0xd8300c],69)
  stroke(face,0xffdbaf,0.46,4)
  let letter = lettering()
  cg.saveGState()
  cg.translateBy(x: 0,y: 21)
  if pixels <= 32 {
    cg.translateBy(x: 512,y: 460)
    cg.scaleBy(x: 1.10,y: 1.10)
    cg.translateBy(x: -512,y: -460)
  }
  cg.saveGState()
  cg.setShadow(offset: CGSize(width: 0,height: -11*scale), blur: 13*scale, color: color(0x822100,0.45).cgColor)
  cg.translateBy(x: 0,y: 8)
  color(0xf2c2a3).setFill()
  letter.fill()
  cg.restoreGState()
  gradient(letter,[0xffffff,0xfff4df])
  cg.restoreGState()
  NSGraphicsContext.restoreGraphicsState()
  return rep.representation(using: .png, properties: [:])!
}

@main
enum MakeIcon {
  static func main() throws {
    let out = URL(fileURLWithPath: CommandLine.arguments[1])
    try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    for base in [16,32,128,256,512] {
      for factor in [1,2] {
        let suffix = factor == 2 ? "@2x" : ""
        try draw(base * factor).write(to: out.appendingPathComponent("icon_\(base)x\(base)\(suffix).png"))
      }
    }
  }
}
