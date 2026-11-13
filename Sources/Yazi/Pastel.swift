import AppKit
import QuartzCore

// Kurulum, kılavuz ve tanıtım pencerelerinin ortak, yumuşak parçaları:
// pastel pencere (solarak açılır/kapanır), pastel düğme, yazı yardımcıları, belge bulucu.

/// Tema değişince rengini kendisi yeniden hesaplayan görünümler.
protocol PastelYenilenir: AnyObject {
    func renkleriYenile()
}

enum Pastel {
    /// Görünüm ağacını baştan sona yeniden çizdirir (tema değişince).
    static func yenile(_ v: NSView) {
        v.needsDisplay = true
        (v as? PastelYenilenir)?.renkleriYenile()
        v.subviews.forEach(yenile)
    }

    /// Pencereyi yumuşak bir geçişle o anki temaya taşır.
    static func temayaUydur(_ w: NSWindow) {
        if let cv = w.contentView {
            cv.wantsLayer = true
            let t = CATransition()
            t.type = .fade
            t.duration = 0.6
            t.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            cv.layer?.add(t, forKey: "tema")
        }
        w.appearance = Theme.windowAppearance
        w.backgroundColor = Theme.paper
        if let cv = w.contentView { yenile(cv) }
    }

    /// Gövde yazı tipinden türetilmiş, istenen boyda yazı tipi.
    static func font(_ size: CGFloat, italic: Bool = false, bold: Bool = false) -> NSFont {
        let base = Theme.bodyFont
        var f = NSFont(descriptor: base.fontDescriptor, size: size) ?? base
        if italic { f = NSFontManager.shared.convert(f, toHaveTrait: .italicFontMask) }
        if bold { f = NSFontManager.shared.convert(f, toHaveTrait: .boldFontMask) }
        return f
    }

    /// Arayüz yazısı (Avenir Next).
    static func ui(_ size: CGFloat, medium: Bool = false) -> NSFont {
        NSFont(name: medium ? "AvenirNext-Medium" : "AvenirNext-Regular", size: size)
            ?? .systemFont(ofSize: size, weight: medium ? .medium : .regular)
    }

    static func mono(_ size: CGFloat) -> NSFont { .monospacedSystemFont(ofSize: size, weight: .regular) }

    static func paragraf(_ lineHeight: CGFloat = 1.35, align: NSTextAlignment = .natural,
                         spacing: CGFloat = 0) -> NSMutableParagraphStyle {
        let p = NSMutableParagraphStyle()
        p.lineHeightMultiple = lineHeight
        p.alignment = align
        p.paragraphSpacing = spacing
        return p
    }

    /// Satır kaydırmalı, seçilemeyen yazı.
    static func etiket(_ text: String, font: NSFont, color: NSColor = Theme.ink, align: NSTextAlignment = .natural,
                       lineHeight: CGFloat = 1.35, width: CGFloat? = nil) -> NSTextField {
        let l = NSTextField(wrappingLabelWithString: "")
        l.attributedStringValue = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: color, .paragraphStyle: paragraf(lineHeight, align: align)])
        l.isSelectable = false
        l.drawsBackground = false
        l.translatesAutoresizingMaskIntoConstraints = false
        if let width {
            l.preferredMaxLayoutWidth = width
            l.widthAnchor.constraint(equalToConstant: width).isActive = true
        }
        return l
    }

    /// Bir ya da birden çok yazıyı birleştirir: (metin, yazı tipi, renk).
    static func zengin(_ parts: [(String, NSFont, NSColor)], lineHeight: CGFloat = 1.35,
                       align: NSTextAlignment = .natural) -> NSAttributedString {
        let s = NSMutableAttributedString()
        let p = paragraf(lineHeight, align: align)
        for (t, f, c) in parts {
            s.append(NSAttributedString(string: t, attributes: [.font: f, .foregroundColor: c, .paragraphStyle: p]))
        }
        return s
    }

    /// Dikey yığın.
    static func yigin(_ views: [NSView], spacing: CGFloat = 14, alignment: NSLayoutConstraint.Attribute = .leading) -> NSStackView {
        let s = NSStackView(views: views)
        s.orientation = .vertical
        s.alignment = alignment
        s.spacing = spacing
        s.translatesAutoresizingMaskIntoConstraints = false
        return s
    }

    /// Yatay sıra.
    static func sira(_ views: [NSView], spacing: CGFloat = 10) -> NSStackView {
        let s = NSStackView(views: views)
        s.orientation = .horizontal
        s.alignment = .centerY
        s.spacing = spacing
        s.translatesAutoresizingMaskIntoConstraints = false
        return s
    }

    /// Görünümü bir süre sonra yavaşça belirtir.
    static func belirt(_ v: NSView, after: Double = 0, duration: Double = 0.9) {
        v.alphaValue = 0
        Tween.after(after) { Tween.fade(v, to: 1, duration: duration) }
    }

    /// Türkçe harfleri ve büyük/küçük ayrımını yok sayan karşılaştırma için.
    static func sade(_ s: String) -> String {
        s.replacingOccurrences(of: "İ", with: "i").replacingOccurrences(of: "I", with: "ı")
            .lowercased(with: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: "ı", with: "i")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "tr_TR"))
    }
}

// MARK: - Pencere

/// Başlık çubuğu görünmeyen, kâğıt renginde, solarak açılıp kapanan pencere.
class PastelPencere: NSWindow {
    /// Esc pencereyi kapatsın mı (kapatılabilir pencerelerde).
    var escKapatir = true
    private var kapaniyor = false

    init(boyut: NSSize, baslik: String, boyutlanir: Bool = false, kapatilir: Bool = true) {
        var mask: NSWindow.StyleMask = [.titled, .fullSizeContentView]
        if kapatilir { mask.insert(.closable) }
        if boyutlanir { mask.formUnion([.resizable, .miniaturizable]) }
        super.init(contentRect: NSRect(origin: .zero, size: boyut), styleMask: mask, backing: .buffered, defer: false)
        title = baslik
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        isMovableByWindowBackground = true
        backgroundColor = Theme.paper
        appearance = Theme.windowAppearance
        isReleasedWhenClosed = false
        animationBehavior = .none
        if !boyutlanir {
            standardWindowButton(.miniaturizeButton)?.isHidden = true
            standardWindowButton(.zoomButton)?.isHidden = true
        }
        center()
    }

    /// Kapatma düğmesini sonradan açıp kapatır.
    func kapatilabilir(_ on: Bool) {
        if on { styleMask.insert(.closable) } else { styleMask.remove(.closable) }
        standardWindowButton(.closeButton)?.isHidden = !on
    }

    /// Yavaşça belirir.
    func belir() {
        if isVisible && alphaValue > 0.9 { makeKeyAndOrderFront(nil); return }
        alphaValue = 0
        makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.45
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animator().alphaValue = 1
        }
    }

    /// Kapanırken önce söner.
    override func close() {
        guard isVisible, !kapaniyor else { super.close(); return }
        kapaniyor = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.32
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self else { return }
            self.kapaniyor = false
            self.gercektenKapat()
        })
    }

    private func gercektenKapat() { super.close() }

    override func cancelOperation(_ sender: Any?) {
        if escKapatir && styleMask.contains(.closable) { performClose(nil) }
    }
}

// MARK: - Düğme

/// Yuvarlak, soluk pastel düğme. Sistem mavisi yok; üstüne gelince hafifçe koyulaşır.
final class PastelDugme: NSButton, PastelYenilenir {
    enum Tur { case birincil, ikincil, sessiz }
    let tur: Tur
    var eylem: () -> Void
    private var ustunde = false { didSet { renkleriYenile() } }
    private var iz: NSTrackingArea?

    init(_ baslik: String, tur: Tur = .ikincil, eylem: @escaping () -> Void = {}) {
        self.tur = tur
        self.eylem = eylem
        super.init(frame: .zero)
        isBordered = false
        setButtonType(.momentaryChange)
        wantsLayer = true
        layer?.cornerRadius = 15
        focusRingType = .none
        translatesAutoresizingMaskIntoConstraints = false
        target = self
        action = #selector(bas)
        baslikKoy(baslik)
    }
    required init?(coder: NSCoder) { fatalError() }

    func baslikKoy(_ s: String) {
        title = s
        attributedTitle = NSAttributedString(string: s, attributes: [
            .font: Pastel.ui(13, medium: tur != .sessiz),
            .foregroundColor: tur == .sessiz ? Theme.faint : Theme.ink])
        invalidateIntrinsicContentSize()
    }

    override var intrinsicContentSize: NSSize {
        let s = attributedTitle.size()
        return NSSize(width: ceil(s.width) + (tur == .sessiz ? 18 : 38), height: 30)
    }

    @objc private func bas() { eylem() }

    override var isEnabled: Bool {
        didSet { Tween.fade(self, to: isEnabled ? 1 : 0.4, duration: 0.3) }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let iz { removeTrackingArea(iz) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
                               owner: self, userInfo: nil)
        addTrackingArea(t)
        iz = t
    }
    override func mouseEntered(with event: NSEvent) { ustunde = true }
    override func mouseExited(with event: NSEvent) { ustunde = false }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    func renkleriYenile() {
        let c: NSColor
        switch tur {
        case .birincil: c = Theme.resolve(Theme.lavender, in: self).withAlphaComponent(ustunde ? 0.42 : 0.28)
        case .ikincil:
            let s = Theme.resolve(Theme.selection, in: self)
            c = ustunde ? (s.blended(withFraction: 0.18, of: Theme.resolve(Theme.lavender, in: self)) ?? s) : s
        case .sessiz: c = ustunde ? Theme.resolve(Theme.selection, in: self).withAlphaComponent(0.7) : .clear
        }
        layer?.backgroundColor = c.cgColor
        if !title.isEmpty { baslikKoy(title) }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        renkleriYenile()
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        renkleriYenile()
    }
}

// MARK: - Zemin

/// Yuvarlak köşeli, renkli kutu (kart, önizleme, kod).
final class PastelKutu: NSView, PastelYenilenir {
    var renk: NSColor
    var kenar: NSColor?
    init(renk: NSColor, kose: CGFloat = 14, kenar: NSColor? = nil) {
        self.renk = renk
        self.kenar = kenar
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = kose
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        layer?.backgroundColor = renk.cgColor
        if let kenar {
            layer?.borderColor = kenar.cgColor
            layer?.borderWidth = 0.6
        }
    }
    func renkleriYenile() { needsDisplay = true }

    /// İçine kenar boşluklu bir görünüm koyar.
    func icine(_ v: NSView, bosluk: CGFloat = 14) {
        v.translatesAutoresizingMaskIntoConstraints = false
        addSubview(v)
        NSLayoutConstraint.activate([
            v.leadingAnchor.constraint(equalTo: leadingAnchor, constant: bosluk),
            v.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -bosluk),
            v.topAnchor.constraint(equalTo: topAnchor, constant: bosluk * 0.75),
            v.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -bosluk * 0.75),
        ])
    }
}

// MARK: - Belgeler

/// Uygulamayla gelen belgeler (Contents/Resources/Docs/*.md). `swift run` ile çalışırken
/// kaynak ağacındaki Resources/Docs kullanılır.
enum Belgeler {
    /// Arayüz dilindeki belge (Docs/en/KILAVUZ.md); yoksa Türkçesi.
    static func url(_ ad: String) -> URL? {
        if Dil.arayuz != .tr, let u = Dil.kaynak("Docs/\(Dil.arayuz.rawValue)/\(ad).md") { return u }
        let fm = FileManager.default
        if let u = Bundle.main.resourceURL?.appendingPathComponent("Docs/\(ad).md"), fm.fileExists(atPath: u.path) {
            return u
        }
        var dir = Bundle.main.executableURL?.deletingLastPathComponent()
        for _ in 0..<6 {
            guard let d = dir else { break }
            let u = d.appendingPathComponent("Resources/Docs/\(ad).md")
            if fm.fileExists(atPath: u.path) { return u }
            dir = d.deletingLastPathComponent()
        }
        return nil
    }

    static func oku(_ ad: String) -> String? {
        url(ad).flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }
}
