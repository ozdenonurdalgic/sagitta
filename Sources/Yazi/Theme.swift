import AppKit

/// Bir renk paleti. Hepsi soluk pastel; "Gece" tek koyu tema.
struct Palette {
    let name: String
    let paper, ink, faint, sidebar, accent, card, fresh, selection: UInt32
    var dark = false
}

/// Yazı tipi seçeneği.
struct FontChoice {
    let title: String
    let make: (CGFloat) -> NSFont?
}

enum Theme {
    // MARK: - Paletler

    static let palettes: [Palette] = [
        Palette(name: "Adaçayı", paper: 0xEFF0EA, ink: 0x4A4D4B, faint: 0xA6A9A2, sidebar: 0xE6E8E1,
                accent: 0x9D8DB8, card: 0xE8E3EF, fresh: 0x7FA894, selection: 0xDDE5DC),
        Palette(name: "Lavanta", paper: 0xF1EEF5, ink: 0x4C4857, faint: 0xA9A3B5, sidebar: 0xE8E4EF,
                accent: 0x9A86C0, card: 0xE3ECE6, fresh: 0x7FA894, selection: 0xE2DBEC),
        Palette(name: "Şeftali", paper: 0xF7F0EA, ink: 0x54493F, faint: 0xB6A79A, sidebar: 0xF0E6DD,
                accent: 0xCF9A82, card: 0xEFE3EA, fresh: 0x86AA92, selection: 0xF0E0D4),
        Palette(name: "Gök", paper: 0xEDF2F5, ink: 0x434D55, faint: 0x9EAAB3, sidebar: 0xE3EAEF,
                accent: 0x8AA6C6, card: 0xECE7F2, fresh: 0x7FA894, selection: 0xD9E5ED),
        Palette(name: "Kum", paper: 0xF4F0E6, ink: 0x4E4A42, faint: 0xADA696, sidebar: 0xECE6D8,
                accent: 0xB39C72, card: 0xE6EBE2, fresh: 0x86A88F, selection: 0xE9E0CC),
        Palette(name: "Gül", paper: 0xF6EEF0, ink: 0x524549, faint: 0xB4A3A8, sidebar: 0xEFE4E7,
                accent: 0xC48D9C, card: 0xE6ECEA, fresh: 0x85A893, selection: 0xEEDDE2),
        Palette(name: "Gece", paper: 0x2A2C30, ink: 0xD9D5CC, faint: 0x77787A, sidebar: 0x25272B,
                accent: 0xB3A5CC, card: 0x35333E, fresh: 0x8FBFA6, selection: 0x3B4741, dark: true),
    ]
    static let automatic = "Otomatik"

    static var themeName: String {
        get { UserDefaults.standard.string(forKey: "tema") ?? automatic }
        set { UserDefaults.standard.set(newValue, forKey: "tema") }
    }

    static func palette(for ap: NSAppearance?) -> Palette {
        if themeName == automatic {
            let dark = ap?.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return dark ? palettes.last! : palettes[0]
        }
        return palettes.first { $0.name == themeName } ?? palettes[0]
    }

    /// Otomatik değilse pencere görünümünü temaya kilitle (kaydırma çubukları, düğmeler uysun).
    static var windowAppearance: NSAppearance? {
        if themeName == automatic { return nil }
        return NSAppearance(named: palette(for: nil).dark ? .darkAqua : .aqua)
    }

    static func hex(_ v: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255,
                green: CGFloat((v >> 8) & 0xFF) / 255,
                blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    /// Her çizimde o anki temadan okunan renk; tema değişince yeniden çizmek yeter.
    private static func dyn(_ kp: KeyPath<Palette, UInt32>) -> NSColor {
        NSColor(name: nil) { ap in hex(palette(for: ap)[keyPath: kp]) }
    }

    /// Vakit ışığı: kâğıt ve kenar rengine karışan çok hafif ton (Ritual.swift ayarlar). Koyu temada yok.
    static var vakit: (color: NSColor, amount: CGFloat) = (.clear, 0)
    private static func dynVakit(_ kp: KeyPath<Palette, UInt32>) -> NSColor {
        NSColor(name: nil) { ap in
            let p = palette(for: ap), c = hex(p[keyPath: kp])
            guard !p.dark, vakit.amount > 0 else { return c }
            return c.blended(withFraction: vakit.amount, of: vakit.color) ?? c
        }
    }

    static let paper     = dynVakit(\.paper)
    static let ink       = dyn(\.ink)
    static let faint     = dyn(\.faint)
    static let sidebar   = dynVakit(\.sidebar)
    static let lavender  = dyn(\.accent)
    static let card      = dyn(\.card)
    static let fresh     = dyn(\.fresh)
    static let selection = dyn(\.selection)

    /// Menüde gösterilecek küçük renk örneği.
    static func swatch(_ p: Palette) -> NSImage {
        NSImage(size: NSSize(width: 16, height: 16), flipped: false) { r in
            hex(p.paper).setFill()
            let c = NSBezierPath(ovalIn: r.insetBy(dx: 1, dy: 1)); c.fill()
            hex(p.faint).setStroke(); c.lineWidth = 0.6; c.stroke()
            hex(p.accent).setFill()
            NSBezierPath(ovalIn: NSRect(x: 5, y: 5, width: 6, height: 6)).fill()
            return true
        }
    }

    // MARK: - Yazı tipleri

    static let fonts: [FontChoice] = [
        FontChoice(title: "Iowan Old Style") { NSFont(name: "IowanOldStyle-Roman", size: $0) },
        FontChoice(title: "Charter") { NSFont(name: "Charter-Roman", size: $0) },
        FontChoice(title: "New York") { s in
            NSFont.systemFont(ofSize: s).fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: s) } },
        FontChoice(title: "Athelas") { NSFont(name: "Athelas-Regular", size: $0) },
        FontChoice(title: "Palatino") { NSFont(name: "Palatino-Roman", size: $0) },
        FontChoice(title: "Baskerville") { NSFont(name: "Baskerville", size: $0 + 1) },
        FontChoice(title: "Hoefler Text") { NSFont(name: "HoeflerText-Regular", size: $0) },
        FontChoice(title: "Optima") { NSFont(name: "Optima-Regular", size: $0) },
        FontChoice(title: "Avenir Next") { NSFont(name: "AvenirNext-Regular", size: $0 - 1) },
        FontChoice(title: "Seravek") { NSFont(name: "Seravek", size: $0) },
        FontChoice(title: "Daktilo") { NSFont(name: "AmericanTypewriter-Light", size: $0 - 1) },
        FontChoice(title: "SF Mono") { .monospacedSystemFont(ofSize: $0 - 2, weight: .regular) },
    ]

    static var fontTitle: String {
        get { UserDefaults.standard.string(forKey: "yaziTipi") ?? fonts[0].title }
        set { UserDefaults.standard.set(newValue, forKey: "yaziTipi") }
    }

    static let defaultSize: CGFloat = 19
    static var fontSize: CGFloat {
        get { let v = UserDefaults.standard.double(forKey: "punto"); return v > 0 ? CGFloat(v) : defaultSize }
        set { UserDefaults.standard.set(Double(min(30, max(14, newValue))), forKey: "punto") }
    }

    static var bodyFont: NSFont {
        let choice = fonts.first { $0.title == fontTitle } ?? fonts[0]
        return choice.make(fontSize) ?? NSFont(name: "IowanOldStyle-Roman", size: fontSize) ?? .systemFont(ofSize: fontSize)
    }

    /// Okur Gözü açıkken gövdede geçici olarak kullanılan yazı tipi (nil: yazarın seçtiği).
    static var readerFontTitle: String?
    static var textFont: NSFont {
        readerFontTitle.flatMap { t in fonts.first { $0.title == t }?.make(fontSize) } ?? bodyFont
    }

    static var cardFont: NSFont {
        let base = bodyFont
        let small = NSFont(descriptor: base.fontDescriptor, size: max(14, base.pointSize - 2.5)) ?? base
        return NSFontManager.shared.convert(small, toHaveTrait: .italicFontMask)
    }

    static var titleFont: NSFont {
        NSFont(descriptor: bodyFont.fontDescriptor, size: 14) ?? .systemFont(ofSize: 13)
    }

    static var arabicFont: NSFont {
        let s = fontSize * 1.8
        return NSFont(name: "DiwanMishafi", size: s) ?? NSFont(name: "GeezaPro", size: s * 0.9) ?? .systemFont(ofSize: s)
    }

    static let uiFont = NSFont(name: "AvenirNext-Regular", size: 12) ?? .systemFont(ofSize: 12)

    static let columnWidth: CGFloat = 660

    static let bismillah = "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ"

    static var bodyAttributes: [NSAttributedString.Key: Any] {
        let p = NSMutableParagraphStyle()
        p.lineHeightMultiple = 1.42
        p.paragraphSpacing = 12
        p.baseWritingDirection = .leftToRight
        return [.font: textFont, .foregroundColor: ink, .paragraphStyle: p]
    }

    /// Daktilo notu: soluk lavanta, biraz küçük, italik.
    static var noteAttributes: [NSAttributedString.Key: Any] {
        var a = bodyAttributes
        let base = textFont
        let small = NSFont(descriptor: base.fontDescriptor, size: base.pointSize - 1.5) ?? base
        a[.font] = NSFontManager.shared.convert(small, toHaveTrait: .italicFontMask)
        a[.foregroundColor] = lavender
        return a
    }

    /// Temmet (bitiş) satırı: bismillah gibi ortada; soluk, küçük, italik.
    static var temmetAttributes: [NSAttributedString.Key: Any] {
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        p.baseWritingDirection = .leftToRight
        p.paragraphSpacingBefore = 36
        p.paragraphSpacing = 12
        let base = bodyFont
        let small = NSFont(descriptor: base.fontDescriptor, size: max(12, base.pointSize - 4)) ?? base
        return [.font: NSFontManager.shared.convert(small, toHaveTrait: .italicFontMask),
                .foregroundColor: faint, .paragraphStyle: p, .kern: 0.6]
    }

    static var arabicAttributes: [NSAttributedString.Key: Any] {
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        p.baseWritingDirection = .rightToLeft
        p.paragraphSpacing = 40
        p.paragraphSpacingBefore = 8
        return [.font: arabicFont, .foregroundColor: lavender, .paragraphStyle: p]
    }

    /// Dinamik rengi verilen görünümde sabit sRGB rengine çevirir (animasyon için).
    static func resolve(_ c: NSColor, in view: NSView) -> NSColor {
        var out = c
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            out = c.usingColorSpace(.sRGB) ?? c
        }
        return out
    }
}
