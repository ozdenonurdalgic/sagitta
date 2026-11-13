import AppKit
// Sagitta simgesi: adaçayı-kâğıt zemin, sağa-yukarı uçan ince bir ok (entropinin oku).
// Ucu lavanta bir kalem ucu; arkasında akışın soluk izleri.
// Üret: swiftc Resources/icon.swift -o /tmp/icon && /tmp/icon icon.png  (sonra iconutil ile .icns)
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

  let d = CGVector(dx: 1 / sqrt(2), dy: 1 / sqrt(2))       // yön: sağa-yukarı
  let nrm = CGVector(dx: -d.dy, dy: d.dx)                    // dik
  func p(_ t: CGFloat, _ s: CGFloat = 0) -> NSPoint {        // eksen üzerinde t, dik s
    NSPoint(x: 512 + d.dx * (t + 50) + nrm.dx * s, y: 512 + d.dy * (t + 50) + nrm.dy * s)
  }
  // Akışın izleri: kuyruğun arkasında giderek sönen noktalar.
  for (i, t) in [CGFloat(-300), -345, -382, -412].enumerated() {
    let r: CGFloat = 13 - CGFloat(i) * 2.5
    let c = p(t)
    hex(0x9DB5A0, 0.75 - CGFloat(i) * 0.17).setFill()
    NSBezierPath(ovalIn: NSRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)).fill()
  }
  // Tüyler (adaçayı).
  hex(0x8FAE93).setStroke()
  for side in [CGFloat(1), -1] {
    for k in [CGFloat(0), 46] {
      let f = NSBezierPath()
      f.move(to: p(-250 + k)); f.line(to: p(-305 + k, side * 62))
      f.lineWidth = 18; f.lineCapStyle = .round; f.stroke()
    }
  }
  // Gövde (grafit).
  let shaft = NSBezierPath()
  shaft.move(to: p(-262)); shaft.line(to: p(170))
  shaft.lineWidth = 24; shaft.lineCapStyle = .round
  hex(0x4A4D4B).setStroke(); shaft.stroke()
  // Uç: lavanta kalem ucu (yarığı ve deliğiyle).
  let nib = NSBezierPath()
  nib.move(to: p(300))
  nib.curve(to: p(150, 78), controlPoint1: p(250, 26), controlPoint2: p(190, 70))
  nib.line(to: p(150, -78))
  nib.curve(to: p(300), controlPoint1: p(190, -70), controlPoint2: p(250, -26))
  nib.close()
  hex(0x9D8DB8).setFill(); nib.fill()
  let slit = NSBezierPath(); slit.move(to: p(292)); slit.line(to: p(205))
  slit.lineWidth = 7; slit.lineCapStyle = .round
  hex(0xF3F1F6).setStroke(); slit.stroke()
  let hole = p(196); hex(0xF3F1F6).setFill()
  NSBezierPath(ovalIn: NSRect(x: hole.x - 13, y: hole.y - 13, width: 26, height: 26)).fill()
  return true
}
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
