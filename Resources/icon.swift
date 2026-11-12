import AppKit
func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat((v>>16)&255)/255, green: CGFloat((v>>8)&255)/255, blue: CGFloat(v&255)/255, alpha: a) }
let N: CGFloat = 1024
let img = NSImage(size: NSSize(width: N, height: N), flipped: false) { _ in
  let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
  let path = NSBezierPath(roundedRect: rect, xRadius: 186, yRadius: 186)
  NSGraphicsContext.saveGraphicsState()
  let sh = NSShadow(); sh.shadowColor = hex(0x3A4038, 0.18); sh.shadowBlurRadius = 28; sh.shadowOffset = NSSize(width: 0, height: -10); sh.set()
  hex(0xEFF0EA).setFill(); path.fill()
  NSGraphicsContext.restoreGraphicsState()
  NSGradient(colors: [hex(0xF5F6F1), hex(0xE3E7DD)])!.draw(in: path, angle: -90)
  hex(0xFFFFFF, 0.5).setStroke(); path.lineWidth = 2; path.stroke()
  // y
  let font = NSFont(name: "IowanOldStyle-Italic", size: 560)!
  let s = NSAttributedString(string: "y", attributes: [.font: font, .foregroundColor: hex(0x4A4D4B)])
  let sz = s.size()
  let x = (N - sz.width - 48) / 2, y = (N - sz.height) / 2 + 40
  s.draw(at: NSPoint(x: x, y: y))
  // lavanta imleç
  let caret = NSBezierPath(roundedRect: NSRect(x: x + sz.width + 22, y: y + 150, width: 26, height: 330), xRadius: 13, yRadius: 13)
  hex(0x9D8DB8).setFill(); caret.fill()
  return true
}
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
