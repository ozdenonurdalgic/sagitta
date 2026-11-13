import CoreGraphics
import Foundation

/// Tek görüntülü stereogram ("Magic Eye"): pastel bir desen, bir derinlik haritasına göre satır satır
/// kaydırılır; paralel ya da şaşı bakınca içinden Sagitta'nın oku yükselir. Yalnızca CoreGraphics
/// (başsız denenebilir). Yerel, token harcamaz; desen yalnızca istenince yeniden üretilir.
enum Otostereogram {
    /// Derinlik haritası: Sagitta oku (simgedeki gibi sağa-yukarı), kenarları yumuşak. 0 = zemin, 1 = en yakın.
    static func okHaritasi(w: Int, h: Int) -> [Float] {
        let gray = CGColorSpaceCreateDeviceGray()
        guard let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                space: gray, bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        g.setFillColor(gray: 0, alpha: 1); g.fill(CGRect(x: 0, y: 0, width: w, height: h))
        let W = Double(w), H = Double(h), S = min(W, H)
        let d = (1 / 2.0.squareRoot(), 1 / 2.0.squareRoot()), n = (-d.1, d.0)
        // Bağlamda y yukarı: ok sağa-yukarı uçar.
        func p(_ t: Double, _ s: Double = 0) -> CGPoint {
            CGPoint(x: W / 2 + (d.0 * t + n.0 * s) * S, y: H / 2 + (d.1 * t + n.1 * s) * S)
        }
        // Gövde: arkadan öne doğru yükselir (kuyruk zemine yakın, uç en önde).
        let adim = 24
        for i in 0..<adim {
            let a = Double(i) / Double(adim), b = Double(i + 1) / Double(adim)
            g.setStrokeColor(gray: CGFloat(0.45 + 0.4 * a), alpha: 1)
            g.setLineWidth(CGFloat(S * 0.045)); g.setLineCap(.round)
            g.move(to: p(-0.36 + 0.5 * a)); g.addLine(to: p(-0.36 + 0.5 * b)); g.strokePath()
        }
        // Uç: kalem ucu biçimi, en yakın.
        g.setFillColor(gray: 1, alpha: 1)
        g.move(to: p(0.33))
        g.addCurve(to: p(0.12, 0.11), control1: p(0.27, 0.035), control2: p(0.17, 0.1))
        g.addLine(to: p(0.12, -0.11))
        g.addCurve(to: p(0.33), control1: p(0.17, -0.1), control2: p(0.27, -0.035))
        g.closePath(); g.fillPath()
        // Tüyler: biraz geride.
        g.setStrokeColor(gray: 0.5, alpha: 1); g.setLineWidth(CGFloat(S * 0.03))
        for side in [1.0, -1.0] {
            for k in [0.0, 0.07] {
                g.move(to: p(-0.33 + k)); g.addLine(to: p(-0.41 + k, side * 0.09)); g.strokePath()
            }
        }
        guard let sharp = g.makeImage() else { return [] }
        // Yumuşatma: küçültüp büyüterek (keskin basamaklar gözü yorar).
        let sw = max(8, w / 10), sh = max(8, h / 10)
        guard let small = CGContext(data: nil, width: sw, height: sh, bitsPerComponent: 8, bytesPerRow: sw,
                                    space: gray, bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        small.interpolationQuality = .high
        small.draw(sharp, in: CGRect(x: 0, y: 0, width: sw, height: sh))
        guard let smallImg = small.makeImage() else { return [] }
        g.interpolationQuality = .high
        g.draw(smallImg, in: CGRect(x: 0, y: 0, width: w, height: h))
        // Yumuşak hâl ile keskinin karışımı: biçim belli, kenar yumuşak.
        guard let soft = g.data else { return [] }
        let sp = soft.bindMemory(to: UInt8.self, capacity: w * h)
        var sharpBytes = [UInt8](repeating: 0, count: w * h)
        if let c2 = CGContext(data: &sharpBytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                              space: gray, bitmapInfo: CGImageAlphaInfo.none.rawValue) {
            c2.draw(sharp, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        var out = [Float](repeating: 0, count: w * h)
        // CG verisi üst satırdan başlar; çıktı da üstten alta.
        for i in 0..<(w * h) {
            out[i] = (Float(sp[i]) * 0.55 + Float(sharpBytes[i]) * 0.45) / 255
        }
        return out
    }

    /// Stereogramı üretir. `period`: desen genişliği (piksel); `sasi`: şaşı bakış için (derinlik ters işler).
    static func uret(w: Int, h: Int, period: Int, sasi: Bool, renk: ZeminRenk, seed: UInt64) -> CGImage? {
        let depth = okHaritasi(w: w, h: h)
        guard depth.count == w * h, period > 8 else { return nil }
        var rng = SplitMix(seed)
        // Pastel palet: temanın renkleri kâğıtla farklı oranlarda karışmış.
        let bases = [renk.accent, renk.fresh, renk.peach, renk.accent.mix(renk.fresh, 0.5)]
        var palette: [RGB] = []
        for b in bases {
            for t in [0.35, 0.6, 0.9] { palette.append(renk.paper.mix(b, t)) }
        }
        palette.append(renk.paper)
        palette.append(renk.paper.mix(renk.ink, 0.35))
        // Desen döşemesi: 2×2 piksellik pastel benekler.
        let tile = (0..<(period * h)).map { _ in UInt8(rng.next() % UInt64(palette.count)) }
        func tileIndex(_ x: Int, _ y: Int) -> Int { (y / 2 * 2) * period + (x / 2 * 2) % period }
        let maxShift = Double(period) * 0.17
        var px = [UInt8](repeating: 255, count: w * h * 4)
        var row = [UInt8](repeating: 0, count: w)
        for y in 0..<h {
            for x in 0..<w {
                let z = Double(depth[y * w + x])
                let shift = Int((z * maxShift).rounded())
                let sep = sasi ? period + shift : period - shift
                row[x] = x >= sep ? row[x - sep] : tile[tileIndex(x, y)]
            }
            for x in 0..<w {
                let c = palette[Int(row[x])]
                let i = (y * w + x) * 4
                px[i] = UInt8(c.r); px[i + 1] = UInt8(c.g); px[i + 2] = UInt8(c.b); px[i + 3] = 255
            }
        }
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let prov = CGDataProvider(data: Data(px) as CFData) else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: cs,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                       provider: prov, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    /// Küçük, tekrarlanabilir rastgele sayı üreteci.
    struct SplitMix {
        var s: UInt64
        init(_ seed: UInt64) { s = seed }
        mutating func next() -> UInt64 {
            s &+= 0x9E3779B97F4A7C15
            var z = s
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }
}
