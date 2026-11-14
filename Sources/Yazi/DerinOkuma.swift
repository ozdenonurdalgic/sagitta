import AppKit
import CoreText
import QuartzCore

// Derin okuma (fn 3): yazının son paragrafları yan yana iki kopya olarak, editörün yerinde.
// Gözler hafifçe şaşılaştırılıp üstteki iki nokta üçe indirilince metin derinleşir: şu anki cümle önde,
// eski paragraflar geride, notlar ayrı bir katmanda, Claude'un düzelttiği kelime bir an öne çıkıp oturur.
// Yazarken metin hep düz kalır; bu ayrı bir okuma anıdır. Bir tuşa basınca yazıya dönülür (tuş yutulmaz).
// Mantık: DerinOkumaMantik.swift.

final class DerinOkumaView: NSView {
    private weak var editor: EditorController?
    /// Gösterilecek metin ve şu anki cümleyi belirleyen konum (İleri modda metnin sonu).
    var kaynak: () -> (metin: String, imlec: Int) = { ("", 0) }
    private(set) var acik = false
    private var link: CADisplayLink?
    private var acilisZamani: CFTimeInterval = 0
    /// 0: düz, 1: tam derin. Açılışta önce düz gelir (gözler otursun), sonra yavaşça derinleşir.
    var derinlik = 0.0
    private var ofset: CGFloat = 0
    private var ofsetSiniri: ClosedRange<CGFloat> = 0...0
    /// Kısa metin pencerede dikey ortalanır.
    private var ustBosluk: CGFloat = 0
    private var satirlar: [Satir] = []
    private var parcalar: [DerinOkumaMantik.Parca] = []
    private var sicramalar: [(range: NSRange, t0: CFTimeInterval)] = []
    private var geo = Geometri()
    private let ipucu = NSTextField(labelWithString: "")
    private var reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    private var sonEtkinlik = CACurrentMediaTime()
    private var bekciler: [Any] = []
    private var zamanlayici: Timer?
    static let bekleme: Double = 30

    private struct Satir {
        let line: CTLine
        /// Satırın metindeki aralığı (bütün yazıda, UTF-16).
        let range: NSRange
        /// Paragrafın başı: CTLine indisleri paragrafa göredir.
        let paraLoc: Int
        let y: CGFloat          // içerik başından taban çizgisine
        let ascent: CGFloat
        let descent: CGFloat
        let width: CGFloat
    }

    private struct Geometri {
        var panelW: CGFloat = 0, panelH: CGFloat = 0, top: CGFloat = 0, pad: CGFloat = 22
        var xs: [CGFloat] = []
        var birim: Double = 10
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        alphaValue = 0
        isHidden = true
        translatesAutoresizingMaskIntoConstraints = false
        ipucu.alignment = .center
        ipucu.font = Theme.uiFont
        ipucu.textColor = Theme.faint
        ipucu.stringValue = L("iki nokta üç olana dek şaşı bak · ↑↓ kaydır · bir tuşa bas, yazıya dön")
        addSubview(ipucu)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { acik ? super.hitTest(point) : nil }

    /// Editöre yerleşir: kaydırma görünümünün üstüne, aynı çerçeveye (durum yazısı ve kartlar üstte kalır).
    func install(in host: NSView, editor e: EditorController) {
        editor = e
        kaynak = { [weak e] in
            guard let e, let tv = e.textView else { return ("", 0) }
            return (tv.string, e.typewriter ? (tv.string as NSString).length : tv.selectedRange().location)
        }
        host.addSubview(self, positioned: .above, relativeTo: e.scroll)
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: e.scroll.leadingAnchor),
            trailingAnchor.constraint(equalTo: e.scroll.trailingAnchor),
            topAnchor.constraint(equalTo: e.scroll.topAnchor),
            bottomAnchor.constraint(equalTo: e.scroll.bottomAnchor),
        ])
        let nc = NotificationCenter.default
        bekciler.append(nc.addObserver(forName: NSText.didChangeNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, self.acik, n.object as? NSTextView === self.editor?.textView else { return }
            self.yerlestir(koru: true)
        })
        bekciler.append(nc.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.kapat()
        })
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                                                          object: nil, queue: .main) { [weak self] _ in
            self?.reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        }
        // Dokunulmadan geçen süre (kendiliğinden açılma için); olay yutulmaz.
        if let m = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel], handler: { [weak self] e in
            self?.sonEtkinlik = CACurrentMediaTime()
            return e
        }) { bekciler.append(m) }
        zamanlayici = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.kendiligindenAc() }
    }

    // MARK: Açma, kapama

    func ac() {
        guard !acik else { return }
        let ns = kaynak().metin as NSString
        guard !DerinOkumaMantik.paragraflar(ns).isEmpty else {
            editor?.status.show(L("derin okuma için henüz yazı yok"))
            return
        }
        _ = editor?.dismissCard()
        acik = true
        derinlik = reduceMotion ? 1 : 0
        acilisZamani = CACurrentMediaTime()
        sicramalar = []
        isHidden = false
        yerlestir(koru: false)
        NSAnimationContext.runAnimationGroup { c in
            c.duration = reduceMotion ? 0.2 : 0.6
            animator().alphaValue = 1
        }
        if link == nil, window != nil {
            let l = displayLink(target: self, selector: #selector(tick(_:)))
            l.preferredFrameRateRange = CAFrameRateRange(minimum: 20, maximum: 60, preferred: 60)
            l.add(to: .main, forMode: .common)
            link = l
        }
        link?.isPaused = false
    }

    func kapat() {
        guard acik else { return }
        acik = false
        link?.isPaused = true
        NSAnimationContext.runAnimationGroup({ c in
            c.duration = 0.3
            animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, !self.acik else { return }
            self.isHidden = true
        })
        sonEtkinlik = CACurrentMediaTime()
    }

    func acKapa() { acik ? kapat() : ac() }

    /// Özellikler'de açıksa: yarım dakika dokunulmazsa kendiliğinden açılır.
    private func kendiligindenAc() {
        guard Feature.derinOkuma.isOn, !acik, let e = editor, NSApp.isActive, e.window?.isKeyWindow == true,
              !e.readerActive, !e.card.isShown, e.textView.window?.firstResponder === e.textView,
              CACurrentMediaTime() - sonEtkinlik > Self.bekleme,
              !e.textView.hasMarkedText() else { return }
        ac()
    }

    /// Klavye (AppDelegate'in tuş izleyicisinden). true: olay yutuldu.
    func tus(_ e: NSEvent) -> Bool {
        guard acik else { return false }
        switch e.keyCode {
        case 126: kaydir(-48); return true                 // ↑
        case 125: kaydir(48); return true                  // ↓
        case 116: kaydir(-geo.panelH * 0.8); return true   // Page Up
        case 121: kaydir(geo.panelH * 0.8); return true    // Page Down
        case 53: kapat(); return true                      // Esc
        default: kapat(); return false                     // yazıya dön; tuş yazılır
        }
    }

    /// Claude'un yeni düzelttiği aralıklar: bir an öne çıkar, sonra oturur.
    func duzeltildi(_ ranges: [NSRange]) {
        guard acik, !reduceMotion else { return }
        let now = CACurrentMediaTime()
        sicramalar += ranges.map { ($0, now) }
        link?.isPaused = false
    }

    override func mouseDown(with event: NSEvent) { kapat() }

    override func scrollWheel(with event: NSEvent) {
        kaydir(-event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 1 : 12))
    }

    private func kaydir(_ d: CGFloat) {
        ofset = min(ofsetSiniri.upperBound, max(ofsetSiniri.lowerBound, ofset + d))
        needsDisplay = true
    }

    // MARK: Yerleşim

    override func layout() {
        super.layout()
        ipucu.frame = NSRect(x: 0, y: bounds.height - 32, width: bounds.width, height: 20)
        if acik { yerlestir(koru: true) }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        if acik { yerlestir(koru: true) }
    }

    /// Metni iki sütunun genişliğine dizer. `koru`: kaydırma yerinde kalsın (metin değişti, pencere boyu değişti).
    private func yerlestir(koru: Bool) {
        guard bounds.width > 40, bounds.height > 40 else { return }
        let (metin, imlec) = kaynak()
        let ns = metin as NSString
        let w = bounds.width, h = bounds.height
        // Geometri: iki pencere, aralarında küçük boşluk; üstte hizalama noktaları, altta ipucu.
        let margin: CGFloat = 28, gap: CGFloat = 26, topBand: CGFloat = 62, bottomBand: CGFloat = 46
        let pw = max(160, min((w - 2 * margin - gap) / 2, 440))
        geo.panelW = pw
        geo.panelH = max(80, h - topBand - bottomBand)
        geo.top = topBand
        geo.pad = pw < 300 ? 14 : 22
        geo.xs = [w / 2 - gap / 2 - pw, w / 2 + gap / 2]
        geo.birim = Double(min(pw * 0.028, 12))
        let tw = pw - 2 * geo.pad

        parcalar = DerinOkumaMantik.parcalar(ns, imlec: imlec)

        let fs = max(13, min(Theme.fontSize, tw / 21))
        let govde = NSFont(descriptor: Theme.bodyFont.fontDescriptor, size: fs) ?? Theme.bodyFont
        let notFont = Fonts.italic(NSFont(descriptor: govde.fontDescriptor, size: fs - 1.5) ?? govde)
        let ink = Theme.resolve(Theme.ink, in: self)
        let lav = Theme.resolve(Theme.lavender, in: self)
        let lh = ceil(fs * 1.62)
        let paraGap = ceil(fs * 0.75)

        var out: [Satir] = []
        var y: CGFloat = 0
        var anchorY: CGFloat?
        let simdiki = parcalar.last { $0.tur == .simdiki }?.range
        for p in DerinOkumaMantik.paragraflar(ns) {
            let a = NSMutableAttributedString(string: ns.substring(with: p), attributes: [.font: govde, .foregroundColor: ink])
            for n in DerinOkumaMantik.notlar(ns, in: p) {
                a.addAttributes([.font: notFont, .foregroundColor: lav], range: NSRange(location: n.location - p.location, length: n.length))
            }
            let ts = CTTypesetterCreateWithAttributedString(a)
            var start = 0
            let len = a.length
            while start < len {
                var n = CTTypesetterSuggestLineBreak(ts, start, Double(tw))
                if n <= 0 { n = 1 }
                let line = CTTypesetterCreateLine(ts, CFRange(location: start, length: n))
                var asc: CGFloat = 0, desc: CGFloat = 0, lead: CGFloat = 0
                let wd = CGFloat(CTLineGetTypographicBounds(line, &asc, &desc, &lead))
                y += lh
                let r = NSRange(location: p.location + start, length: n)
                out.append(Satir(line: line, range: r, paraLoc: p.location, y: y - (lh - asc - desc) / 2 - desc,
                                 ascent: asc, descent: desc, width: wd))
                if let s = simdiki, NSLocationInRange(max(s.location, s.upperBound - 1), r) { anchorY = y }
                start += n
            }
            y += paraGap
        }
        satirlar = out
        let icerik = y
        let gorunur = geo.panelH - 2 * geo.pad
        // Şu anki cümle pencerenin üçte ikisinde; kaydırma baştan sona.
        let alt = max(0, icerik - gorunur)
        ustBosluk = max(0, (gorunur - icerik) / 2)
        ofsetSiniri = 0...max(0, alt)
        if !koru {
            let hedef = (anchorY ?? icerik) - gorunur * 0.66
            ofset = min(ofsetSiniri.upperBound, max(0, hedef))
        } else {
            ofset = min(ofsetSiniri.upperBound, max(0, ofset))
        }
        needsDisplay = true
    }

    // MARK: Canlandırma

    @objc private func tick(_ l: CADisplayLink) {
        let now = CACurrentMediaTime()
        var calisiyor = false
        if derinlik < 1 {
            // İlk 0,6 sn düz (gözler otursun), sonra ~2,4 sn'de derinleşir.
            let u = min(1, max(0, (now - acilisZamani - 0.6) / 2.4))
            derinlik = u * u * (3 - 2 * u)
            calisiyor = true
        }
        sicramalar.removeAll { now - $0.t0 > 3 }
        if !sicramalar.isEmpty { calisiyor = true }
        needsDisplay = true
        if !calisiyor { l.isPaused = true }
    }

    // MARK: Çizim

    override func draw(_ dirtyRect: NSRect) {
        guard let g = NSGraphicsContext.current?.cgContext, acik || alphaValue > 0 else { return }
        let paper = Theme.resolve(Theme.paper, in: self)
        let card = Theme.resolve(Theme.card, in: self)
        let accent = Theme.resolve(Theme.lavender, in: self)
        paper.setFill()
        bounds.fill()
        let now = CACurrentMediaTime()
        let pops = sicramalar.map { (range: $0.range, dz: 0.9 * DerinOkumaMantik.sicrama(now - $0.t0)) }
        let ps = DerinOkumaMantik.sicrat(parcalar, pops)
        let tint = paper.blended(withFraction: 0.55, of: card) ?? card

        for (side, x0) in geo.xs.enumerated() {
            let panel = CGRect(x: x0, y: geo.top, width: geo.panelW, height: geo.panelH)
            tint.withAlphaComponent(0.7).setFill()
            NSBezierPath(roundedRect: panel, xRadius: 18, yRadius: 18).fill()
            // Hizalama noktası: iki nokta üçe inince bakış oturmuştur.
            accent.withAlphaComponent(0.9).setFill()
            NSBezierPath(ovalIn: CGRect(x: x0 + geo.panelW / 2 - 5, y: geo.top - 24, width: 10, height: 10)).fill()

            let sag = side == 1
            g.saveGState()
            g.clip(to: panel.insetBy(dx: 2, dy: geo.pad * 0.5))
            g.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            let ox = x0 + geo.pad
            let oy = geo.top + geo.pad + ustBosluk - ofset
            var j = 0
            for s in satirlar {
                let by = oy + s.y
                if by + s.descent < geo.top { continue }
                if by - s.ascent > geo.top + geo.panelH { break }
                // Satırla kesişen parçalar (parçalar sıralı).
                while j < ps.count, ps[j].range.upperBound <= s.range.location { j += 1 }
                var k = j
                while k < ps.count, ps[k].range.location < s.range.upperBound {
                    let p = ps[k]
                    let a = max(p.range.location, s.range.location), b = min(p.range.upperBound, s.range.upperBound)
                    let x1 = a == s.range.location ? -40 : CTLineGetOffsetForStringIndex(s.line, a - s.paraLoc, nil)
                    let x2 = b == s.range.upperBound ? s.width + 40 : CTLineGetOffsetForStringIndex(s.line, b - s.paraLoc, nil)
                    let dx = CGFloat(DerinOkumaMantik.kayma(z: p.z * derinlik, birim: geo.birim, sag: sag))
                    g.saveGState()
                    g.clip(to: CGRect(x: ox + x1 + dx, y: by - s.ascent - 4, width: x2 - x1, height: s.ascent + s.descent + 8))
                    g.textPosition = CGPoint(x: ox + dx, y: by)
                    CTLineDraw(s.line, g)
                    g.restoreGState()
                    k += 1
                }
            }
            g.restoreGState()
        }
    }
}

extension EditorController {
    @objc func toggleDerinOkuma(_ sender: Any? = nil) { derin.acKapa() }
}
