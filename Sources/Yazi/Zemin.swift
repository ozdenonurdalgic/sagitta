import AppKit
import QuartzCore

// Zemin: yazının arkasında çok yavaş akan pastel arka plan (Görünüm → Zemin).
// Çizim ZeminCizim.swift'te; burada ayarlar ve editördeki görünüm.

extension Zemin {
    static let kapali = "kapali"
    static let degisti = Notification.Name("YaziZeminDegisti")

    /// Seçili zemin; nil: kapalı. Varsayılan Bulut.
    static var secili: Zemin? {
        get { Zemin(rawValue: UserDefaults.standard.string(forKey: "zemin") ?? Zemin.bulut.rawValue) }
        set {
            UserDefaults.standard.set(newValue?.rawValue ?? kapali, forKey: "zemin")
            NotificationCenter.default.post(name: degisti, object: nil)
        }
    }
    static var seciliID: String { secili?.rawValue ?? kapali }

    /// Yoğunluk 0.3–1.6 (varsayılan 1).
    static var yogunluk: Double {
        get { let v = UserDefaults.standard.double(forKey: "zeminYogunluk"); return v > 0 ? min(1.6, max(0.3, v)) : 1 }
        set {
            UserDefaults.standard.set(min(1.6, max(0.3, newValue)), forKey: "zeminYogunluk")
            NotificationCenter.default.post(name: degisti, object: nil)
        }
    }

    /// Hız 0.3–2.5 (varsayılan 1).
    static var hiz: Double {
        get { let v = UserDefaults.standard.double(forKey: "zeminHiz"); return v > 0 ? min(2.5, max(0.3, v)) : 1 }
        set {
            UserDefaults.standard.set(min(2.5, max(0.3, newValue)), forKey: "zeminHiz")
            NotificationCenter.default.post(name: degisti, object: nil)
        }
    }
}

extension ZeminRenk {
    /// O anki temadan (vakit ışığı dahil kâğıt rengiyle) renkler.
    static func current(in view: NSView) -> ZeminRenk {
        let p = Theme.palette(for: view.effectiveAppearance)
        var paper = RGB(hex: p.paper)
        if let c = Theme.resolve(Theme.paper, in: view).usingColorSpace(.sRGB) {
            paper = RGB(Double(c.redComponent) * 255, Double(c.greenComponent) * 255, Double(c.blueComponent) * 255)
        }
        return ZeminRenk(paper: paper, ink: RGB(hex: p.ink), accent: RGB(hex: p.accent),
                         fresh: RGB(hex: p.fresh), card: RGB(hex: p.card), dark: p.dark)
    }
}

/// Metnin arkasındaki canlı zemin. Kaydırma görünümünün hemen altında durur, metinle kaymaz.
/// Etkinken metin ve kaydırma görünümü arka plan çizmez; kâğıdı ve etkiyi bu görünüm boyar.
final class ZeminView: NSView {
    private weak var editor: EditorController?
    /// Okur Gözü'nde soluklaşan kap.
    private let fx = CALayer()
    private var katman: (kap: CALayer, low: CALayer, high: CALayer)?
    private var cizici: ZeminCizici?
    private var link: CADisplayLink?
    private var clock = 20.0
    private var last: CFTimeInterval = 0
    private var readerMix = 0.0
    private var token = 0
    private var k = Zemin.yogunluk, hiz = Zemin.hiz
    private var reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    private var paperRGB: RGB?
    /// Derinlik zemininde bakış anı: yazar bir süre dokunmayınca yazı çekilir, pencereler öne çıkar.
    private var sonEtkinlik = CACurrentMediaTime()
    private var odak = 0.0
    private var etkinlikIzi: Any?
    private let ipucu = NSTextField(labelWithString: "")
    static let bakisBekleme: Double = 30

    override init(frame: NSRect) {
        super.init(frame: frame)
        // Katman barındıran görünüm: alt katmanları biz yönetiriz.
        layer = CALayer()
        wantsLayer = true
        layer?.addSublayer(fx)
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isOpaque: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Editöre yerleşir: kaydırma görünümünün altına, aynı çerçeveye.
    func install(in host: NSView, editor e: EditorController) {
        editor = e
        host.addSubview(self, positioned: .below, relativeTo: e.scroll)
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: e.scroll.leadingAnchor),
            trailingAnchor.constraint(equalTo: e.scroll.trailingAnchor),
            topAnchor.constraint(equalTo: e.scroll.topAnchor),
            bottomAnchor.constraint(equalTo: e.scroll.bottomAnchor),
        ])
        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(settingsChanged), name: Zemin.degisti, object: nil)
        nc.addObserver(self, selector: #selector(updateRunning), name: NSApplication.didBecomeActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(updateRunning), name: NSApplication.didResignActiveNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(motionChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        apply(animated: false)
        // Her dokunuş bakış anını bitirir (olay yutulmaz).
        etkinlikIzi = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] e in
            self?.sonEtkinlik = CACurrentMediaTime()
            return e
        }
        ipucu.alignment = .center
        ipucu.font = Theme.uiFont
        ipucu.textColor = Theme.faint
        ipucu.alphaValue = 0
        ipucu.stringValue = L("iki nokta üç olana dek şaşı bak · bir tuşa bas, yazıya dön")
        addSubview(ipucu)
    }

    // MARK: Seçim ve geçiş

    @objc private func settingsChanged() {
        k = Zemin.yogunluk
        hiz = Zemin.hiz
        apply(animated: true)
        if link?.isPaused != false { drawFrame(real: 0) }   // duraklamışken de yeni ayar görünsün
    }

    @objc private func motionChanged() {
        reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    /// Seçili zemine geçer: eskisi ~1 saniyede söner, yenisi belirir. "Kapalı"da her şey eski hâline döner.
    private func apply(animated: Bool) {
        let want = Zemin.secili
        guard want != cizici?.tur else { return }
        // Bakış anı sürüyorsa bitir: yazı hemen geri gelsin.
        if odak > 0 { odak = 0; editor?.scroll.alphaValue = 1; ipucu.alphaValue = 0 }
        token += 1
        let my = token
        let old = katman
        katman = nil
        let dur = animated ? 1.0 : 0
        if let tur = want {
            setBackgrounds(false)
            paperRGB = nil
            cizici = ZeminCizici(tur)
            let kap = CALayer(), low = CALayer(), high = CALayer()
            for l in [low, high] {
                l.contentsGravity = .resize
                l.magnificationFilter = .linear
                l.minificationFilter = .trilinear
                l.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull()]
                kap.addSublayer(l)
            }
            kap.actions = ["bounds": NSNull(), "position": NSNull()]
            fx.addSublayer(kap)
            katman = (kap, low, high)
            layoutLayers()
            drawFrame(real: 0)
            fade(kap, from: 0, to: 1, duration: dur)
            if let old { Tween.after(dur + 0.05) { old.kap.removeFromSuperlayer() } }
        } else {
            cizici = nil
            // Eski zemin söner; altta yalnızca kâğıt kalır.
            if let old { fade(old.kap, from: 1, to: 0, duration: dur) }
            Tween.after(dur + 0.05) { [weak self] in
                old?.kap.removeFromSuperlayer()
                guard let self, self.token == my else { return }
                self.setBackgrounds(true)
            }
        }
        updateRunning()
    }

    private func fade(_ l: CALayer, from: Float, to: Float, duration: Double) {
        l.opacity = to
        guard duration > 0 else { return }
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = from
        a.toValue = to
        a.duration = duration
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        l.add(a, forKey: "gecis")
    }

    /// Zemin etkinken metin ve kaydırma görünümü saydam; kapalıyken eskisi gibi kâğıt boyar.
    private func setBackgrounds(_ on: Bool) {
        guard let e = editor else { return }
        e.textView?.drawsBackground = on
        e.scroll.drawsBackground = on
        e.textView?.needsDisplay = true
    }

    // MARK: Çalışma, duraklama

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        if let w = window {
            NotificationCenter.default.addObserver(self, selector: #selector(updateRunning),
                                                   name: NSWindow.didChangeOcclusionStateNotification, object: w)
            if link == nil {
                let l = displayLink(target: self, selector: #selector(tick(_:)))
                l.preferredFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 30, preferred: 30)
                l.isPaused = true
                l.add(to: .main, forMode: .common)
                link = l
            }
        }
        updateRunning()
    }

    /// Pencere görünmüyorsa, küçültülmüşse ya da uygulama arka plandaysa dur.
    @objc private func updateRunning() {
        guard let link else { return }
        let w = window
        let visible = w.map { $0.occlusionState.contains(.visible) && !$0.isMiniaturized } ?? false
        let run = visible && NSApp.isActive && cizici != nil
        if run && link.isPaused { last = CACurrentMediaTime() }
        link.isPaused = !run
    }

    override func layout() {
        super.layout()
        layoutLayers()
        if link?.isPaused != false, cizici != nil { drawFrame(real: 0) }
    }

    private func layoutLayers() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fx.frame = bounds
        if let z = katman {
            z.kap.frame = bounds
            z.low.frame = bounds
            z.high.frame = bounds
        }
        CATransaction.commit()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        if cizici != nil { drawFrame(real: 0) }
    }

    /// Her tuş vuruşunda (AppDelegate'in tuş izleyicisinden).
    func nudge() { cizici?.nudge() }

    @objc private func tick(_ l: CADisplayLink) {
        let now = CACurrentMediaTime()
        let real = min(0.1, now - last)
        guard real >= 0.025 else { return }   // en çok ~30 kare/sn
        last = now
        drawFrame(real: real)
    }

    /// Derinlik: 30 sn dokunulmazsa yazı yavaşça (~3 sn) çekilir, pencereler belirginleşir;
    /// ilk dokunuşta yazı hızla (~0,4 sn) geri gelir.
    private func bakisAni(_ z: ZeminCizici, real: Double) {
        guard let e = editor else { return }
        let aktif = z.tur == .derinlik && !e.readerActive && e.window?.isKeyWindow == true
            && CACurrentMediaTime() - sonEtkinlik > Self.bakisBekleme
        let hedef = aktif ? 1.0 : 0.0
        let once = odak
        let hiz = hedef > odak ? 0.35 : 2.5
        odak += (hedef - odak) * (real > 0 ? min(1, real * hiz) : 0)
        if abs(hedef - odak) < 0.003 { odak = hedef }
        z.odak = odak
        guard odak != once else { return }
        e.scroll.alphaValue = CGFloat(1 - 0.94 * odak)
        ipucu.alphaValue = CGFloat(max(0, odak - 0.5) * 2 * 0.9)
        let P = max(80, min(bounds.width * 0.44, bounds.height * 0.72, 300))
        ipucu.frame = NSRect(x: 0, y: bounds.height / 2 - P / 2 - 44, width: bounds.width, height: 20)
    }

    private func drawFrame(real: Double) {
        guard let z = cizici, let lay = katman, bounds.width > 1, bounds.height > 1 else { return }
        let speed = hiz * (reduceMotion ? 0.125 : 1)
        let dt = real * speed
        clock += dt
        let renk = ZeminRenk.current(in: self)
        // Okur Gözü'nde zemin yarı yarıya soluklaşır (yaklaşık bir saniyede).
        let target = (editor?.readerActive ?? false) ? 1.0 : 0.0
        readerMix += (target - readerMix) * (real > 0 ? min(1, real * 2.5) : 0)
        bakisAni(z, real: real)
        z.render(size: bounds.size, t: clock, k: k, dt: dt, realDt: real, c: renk)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if paperRGB != renk.paper {
            paperRGB = renk.paper
            layer?.backgroundColor = renk.paper.cg()
        }
        fx.opacity = Float(1 - 0.5 * readerMix)
        lay.low.contents = z.low
        lay.high.contents = z.high
        CATransaction.commit()
    }
}
