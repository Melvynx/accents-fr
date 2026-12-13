import AppKit

// Shared outline for the application icon and the monochrome menu bar symbol.
func lettering() -> NSBezierPath {
  let p = NSBezierPath()
  func move(_ x: CGFloat, _ y: CGFloat) { p.move(to: NSPoint(x: x,y: y)) }
  func curve(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ x: CGFloat, _ y: CGFloat) {
    p.curve(to: NSPoint(x:x,y:y), controlPoint1: NSPoint(x:a,y:b), controlPoint2: NSPoint(x:c,y:d))
  }
  // The counter follows the stroke of an italic pen.
  move(414, 571)
  curve(590, 553, 720, 495, 720, 405)
  curve(720, 348, 674, 319, 597, 319)
  curve(439, 319, 289, 464, 289, 627)
  curve(289, 724, 346, 776, 441, 776)
  curve(526, 776, 609, 738, 678, 650)
  curve(688, 637, 664, 615, 649, 627)
  curve(595, 672, 550, 693, 498, 693)
  curve(427, 693, 396, 654, 414, 571)
  p.close()
  move(425, 525)
  curve(454, 434, 531, 366, 577, 366)
  curve(600, 366, 611, 378, 608, 401)
  curve(601, 453, 532, 501, 425, 525)
  p.close()
  p.windingRule = .evenOdd
  // An independent acute accent, cut on the same angle as the terminal.
  move(491, 266)
  curve(478, 276, 493, 297, 508, 292)
  curve(553, 277, 633, 246, 665, 229)
  curve(724, 195, 667, 126, 621, 159)
  curve(578, 190, 529, 231, 491, 266)
  p.close()
  return p
}
