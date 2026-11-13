import AppKit

/// Mola kartı: içinden Sagitta okunun yükseldiği bir otostereogram. Görünüm → Mola: Derinlik Kartı.
/// Kısa bir göz molası için; uzun bakmak yorar, bu yüzden kart kendiliğinden açılmaz.
final class MolaKarti: NSObject {
    static let shared = MolaKarti()

    private var pencere: PastelPencere?
    private let gorsel = NSImageView()
    private let bakis = NSSegmentedControl()
    private var seed: UInt64 = UInt64.random(in: 1...UInt64.max / 2)
    private static let sasiKey = "molaSasi"
    private static let boyut = NSSize(width: 640, height: 400)
    /// Desen genişliği (nokta): paralel bakışta göz aralığından küçük olmalı.
    private static let period: CGFloat = 84

    func goster() {
        if pencere == nil { kur() }
        ciz()
        pencere?.belir()
    }

    private func kur() {
        let w = PastelPencere(boyut: NSSize(width: 700, height: 600), baslik: L("Mola · Derinlik"))
        let t = Pastel.etiket(L("Mola"), font: Pastel.font(24), width: 640)
        let m = Pastel.etiket(L("Gözlerini resmin arkasında uzak bir noktaya bırak (paralel) ya da hafifçe şaşılaştır. Üstteki iki nokta üç olunca beklemeye devam et: Sagitta'nın oku desenin içinden yükselir. Bir iki dakika yeter; göz yorulursa bırak."),
                              font: Pastel.font(14), color: Theme.faint, width: 640)
        // Hizalama noktaları, desen aralığı kadar uzakta.
        let noktalar = NoktaCifti(aralik: Self.period)
        noktalar.translatesAutoresizingMaskIntoConstraints = false
        noktalar.widthAnchor.constraint(equalToConstant: Self.boyut.width).isActive = true
        noktalar.heightAnchor.constraint(equalToConstant: 12).isActive = true
        gorsel.imageScaling = .scaleAxesIndependently
        gorsel.translatesAutoresizingMaskIntoConstraints = false
        gorsel.wantsLayer = true
        gorsel.layer?.cornerRadius = 10
        gorsel.layer?.masksToBounds = true
        gorsel.widthAnchor.constraint(equalToConstant: Self.boyut.width).isActive = true
        gorsel.heightAnchor.constraint(equalToConstant: Self.boyut.height).isActive = true
        bakis.segmentCount = 2
        bakis.setLabel(L("Paralel bakış"), forSegment: 0)
        bakis.setLabel(L("Şaşı bakış"), forSegment: 1)
        bakis.selectedSegment = UserDefaults.standard.bool(forKey: Self.sasiKey) ? 1 : 0
        bakis.target = self
        bakis.action = #selector(bakisDegisti)
        let yeni = PastelDugme(L("Yeni desen"), tur: .ikincil) { [weak self] in
            self?.seed = UInt64.random(in: 1...UInt64.max / 2); self?.ciz()
        }
        let kapat = PastelDugme(L("Kapat"), tur: .sessiz) { [weak self] in self?.pencere?.close() }
        let alt = Pastel.sira([bakis, yeni, kapat], spacing: 12)
        let y = Pastel.yigin([t, m, noktalar, gorsel, alt], spacing: 12, alignment: .centerX)
        y.setCustomSpacing(18, after: m)
        y.setCustomSpacing(16, after: gorsel)
        let kap = NSView()
        kap.addSubview(y)
        NSLayoutConstraint.activate([
            y.centerXAnchor.constraint(equalTo: kap.centerXAnchor),
            y.topAnchor.constraint(equalTo: kap.topAnchor, constant: 34),
        ])
        w.contentView = kap
        pencere = w
    }

    @objc private func bakisDegisti() {
        UserDefaults.standard.set(bakis.selectedSegment == 1, forKey: Self.sasiKey)
        ciz()
    }

    private func ciz() {
        guard let w = pencere, let v = w.contentView else { return }
        let s = w.backingScaleFactor
        let px = Int(Self.boyut.width * s), py = Int(Self.boyut.height * s)
        let renk = ZeminRenk.current(in: v)
        let sasi = bakis.selectedSegment == 1
        guard let img = Otostereogram.uret(w: px, h: py, period: Int(Self.period * s), sasi: sasi,
                                           renk: renk, seed: seed) else { return }
        gorsel.image = NSImage(cgImage: img, size: Self.boyut)
    }
}

/// Desen aralığı kadar ayrık iki küçük lavanta nokta: üç görününce bakış oturmuştur.
private final class NoktaCifti: NSView {
    let aralik: CGFloat
    init(aralik: CGFloat) { self.aralik = aralik; super.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ dirtyRect: NSRect) {
        Theme.lavender.setFill()
        for dx in [-aralik / 2, aralik / 2] {
            NSBezierPath(ovalIn: NSRect(x: bounds.midX + dx - 4, y: bounds.midY - 4, width: 8, height: 8)).fill()
        }
    }
}
