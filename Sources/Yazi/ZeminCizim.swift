import CoreGraphics
import Foundation

// Zemin çizimi: yalnızca CoreGraphics. AppKit'e dokunmaz; böylece başsız da ölçülebilir
// (bkz. ZeminView, Zemin.swift). Her tür Docs/tasarim/zemin-onizleme.html'deki
// önizlemenin birebir karşılığıdır; sayılar oradan gelir.

/// Sagitta'nın arkasında akan zemin türleri. Kimlikler UserDefaults'ta saklanır: değiştirme.
enum Zemin: String, CaseIterable {
    case bulut, dalga, ebru, su, ipek, yaprak, murekkep, kum, yildiz, samanyolu, cini, yagmur, atesbocegi, kar, mum, kuzey, derinlik

    var title: String {
        switch self {
        case .bulut: return L("Bulut")
        case .dalga: return L("Kabaran dalga")
        case .ebru: return L("Ebru")
        case .su: return L("Su yüzeyi")
        case .ipek: return L("İpek")
        case .yaprak: return L("Yaprak gölgesi")
        case .murekkep: return L("Mürekkep damlası")
        case .kum: return L("Kum")
        case .yildiz: return L("Gece göğü")
        case .samanyolu: return L("Samanyolu")
        case .cini: return L("Çini")
        case .yagmur: return L("Yağmurlu cam")
        case .atesbocegi: return L("Ateşböcekleri")
        case .kar: return L("Kar")
        case .mum: return L("Mum ışığı")
        case .kuzey: return L("Kuzey ışığı")
        case .derinlik: return L("Derinlik")
        }
    }

    /// Kısa etiket (menüde ve Ayarlar'da).
    var tag: String {
        switch self {
        case .bulut: return L("en sakin")
        case .dalga: return L("yazdıkça kabarır")
        case .ebru: return L("geleneksel")
        case .su: return L("her tuşta")
        case .ipek: return L("ışık oyunu")
        case .yaprak: return L("ağaç altı")
        case .murekkep: return L("yazınca damlar")
        case .kum: return L("rüzgâr izi")
        case .yildiz: return L("koyu temada")
        case .samanyolu: return L("arasıra parlar")
        case .cini: return L("geometrik")
        case .yagmur: return L("pencere")
        case .atesbocegi: return L("yaz gecesi")
        case .kar: return L("kış")
        case .mum: return L("sıcak")
        case .kuzey: return L("üst kenarda")
        case .derinlik: return L("şaşı bakınca")
        }
    }

    var note: String {
        switch self {
        case .bulut: return L("Büyük, yumuşak kenarlı pastel lekeler çok yavaş sürüklenip birbirine karışır. Sabah sisi gibi; yazarken fark edilmez, durunca hissedilir.")
        case .dalga: return L("Sayfanın altında üç katman yumuşak dalga nefes alır. Yazdıkça hafifçe kabarır, durunca yavaşça durulur.")
        case .ebru: return L("Su üstünde kıvrılan boya damarları gibi, çok yavaş akan renk çizgileri. Türk ebru sanatına bir selam.")
        case .su: return L("Her tuşa basışta sayfada neredeyse görünmez bir halka açılıp söner. Ara ara kendiliğinden bir damla düşer.")
        case .ipek: return L("Zemin ince bir kumaş gibi çok hafif dalgalanır; ışık kıvrımların üstünde yavaşça kayar.")
        case .yaprak: return L("Yaprakların arasından süzülen ışık gibi; sayfada hafifçe sallanan, soluk ışık benekleri.")
        case .murekkep: return L("Suya düşmüş hat mürekkebi gibi ara ara açılıp yavaşça dağılan lekeler. Yazdıkça bir damla daha düşer.")
        case .kum: return L("Rüzgârın kumda bıraktığı ince, kıvrımlı çizgiler; çok yavaş kayarak yer değiştirir.")
        case .yildiz: return L("Çok soluk, yavaşça göz kırpan yıldız tozu. En güzel koyu temalarda durur; açıkta kurşun kalem noktaları gibi.")
        case .samanyolu: return L("Sayfayı çapraz kesen sütlü, puslu bir yıldız kuşağı. Kuşak boyunca yıldız tozu yoğunlaşır, arasıra bir yıldız yumuşakça parlayıp söner.")
        case .cini: return L("Sekiz köşeli yıldızlardan oluşan ince bir çini deseni. Üstünden yavaşça bir ışık dalgası geçer.")
        case .yagmur: return L("Pencere camında duran damlalar; arada biri ince bir iz bırakarak aşağı kayar.")
        case .atesbocegi: return L("Sayfada başıboş dolaşan, yavaşça yanıp sönen birkaç küçük ışık.")
        case .kar: return L("Çok yavaş, sallanarak düşen yumuşak kar taneleri. Yakındakiler biraz daha büyük ve bulanık.")
        case .mum: return L("Alt köşeden sayfaya vuran, hafifçe titreyen sıcak bir ışık. Gece yazıları için.")
        case .kuzey: return L("Sayfanın üst kısmında perde perde süzülen soluk adaçayı ve lavanta ışıkları.")
        case .derinlik: return L("Yan yana iki pencerede yavaş süzülen ışıklar. Yarım dakika yazmayınca yazı çekilir, pencereler öne çıkar: gözlerini hafifçe şaşılaştırıp üstteki iki noktayı üçe indirince ortada derinlik belirir. Bir tuşa basınca yazı geri gelir.")
        }
    }
}

/// Zemin çiziminde kullanılan basit renk (0–255, sRGB).
struct RGB: Equatable {
    var r, g, b: Double
    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }
    init(hex v: UInt32) {
        self.init(Double((v >> 16) & 0xFF), Double((v >> 8) & 0xFF), Double(v & 0xFF))
    }
    @inline(__always) func mix(_ o: RGB, _ t: Double) -> RGB {
        RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t)
    }
    func cg(_ a: Double = 1) -> CGColor {
        CGColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: max(0, min(1, a)))
    }
    static let white = RGB(255, 255, 255)
}

/// Zeminin kullandığı tema renkleri.
struct ZeminRenk: Equatable {
    var paper, ink, accent, fresh, card, peach: RGB
    var dark: Bool

    /// Şeftali paletlerde yok: önizlemedeki gibi kâğıda karışmış sıcak bir ton türetilir.
    init(paper: RGB, ink: RGB, accent: RGB, fresh: RGB, card: RGB, dark: Bool) {
        self.paper = paper; self.ink = ink; self.accent = accent; self.fresh = fresh; self.card = card
        self.dark = dark || paper.r < 100
        peach = self.dark ? paper.mix(RGB(230, 170, 150), 0.53) : paper.mix(RGB(224, 160, 130), 0.5)
    }

    /// Önizlemenin açık teması (Adaçayı); başsız ölçüm için.
    static let ornek = ZeminRenk(paper: RGB(hex: 0xEFF0EA), ink: RGB(hex: 0x4A4D4B), accent: RGB(hex: 0x9D8DB8),
                                 fresh: RGB(hex: 0x7FA894), card: RGB(hex: 0xE8E3EF), dark: false)
    static let ornekKoyu = ZeminRenk(paper: RGB(hex: 0x2A2C30), ink: RGB(hex: 0xD9D5CC), accent: RGB(hex: 0xB3A5CC),
                                     fresh: RGB(hex: 0x8FBFA6), card: RGB(hex: 0x35333E), dark: true)
}

@inline(__always) private func rnd() -> Double { Double.random(in: 0..<1) }
@inline(__always) private func frac(_ x: Double) -> Double { x - x.rounded(.down) }
private let tau = 6.283
private let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

/// Bir zeminin durumu ve çizimi. Her kare `render` iki görüntü bırakır: `low` (96 piksel genişliğinde,
/// büyütülünce kendiliğinden yumuşayan "gölgelendirici") ve `high` (parçacıklar, çizgiler).
final class ZeminCizici {
    let tur: Zemin
    init(_ tur: Zemin) { self.tur = tur }

    private(set) var low: CGImage?
    private(set) var high: CGImage?

    /// Yüksek katmanın çözünürlüğü (piksel / nokta). Yumuşak türler çok küçük çizilip büyütülür.
    var scale: CGFloat {
        switch tur {
        case .bulut, .mum: return 0.2
        case .murekkep: return 0.25
        case .dalga, .atesbocegi, .kar: return 0.5
        case .su: return 0.75
        case .yildiz, .samanyolu, .cini, .yagmur, .derinlik: return 1
        case .ebru, .ipek, .yaprak, .kum, .kuzey: return 0
        }
    }

    /// Önizleme kartları ~480×360 noktaydı; mutlak boyutlar (çizgi kalınlığı, yıldız) o ölçüden gelir.
    private let D = 0.55
    /// Nesne boyu için birim: çok büyük pencerede damlalar, ateşböcekleri irileşmesin.
    private func unit(_ w: Double, _ h: Double) -> Double { min(min(w, h), 620) }
    /// Büyük sayfada parçacık sayısı alanla (karekökle) artar.
    private func countScale(_ w: Double, _ h: Double) -> Double { max(1, min(3, (w * h / 172_800).squareRoot())) }

    // MARK: Durum

    private var energy = 0.0
    private var pending = 0
    private struct Halka { var x, y, age: Double }
    private var halkalar: [Halka] = []
    private struct Damla { var x, y, age: Double; var c: Int; var n: Int; var p: Double }
    private var damlalar: [Damla] = []
    private struct Benek { var x, y, r, p: Double }
    private var benekler: [Benek] = []
    private struct Yildiz { var x, y, r, p, f: Double }
    private var yildizlar: [Yildiz] = []
    private struct Toz { var u, d, r, p, f: Double }
    private var toz: [Toz] = []
    private struct Parilti { var i: Int; var age, life: Double }
    private var parilti: [Parilti] = []
    private struct CamDamla { var x, y, r, v: Double; var trail: [CGPoint] }
    private var cam: [CamDamla] = []
    private struct Bocek { var x, y, p, q, f: Double }
    private var bocekler: [Bocek] = []
    private struct Tane { var x, y, z, p: Double }
    private var taneler: [Tane] = []
    private var derin: [Tane] = []
    /// Derinlik: bakış anı (0 = yazı önde, 1 = yazı çekildi, pencereler öne çıktı).
    var odak = 0.0
    private var adet = 0.0

    /// Her tuş vuruşunda: dalga kabarır, su halkası açılır, ara ara mürekkep damlar.
    func nudge() {
        energy = min(1, energy + 0.12)
        if tur == .murekkep, rnd() < 0.25 { pending += 1 }
        if tur == .su, halkalar.count < 60 {
            halkalar.append(Halka(x: 0.2 + rnd() * 0.6, y: 0.45 + rnd() * 0.35, age: 0))
        }
    }

    // MARK: Çizim yardımcıları

    private var hiCtx: CGContext?
    private var lowCtx: CGContext?
    private var skipShade = false
    private var pixelScale: CGFloat?

    private func beginHigh(_ w: Double, _ h: Double) -> CGContext? {
        let s = pixelScale ?? scale
        let pw = max(1, Int((CGFloat(w) * s).rounded())), ph = max(1, Int((CGFloat(h) * s).rounded()))
        if hiCtx?.width != pw || hiCtx?.height != ph {
            hiCtx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        }
        guard let g = hiCtx else { return nil }
        g.saveGState()
        g.clear(CGRect(x: 0, y: 0, width: pw, height: ph))
        // Tuvaldeki gibi: y aşağı doğru, birim nokta.
        g.translateBy(x: 0, y: CGFloat(ph))
        g.scaleBy(x: CGFloat(pw) / CGFloat(w), y: -CGFloat(ph) / CGFloat(h))
        g.interpolationQuality = .medium
        return g
    }

    private func endHigh(_ g: CGContext) {
        g.restoreGState()
        high = g.makeImage()
    }

    /// Düşük çözünürlüklü "gölgelendirici": 96 piksel genişliğinde piksel piksel hesaplanır.
    private func shade(_ w: Double, _ h: Double, _ fn: (Double, Double) -> RGB) {
        if skipShade { return }
        let lw = 96, lh = max(1, Int((96 * h / w).rounded()))
        if lowCtx?.width != lw || lowCtx?.height != lh {
            lowCtx = CGContext(data: nil, width: lw, height: lh, bitsPerComponent: 8, bytesPerRow: lw * 4, space: srgb,
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        }
        guard let ctx = lowCtx, let data = ctx.data else { return }
        let bpr = ctx.bytesPerRow
        let px = data.bindMemory(to: UInt8.self, capacity: bpr * lh)
        @inline(__always) func b8(_ v: Double) -> UInt8 { UInt8(max(0, min(255, v.rounded()))) }
        for y in 0..<lh {
            let v = Double(y) / Double(lh)
            for x in 0..<lw {
                let c = fn(Double(x) / Double(lw), v)
                let i = y * bpr + x * 4
                px[i] = b8(c.r); px[i + 1] = b8(c.g); px[i + 2] = b8(c.b); px[i + 3] = 255
            }
        }
        low = ctx.makeImage()
    }

    /// Dikey degrade arka plan: düşük katmana küçük bir görüntü olarak (büyütülünce pürüzsüz);
    /// böylece yüksek katman yalnızca parçacıkları taşır.
    private var gradKey: [RGB] = []
    private func gradientLow(_ top: RGB, _ bottom: RGB) {
        if gradKey == [top, bottom], low != nil { return }
        gradKey = [top, bottom]
        guard let g = CGContext(data: nil, width: 4, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        // Bağlam y yukarı: üst renk en üst satıra.
        linear(g, 64, 0, top.cg(), bottom.cg())
        low = g.makeImage()
    }

    private func radial(_ g: CGContext, _ x: Double, _ y: Double, _ r: Double,
                        _ stops: [(Double, RGB, Double)], r0: Double = 0) {
        let colors = stops.map { $0.1.cg($0.2) } as CFArray
        let locs = stops.map { CGFloat($0.0) }
        guard r > 0, let gr = CGGradient(colorsSpace: srgb, colors: colors, locations: locs) else { return }
        let c = CGPoint(x: x, y: y)
        g.drawRadialGradient(gr, startCenter: c, startRadius: CGFloat(r0), endCenter: c, endRadius: CGFloat(r), options: [])
    }

    private func linear(_ g: CGContext, _ y0: Double, _ y1: Double, _ c0: CGColor, _ c1: CGColor) {
        guard let gr = CGGradient(colorsSpace: srgb, colors: [c0, c1] as CFArray, locations: [0, 1]) else { return }
        g.drawLinearGradient(gr, start: CGPoint(x: 0, y: y0), end: CGPoint(x: 0, y: y1),
                             options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    /// Yumuşak nokta görüntüleri (kar tanesi, ateşböceği, mürekkep): her karede degrade kurmak yerine
    /// bir kez çizilir, saydamlıkla basılır.
    private var sprites: [String: CGImage] = [:]
    private var spriteRenk: ZeminRenk?

    private func sprite(_ id: String, _ col: RGB, _ stops: [(Double, Double)]) -> CGImage? {
        if let s = sprites[id] { return s }
        let n = 64
        guard let g = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        radial(g, Double(n) / 2, Double(n) / 2, Double(n) / 2, stops.map { ($0.0, col, $0.1) })
        let img = g.makeImage()
        sprites[id] = img
        return img
    }

    @inline(__always) private func stamp(_ g: CGContext, _ img: CGImage?, _ x: Double, _ y: Double, _ r: Double, _ a: Double) {
        guard let img, a > 0.002, r > 0 else { return }
        g.setAlpha(CGFloat(min(1, a)))
        g.draw(img, in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    // MARK: Kare

    /// t: sahne saati (hızla çarpılmış), k: yoğunluk, dt: hızla çarpılmış adım, realDt: gerçek adım.
    /// pixelScale: yüksek katmanın çözünürlüğünü zorla (Ayarlar'daki küçük önizlemeler için).
    func render(size: CGSize, t: Double, k: Double, dt: Double, realDt: Double, c: ZeminRenk,
                pixelScale: CGFloat? = nil, skipShade: Bool = false) {
        let w = max(1, Double(size.width)), h = max(1, Double(size.height))
        self.pixelScale = pixelScale
        self.skipShade = skipShade
        if spriteRenk != c { sprites = [:]; spriteRenk = c }
        let m = countScale(w, h)
        if abs(m - adet) > 0.3 { adet = m; yildizlar = []; toz = []; parilti = []; cam = []; bocekler = []; taneler = []; derin = [] }
        let rect = CGRect(x: 0, y: 0, width: w, height: h)
        let U = unit(w, h)

        switch tur {
        case .bulut:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor(c.paper.cg()); g.fill(rect)
            g.setBlendMode(c.dark ? .screen : .multiply)
            let blobs: [(RGB, Double, Double, Double)] = [(c.accent, 0.18, 0.7, 0), (c.fresh, 0.16, 0.9, 2.1),
                                                          (c.peach, 0.14, 0.6, 4.2), (c.card, 0.3, 0.8, 1.3),
                                                          (c.accent, 0.1, 1.1, 5.4)]
            for (i, b) in blobs.enumerated() {
                let x = w * (0.5 + 0.38 * sin(t * 0.05 * b.2 + b.3)), y = h * (0.5 + 0.34 * cos(t * 0.043 * b.2 + b.3 * 1.7))
                let r = max(w, h) * (0.42 + 0.08 * sin(t * 0.07 + Double(i)))
                let a = min(1, b.1 * k * (c.dark ? 0.55 : 1))
                radial(g, x, y, r, [(0, b.0, a), (1, b.0, 0)])
            }
            g.setBlendMode(.normal)
            endHigh(g)

        case .dalga:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor(c.paper.cg()); g.fill(rect)
            energy *= pow(0.985, realDt * 60)
            let swell = 1 + energy * 1.6
            let layers: [(RGB, Double, Double, Double, Double)] = [(c.accent, 0.10, 0.62, 0.9, 0), (c.fresh, 0.11, 0.72, 1.3, 1.7),
                                                                   (c.card, 0.32, 0.82, 1.8, 3.1)]
            for (col, a, base, f, p) in layers {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: h))
                let amp = h * 0.045 * swell * (0.8 + 0.2 * sin(t * 0.2 + p))
                for i in 0...80 {
                    let x = w * Double(i) / 80, u = x / w
                    let y = h * base - (swell - 1) * h * 0.05 + amp * sin(u * .pi * 2 * f + t * 0.35 + p)
                        + amp * 0.5 * sin(u * .pi * 5 * f - t * 0.22 + p)
                    path.addLine(to: CGPoint(x: x, y: y))
                }
                path.addLine(to: CGPoint(x: w, y: h))
                path.closeSubpath()
                g.saveGState()
                g.addPath(path); g.clip()
                linear(g, h * base - h * 0.1, h, col.cg(a * k * (c.dark ? 1.4 : 1)), col.cg(a * k * 0.4))
                g.restoreGState()
            }
            endHigh(g)

        case .ebru:
            high = nil
            let s = 0.09 * k * (c.dark ? 1.3 : 1)
            shade(w, h) { u, v in
                let wx = u + 0.18 * sin(v * 5.1 + t * 0.09) + 0.07 * sin(v * 11 - t * 0.05)
                let wy = v + 0.12 * sin(u * 4.3 - t * 0.07)
                let band = sin((wx * 7 + wy * 3) * 2.2 + sin(wy * 6 + t * 0.06) * 2.4)
                let band2 = sin((wx * 3 - wy * 8) * 1.7 + t * 0.04)
                var col = c.paper
                col = col.mix(c.accent, pow(max(0, band), 6) * s * 2.6)
                col = col.mix(c.fresh, pow(max(0, -band), 8) * s * 2.2)
                col = col.mix(c.peach, pow(max(0, band2), 10) * s * 1.8)
                return col
            }

        case .su:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor(c.paper.cg()); g.fill(rect)
            if rnd() < dt * 0.25 { halkalar.append(Halka(x: rnd(), y: 0.3 + rnd() * 0.6, age: 0)) }
            halkalar.removeAll { $0.age >= 6 }
            let lw0 = max(0.6, 960.0 / 500 * D)
            for i in halkalar.indices {
                halkalar[i].age += dt
                let r = halkalar[i]
                for j in 0..<3 {
                    let a = r.age - Double(j) * 0.45
                    if a <= 0 { continue }
                    let rad = a * min(w, h) * 0.16
                    let alpha = pow(max(0, 1 - a / 5.5), 2) * 0.22 * k * (c.dark ? 1.3 : 1)
                    g.setStrokeColor((j == 1 ? c.fresh : c.accent).cg(alpha))
                    g.setLineWidth(lw0 * (1.6 - Double(j) * 0.3))
                    g.strokeEllipse(in: CGRect(x: r.x * w - rad, y: r.y * h - rad * 0.55, width: 2 * rad, height: 1.1 * rad))
                }
            }
            endHigh(g)

        case .ipek:
            high = nil
            let s = k * (c.dark ? 0.9 : 1)
            let hi = c.dark ? c.paper.mix(c.ink, 0.16) : RGB.white
            let lo = c.paper.mix(c.accent, 0.35)
            shade(w, h) { u, v in
                let fold = sin(u * 6 + v * 2.2 + t * 0.18 + sin(v * 3 - t * 0.11) * 1.4)
                let fold2 = sin(u * 2.1 - v * 4.4 - t * 0.13)
                let light = fold * 0.7 + fold2 * 0.3
                return light > 0 ? c.paper.mix(hi, light * 0.32 * s) : c.paper.mix(lo, -light * 0.18 * s)
            }

        case .yaprak:
            high = nil
            let s = k * (c.dark ? 0.8 : 1)
            let hi = c.dark ? c.paper.mix(c.peach, 0.5) : RGB(255, 250, 236)
            let shadow = c.paper.mix(c.fresh, 0.45)
            // Rüzgârda sallanan dallar: her benek kendi küçük salınımıyla.
            if benekler.isEmpty {
                benekler = (0..<22).map { _ in Benek(x: rnd(), y: rnd(), r: 0.04 + rnd() * 0.07, p: rnd() * 6.3) }
            }
            let sway = sin(t * 0.23) * 0.025 + sin(t * 0.51) * 0.01
            // Benek başına kare değerleri bir kez hesaplanır.
            let sp = benekler.map { b in
                (b.x + sway * (1 - b.y), b.y + sin(t * 0.3 + b.p) * 0.01,
                 1 / (b.r * b.r * (0.85 + 0.15 * sin(t * 0.4 + b.p))))
            }
            shade(w, h) { u, v in
                var l = 0.0
                for (sx, sy, inv) in sp {
                    let dx = u - sx, dy = (v - sy) * 1.3
                    let d = (dx * dx + dy * dy) * inv
                    if d < 8 { l += exp(-d * 2.2) }
                }
                l = min(1, l)
                return c.paper.mix(shadow, (1 - l) * 0.14 * s).mix(hi, l * 0.28 * s)
            }

        case .murekkep:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor(c.paper.cg()); g.fill(rect)
            if rnd() < dt * 0.12 || damlalar.isEmpty {
                damlalar.append(Damla(x: rnd(), y: 0.25 + rnd() * 0.65, age: 0, c: rnd() < 0.6 ? 0 : 1,
                                      n: 5 + Int(rnd() * 4), p: rnd() * 6.3))
            }
            for _ in 0..<pending {
                damlalar.append(Damla(x: 0.15 + rnd() * 0.7, y: 0.4 + rnd() * 0.45, age: 0, c: 0, n: 6, p: rnd() * 6.3))
            }
            pending = 0
            damlalar.removeAll { $0.age >= 14 }
            g.setBlendMode(c.dark ? .screen : .multiply)
            let stops: [(Double, Double)] = [(0, 1), (0.7, 0.5), (1, 0)]
            let imgs = [sprite("m0", c.accent, stops), sprite("m1", c.fresh, stops)]
            for i in damlalar.indices {
                damlalar[i].age += dt
                let d = damlalar[i]
                let grow = 1 - exp(-d.age * 0.45)
                let R = min(w, h) * (0.06 + 0.3 * grow)
                let fade = max(0, 1 - d.age / 14)
                let a = 0.09 * k * fade * (c.dark ? 0.8 : 1)
                // Kenarı dalgalı bir leke: birkaç kayık daire üst üste.
                for j in 0..<d.n {
                    let jd = Double(j)
                    let ang = d.p + jd * tau / Double(d.n) + sin(d.age * 0.2 + jd) * 0.3
                    let off = R * 0.35 * grow
                    let x = d.x * w + cos(ang) * off, y = d.y * h + sin(ang) * off * 0.8
                    stamp(g, imgs[d.c], x, y, R * (0.7 + 0.2 * sin(jd * 1.7)), a)
                }
            }
            g.setAlpha(1)
            g.setBlendMode(.normal)
            endHigh(g)

        case .kum:
            high = nil
            let s = k * (c.dark ? 1.2 : 1)
            let crest = c.paper.mix(c.peach, 0.9), trough = c.paper.mix(c.ink, 0.25)
            shade(w, h) { u, v in
                let warp = sin(u * 3.1 + t * 0.04) * 1.6 + sin(u * 7.3 - v * 2 + t * 0.03) * 0.5
                let r = sin(v * 46 + warp * 3 + t * 0.12)
                let ridge = pow(max(0, r), 3), valley = pow(max(0, -r), 4)
                let dune = 0.6 + 0.4 * sin(u * 1.4 + v * 2.2 + t * 0.02)
                return c.paper.mix(crest, ridge * 0.1 * s * dune).mix(trough, valley * 0.05 * s * dune)
            }

        case .yildiz:
            guard let g = beginHigh(w, h) else { return }
            let top = c.dark ? c.paper.mix(RGB(20, 22, 40), 0.35) : c.paper
            gradientLow(top, c.paper)
            if yildizlar.isEmpty {
                yildizlar = (0..<Int(140 * m)).map { _ in
                    Yildiz(x: rnd(), y: rnd(), r: pow(rnd(), 3), p: rnd() * 6.3, f: 0.3 + rnd() * 0.9)
                }
            }
            let ink = c.dark ? RGB(236, 232, 248) : c.accent
            g.setFillColor(ink.cg())
            for st in yildizlar {
                let x = frac(st.x + t * 0.002 * st.f) * w, y = st.y * h
                let tw = 0.5 + 0.5 * sin(t * st.f * 0.9 + st.p)
                let a = (c.dark ? 0.55 : 0.28) * k * (0.25 + 0.75 * tw) * (0.4 + st.r * 0.6)
                let rad = max(0.6, 960.0 / 900 * (0.8 + st.r * 2.2)) * D
                g.setAlpha(CGFloat(min(1, a)))
                g.fillEllipse(in: CGRect(x: x - rad, y: y - rad, width: 2 * rad, height: 2 * rad))
            }
            g.setAlpha(1)
            endHigh(g)

        case .samanyolu:
            let s = k * (c.dark ? 1.25 : 1)
            let night = c.dark ? c.paper.mix(RGB(18, 20, 38), 0.4) : c.paper
            let milk = c.dark ? c.paper.mix(RGB(226, 222, 244), 0.55) : c.paper.mix(c.accent, 0.55)
            let warm = c.dark ? c.paper.mix(c.peach, 0.8) : c.paper.mix(c.peach, 0.9)
            let base = c.paper.mix(night, 0.9)
            // Kuşak: çapraz bir eksen, kenarları pus ve toz bulutlarıyla yumuşatılmış.
            shade(w, h) { u, v in
                let d = (v - (0.95 - u * 0.75) - 0.05 * sin(u * 5 + t * 0.02)) / 0.2
                let core = exp(-d * d * 1.6)
                let dust = 0.55 + 0.45 * sin(u * 17 + v * 9 + sin(u * 5 - t * 0.03) * 2) * sin(u * 7 - v * 13 + t * 0.02)
                let lane = exp(-((d + 0.15) * (d + 0.15)) * 18) * 0.55
                let col = base.mix(milk, max(0, core * (0.75 + 0.25 * dust) - lane) * 0.32 * s)
                return col.mix(warm, exp(-d * d * 5) * 0.1 * s)
            }
            guard let g = beginHigh(w, h) else { return }
            if toz.isEmpty {
                toz = (0..<Int(260 * m)).map { _ in
                    let d = (rnd() + rnd() + rnd() - 1.5) * (rnd() < 0.7 ? 1.1 : 3.2)
                    return Toz(u: rnd(), d: d, r: pow(rnd(), 4), p: rnd() * 6.3, f: 0.2 + rnd() * 0.8)
                }
            }
            let ink = c.dark ? RGB(240, 238, 252) : c.ink.mix(c.accent, 0.5)
            let drift = t * 0.0015
            func pos(_ st: Toz) -> (Double, Double) {
                let u = frac(st.u + drift)
                return (u * w, ((0.95 - u * 0.75) + 0.05 * sin(u * 5 + t * 0.02) + st.d * 0.2) * h)
            }
            g.setFillColor(ink.cg())
            for st in toz {
                let (x, y) = pos(st)
                if y < -4 || y > h + 4 { continue }
                let tw = 0.55 + 0.45 * sin(t * st.f + st.p)
                let a = (c.dark ? 0.6 : 0.32) * k * tw * (0.3 + 0.7 * st.r) * exp(-st.d * st.d * 0.25)
                let rad = max(0.5, 960.0 / 1000 * (0.6 + st.r * 2)) * D
                g.setAlpha(CGFloat(min(1, a)))
                g.fillEllipse(in: CGRect(x: x - rad, y: y - rad, width: 2 * rad, height: 2 * rad))
            }
            // Arasıra bir yıldız parlar: yumuşak bir hale ve dört ince ışın.
            if rnd() < dt * 0.3, !toz.isEmpty {
                parilti.append(Parilti(i: Int(rnd() * Double(toz.count)), age: 0, life: 2.4 + rnd() * 1.6))
            }
            parilti.removeAll { $0.age >= $0.life || $0.i >= toz.count }
            let halo = sprite("hale", ink, [(0, 1), (0.25, 0.35), (1, 0)])
            g.setStrokeColor(ink.cg())
            g.setLineWidth(max(0.6, 960.0 / 1400 * D))
            for i in parilti.indices {
                parilti[i].age += dt
                let f = parilti[i]
                let q = pow(sin(.pi * min(1, f.age / f.life)), 2)
                let (x, y) = pos(toz[f.i])
                let R = U * 0.045 * (0.6 + 0.4 * q)
                let a = (c.dark ? 0.7 : 0.45) * k * q
                stamp(g, halo, x, y, R, a)
                let L = R * 1.6
                g.setAlpha(CGFloat(min(1, a * 0.55)))
                g.move(to: CGPoint(x: x - L, y: y)); g.addLine(to: CGPoint(x: x + L, y: y))
                g.move(to: CGPoint(x: x, y: y - L)); g.addLine(to: CGPoint(x: x, y: y + L))
                g.strokePath()
            }
            g.setAlpha(1)
            endHigh(g)

        case .cini:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor(c.paper.cg()); g.fill(rect)
            let S = min(max(w, h) / 7, 120), a0 = (c.dark ? 0.05 : 0.045) * k
            let ang = 0.6, ca = cos(ang), sa = sin(ang)
            let span = w * ca + h * sa
            let phase = ((t * 0.04).truncatingRemainder(dividingBy: 1.6) - 0.3) * span
            g.setLineWidth(max(0.8, 960.0 / 900 * D))
            let waveCol = c.accent.mix(c.fresh, 0.5)
            let r = S * 0.42
            // Her hücrede iki kare üst üste: sekiz köşeli yıldız; ortada küçük bir halka.
            var gy = -1
            while Double(gy) <= h / S + 1 {
                var gx = -1
                while Double(gx) <= w / S + 1 {
                    let cx = Double(gx) * S + (gy % 2 != 0 ? S / 2 : 0), cy = Double(gy) * S
                    let p = cx * ca + cy * sa
                    let z = (p - phase) / (span * 0.12)
                    let wave = exp(-z * z)
                    let a = a0 + wave * 0.22 * k * (c.dark ? 1.1 : 1)
                    g.setStrokeColor((wave > 0.2 ? waveCol : c.accent).cg(a))
                    for rot in [0, Double.pi / 4] {
                        for i in 0..<4 {
                            let q = rot + .pi / 4 + Double(i) * .pi / 2
                            let pt = CGPoint(x: cx + cos(q) * r, y: cy + sin(q) * r)
                            if i == 0 { g.move(to: pt) } else { g.addLine(to: pt) }
                        }
                        g.closePath()
                    }
                    g.addEllipse(in: CGRect(x: cx - r * 0.28, y: cy - r * 0.28, width: r * 0.56, height: r * 0.56))
                    g.strokePath()
                    gx += 1
                }
                gy += 1
            }
            endHigh(g)

        case .yagmur:
            guard let g = beginHigh(w, h) else { return }
            gradientLow(c.paper.mix(c.accent, 0.06 * k), c.paper)
            if cam.isEmpty {
                cam = (0..<Int(70 * m)).map { _ in
                    CamDamla(x: rnd() * w, y: rnd() * h, r: U * (0.004 + pow(rnd(), 2) * 0.014), v: 0, trail: [])
                }
            }
            let hi = c.dark ? c.paper.mix(c.ink, 0.5) : RGB.white
            let sh = c.paper.mix(c.ink, c.dark ? 0.05 : 0.22)
            let shTrail = sh.cg(0.1 * k), shDrop = sh.cg(0.22 * k), hiCol = hi.cg(0.5 * k)
            let wiggle = min(2, dt * 60)
            for i in cam.indices {
                var d = cam[i]
                if d.v == 0, d.r > U * 0.011, rnd() < dt * 0.05 { d.v = U * (0.05 + rnd() * 0.08) }
                if d.v > 0 {
                    d.trail.append(CGPoint(x: d.x, y: d.y))
                    if d.trail.count > 40 { d.trail.removeFirst() }
                    d.y += d.v * dt
                    d.x += sin(d.y * 0.05) * 0.2 * wiggle
                    d.v *= (1 - dt * 0.15)
                    if d.v < U * 0.01 { d.v = 0 }
                    if d.y > h + d.r { d.y = -d.r; d.x = rnd() * w; d.trail = []; d.v = 0 }
                }
                if d.trail.count > 1 {
                    g.setStrokeColor(shTrail); g.setLineWidth(d.r * 0.5)
                    g.addLines(between: d.trail); g.strokePath()
                }
                g.setFillColor(shDrop)
                g.fillEllipse(in: CGRect(x: d.x - d.r, y: d.y + d.r * 0.15 - d.r * 1.1, width: 2 * d.r, height: 2.2 * d.r))
                g.setFillColor(hiCol)
                let hr = d.r * 0.3
                g.fillEllipse(in: CGRect(x: d.x - d.r * 0.3 - hr, y: d.y - d.r * 0.35 - hr, width: 2 * hr, height: 2 * hr))
                cam[i] = d
            }
            endHigh(g)

        case .atesbocegi:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor((c.dark ? c.paper.mix(RGB(16, 24, 22), 0.3) : c.paper).cg()); g.fill(rect)
            if bocekler.isEmpty {
                bocekler = (0..<Int(16 * min(1.5, m))).map { _ in
                    Bocek(x: rnd(), y: 0.2 + rnd() * 0.8, p: rnd() * 6.3, q: rnd() * 6.3, f: 0.5 + rnd())
                }
            }
            let glow = c.dark ? RGB(214, 236, 170) : c.fresh.mix(c.peach, 0.3)
            let img = sprite("isik", glow, [(0, 1), (0.15, 0.45), (1, 0)])
            g.setBlendMode(c.dark ? .screen : .multiply)
            for i in bocekler.indices {
                var f = bocekler[i]
                f.x += sin(t * 0.3 * f.f + f.p) * dt * 0.015
                f.y += cos(t * 0.23 * f.f + f.q) * dt * 0.012
                f.x = frac(f.x + 1); f.y = min(1, max(0.1, f.y))
                bocekler[i] = f
                let blink = pow(max(0, sin(t * 0.8 * f.f + f.p)), 3)
                stamp(g, img, f.x * w, f.y * h, U * 0.06, (c.dark ? 0.55 : 0.3) * k * blink)
            }
            g.setAlpha(1)
            g.setBlendMode(.normal)
            endHigh(g)

        case .kar:
            guard let g = beginHigh(w, h) else { return }
            gradientLow(c.paper.mix(c.accent, 0.05), c.paper)
            if taneler.isEmpty {
                taneler = (0..<Int(110 * m)).map { _ in Tane(x: rnd(), y: rnd(), z: pow(rnd(), 2), p: rnd() * 6.3) }
            }
            let snow = c.dark ? RGB(236, 238, 246) : c.ink.mix(c.accent, 0.6)
            let img = sprite("kar", snow, [(0, 1), (0.5, 0.5), (1, 0)])
            for i in taneler.indices {
                var f = taneler[i]
                f.y += dt * (0.012 + f.z * 0.04)
                if f.y > 1.03 { f.y = -0.03; f.x = rnd() }
                taneler[i] = f
                let x = (f.x + sin(t * 0.4 + f.p) * 0.01 * (1 + f.z * 2)) * w, y = f.y * h
                let R = U * (0.002 + f.z * 0.009)
                stamp(g, img, x, y, R * 2, (c.dark ? 0.55 : 0.22) * k * (0.4 + 0.6 * f.z))
            }
            g.setAlpha(1)
            endHigh(g)

        case .mum:
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor((c.dark ? c.paper.mix(RGB(12, 10, 10), 0.25) : c.paper).cg()); g.fill(rect)
            let flick = 0.82 + 0.1 * sin(t * 2.1) + 0.05 * sin(t * 5.3 + 1) + 0.03 * sin(t * 11.7)
            let x = w * (0.1 + 0.006 * sin(t * 1.7)), y = h * 1.02, R = max(w, h) * 0.95 * flick
            let warm = c.dark ? RGB(240, 176, 112) : RGB(236, 170, 120)
            let a = (c.dark ? 0.26 : 0.2) * k * flick
            g.setBlendMode(c.dark ? .screen : .multiply)
            radial(g, x, y, R, [(0, warm, a), (0.35, warm, a * 0.45), (1, warm, 0)])
            g.setBlendMode(.normal)
            // Uzak köşe hafifçe kararan bir vinyet.
            radial(g, x, y, hypot(w, h), [(0, c.paper, 0), (1, c.paper.mix(c.ink, 0.5), 0.06 * k)], r0: R * 0.3)
            endHigh(g)

        case .derinlik:
            // Şaşı bakış (cross-eye) çifti: soldaki pencere sağ göz, sağdaki sol göz için. Yakın parçacık
            // iki pencerede birbirinden uzaklaşır (sağda sağa, solda sola kayar): gözler daha çok
            // kesişir, parçacık öne çıkar. Metin düz kalır; derinlik yalnızca arkada.
            guard let g = beginHigh(w, h) else { return }
            g.setFillColor(c.paper.cg()); g.fill(rect)
            // Yazarken ortada iki küçük pencere; bakış anında (odak) bütün alanı iki yarıya böler.
            let e = odak * odak * (3 - 2 * odak)   // yumuşak geçiş
            let Ps = max(80, min(w * 0.44, h * 0.72, 300))
            let margin = 28.0, topBand = 64.0, bottomBand = 44.0
            let gapS = Ps * 0.1, gapF = 24.0
            let gap = gapS + (gapF - gapS) * e
            let PWf = max(80, (w - 2 * margin - gapF) / 2), PHf = max(80, h - topBand - bottomBand)
            let PW = Ps + (PWf - Ps) * e, PH = Ps + (PHf - Ps) * e
            let topS = h * 0.5 - Ps / 2
            let top = topS + (topBand - topS) * e
            let xs = [w / 2 - gap / 2 - PW, w / 2 + gap / 2]
            let tint = c.paper.mix(c.card, c.dark ? 0.5 : 0.6)
            // Yazarken soluk; bakış anında tam görünür.
            let kk = k + (1 - k) * odak
            let minSide = min(PW, PH)
            for x0 in xs {
                let r = CGRect(x: x0, y: top, width: PW, height: PH)
                g.setFillColor(tint.cg(0.85 * min(1, kk + 0.2)))
                g.addPath(CGPath(roundedRect: r, cornerWidth: 18, cornerHeight: 18, transform: nil)); g.fillPath()
                // Hizalama noktası: iki nokta üçe inince bakış oturmuştur.
                let nr = 3.5 + 2.5 * odak
                g.setFillColor(c.accent.cg(0.45 + 0.5 * odak))
                g.fillEllipse(in: CGRect(x: x0 + PW / 2 - nr, y: top - 22 - nr, width: 2 * nr, height: 2 * nr))
            }
            if derin.isEmpty {
                derin = (0..<Int(80 * min(1.6, m))).map { _ in Tane(x: rnd(), y: rnd(), z: rnd(), p: rnd() * 6.3) }
            }
            for i in derin.indices {
                var f = derin[i]
                f.y -= dt * (0.004 + f.z * 0.01)
                f.x += sin(t * 0.17 + f.p) * dt * 0.004
                if f.y < -0.05 { f.y = 1.05; f.x = rnd() }
                f.x = frac(f.x + 1)
                derin[i] = f
            }
            let order = derin.sorted { $0.z < $1.z }   // uzaktan yakına
            let imgA = sprite("derinA", c.accent, [(0, 1), (0.5, 0.85), (0.72, 0.25), (1, 0)])
            let imgF = sprite("derinF", c.fresh, [(0, 1), (0.5, 0.85), (0.72, 0.25), (1, 0)])
            let maxOff = min(minSide * 0.075, 34)
            let boy = min(minSide, 420)
            for (side, x0) in xs.enumerated() {
                let sign: Double = side == 0 ? -1 : 1
                g.saveGState()
                g.clip(to: CGRect(x: x0, y: top, width: PW, height: PH))
                for f in order {
                    let off = (f.z - 0.4) * maxOff * sign / 2
                    let x = x0 + PW * (0.04 + f.x * 0.92) + off
                    let y = top + PH * f.y
                    let R = boy * (0.012 + f.z * 0.03)
                    let a = (0.25 + 0.55 * f.z) * kk * (c.dark ? 1 : 0.85)
                    stamp(g, f.p > 3.15 ? imgA : imgF, x, y, R, a)
                }
                g.restoreGState()
            }
            g.setAlpha(1)
            endHigh(g)

        case .kuzey:
            high = nil
            let s = k * (c.dark ? 1.3 : 1)
            shade(w, h) { u, v in
                let center = 0.2 + 0.07 * sin(u * 3.2 + t * 0.09) + 0.04 * sin(u * 7.5 - t * 0.13)
                let band = exp(-((v - center) * (v - center)) / 0.012)
                let tail = v > center ? exp(-(v - center) * 5) : 0
                let curtain = 0.55 + 0.45 * sin(u * 22 + sin(u * 3 + t * 0.1) * 3 + t * 0.17)
                let glow = min(1, (band * 0.9 + tail * 0.35) * curtain)
                let hue = 0.5 + 0.5 * sin(u * 2.4 + t * 0.05)
                return c.paper.mix(c.fresh.mix(c.accent, hue), glow * 0.22 * s)
            }
        }
    }

    // MARK: Tek kare (Ayarlar önizlemesi, ölçüm)

    /// İki katmanı tek görüntüde birleştirir. `page`: zeminin çizildiği sayfa boyu (nokta),
    /// `pixels`: çıkış görüntüsünün boyu.
    func composite(page: CGSize, pixels: CGSize) -> CGImage? {
        let pw = max(1, Int(pixels.width)), ph = max(1, Int(pixels.height))
        guard let g = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: srgb,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        g.interpolationQuality = .high
        let r = CGRect(x: 0, y: 0, width: pw, height: ph)
        if let low { g.draw(low, in: r) }
        if let high { g.draw(high, in: r) }
        return g.makeImage()
    }

    /// Ayarlar'daki küçük önizleme: birkaç saniye ileri sarılmış tek kare.
    static func onizleme(_ tur: Zemin, renk: ZeminRenk, k: Double, pixels: CGSize) -> CGImage? {
        let z = ZeminCizici(tur)
        // Önizleme kartları gibi ~480 nokta genişliğinde bir sayfa; küçültülüp gösterilir.
        let page = CGSize(width: 480, height: 480 * pixels.height / max(1, pixels.width))
        let s = pixels.width / page.width
        var t = 20.0
        for _ in 0..<24 {
            z.render(size: page, t: t, k: k, dt: 0.12, realDt: 0.12, c: renk, pixelScale: s, skipShade: true)
            t += 0.12
        }
        z.render(size: page, t: t, k: k, dt: 0, realDt: 0, c: renk, pixelScale: s)
        return z.composite(page: page, pixels: pixels)
    }
}
