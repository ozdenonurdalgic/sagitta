import AppKit

/// Bir renk paleti. Hepsi soluk pastel; koyular da yumuşak, hiçbiri göz yormaz.
/// Ölçüler (WCAG): mürekkep/kâğıt ≥ 7:1, soluk/kâğıt ≥ 3:1 (kenar çubuğunda da).
struct Palette {
    let name: String
    let paper, ink, faint, sidebar, accent, card, fresh, selection: UInt32
    var dark = false
    /// Ayarlar'da adın yanında görünen kısa tanım.
    var note = ""
    /// Arayüz dilinde görünen ad (`name` saklanan anahtardır, değişmez).
    var ad: String { Theme.gorunenAd(name) }
}

/// Yazı tipi ailesinin türü (Ayarlar'da gruplamak için).
enum FontKind: String, CaseIterable {
    case serif = "Tırnaklı"
    case sans = "Tırnaksız"
    case mono = "Daktilo ve eş aralıklı"

    /// Arayüz dilinde görünen ad (rawValue Türkçe anahtardır).
    var ad: String {
        switch self {
        case .serif: return L("Tırnaklı")
        case .sans: return L("Tırnaksız")
        case .mono: return L("Daktilo ve eş aralıklı")
        }
    }
}

/// Yazı tipi seçeneği.
struct FontChoice {
    let title: String
    var kind: FontKind
    /// true: Sagitta ile gelir (Resources/Fonts); false: macOS'ta zaten var.
    var bundled: Bool
    /// Kısa tanım.
    var note: String
    let make: (CGFloat) -> NSFont?

    init(title: String, kind: FontKind = .serif, bundled: Bool = false, note: String = "",
         make: @escaping (CGFloat) -> NSFont?) {
        self.title = title
        self.kind = kind
        self.bundled = bundled
        self.note = note
        self.make = make
    }

    /// Ayarlar'daki grup adı.
    var group: String { bundled ? L("Sagitta ile gelen") : L("Sistem") }

    /// Arayüz dilinde görünen ad (`title` saklanan anahtardır; yalnızca "Daktilo" çevrilir).
    var ad: String { title == "Daktilo" ? L("Daktilo") : title }
}

/// Bismillah satırının Arapça yazı tipi seçeneği.
struct ArabicFontChoice {
    let title: String
    let note: String
    /// Gövde puntosunu alır, kendi oranını uygular.
    let make: (CGFloat) -> NSFont?
}

enum Theme {
    // MARK: - Paletler

    // Adlar UserDefaults'ta saklanır: var olanların adını değiştirme.
    static let palettes: [Palette] = [
        Palette(name: "Adaçayı", paper: 0xEFF0EA, ink: 0x494C4A, faint: 0x828580, sidebar: 0xE6E8E1,
                accent: 0x9D8DB8, card: 0xE8E3EF, fresh: 0x7FA894, selection: 0xDDE5DC,
                note: L("Yeşile çalan sakin gri")),
        Palette(name: "Lavanta", paper: 0xF1EEF5, ink: 0x4C4857, faint: 0x878192, sidebar: 0xE8E4EF,
                accent: 0x9A86C0, card: 0xE3ECE6, fresh: 0x7FA894, selection: 0xE2DBEC,
                note: L("Soluk mor, serin")),
        Palette(name: "Şeftali", paper: 0xF7F0EA, ink: 0x54493F, faint: 0x908277, sidebar: 0xF0E6DD,
                accent: 0xCF9A82, card: 0xEFE3EA, fresh: 0x86AA92, selection: 0xF0E0D4,
                note: L("Sıcak, ten rengi")),
        Palette(name: "Gök", paper: 0xEDF2F5, ink: 0x434D55, faint: 0x7B878F, sidebar: 0xE3EAEF,
                accent: 0x8AA6C6, card: 0xECE7F2, fresh: 0x7FA894, selection: 0xD9E5ED,
                note: L("Açık mavi, ferah")),
        Palette(name: "Kum", paper: 0xF4F0E6, ink: 0x4E4A42, faint: 0x898376, sidebar: 0xECE6D8,
                accent: 0xB39C72, card: 0xE6EBE2, fresh: 0x86A88F, selection: 0xE9E0CC,
                note: L("Bej, kâğıt gibi")),
        Palette(name: "Gül", paper: 0xF6EEF0, ink: 0x524549, faint: 0x908085, sidebar: 0xEFE4E7,
                accent: 0xC48D9C, card: 0xE6ECEA, fresh: 0x85A893, selection: 0xEEDDE2,
                note: L("Kurutulmuş gül")),
        Palette(name: "Nane", paper: 0xEEF4F0, ink: 0x3F4D46, faint: 0x7B8A82, sidebar: 0xE4ECE7,
                accent: 0x86B3A0, card: 0xEDE7F0, fresh: 0x7FA894, selection: 0xD8E8DE,
                note: L("Taze, serin yeşil")),
        Palette(name: "Leylak", paper: 0xF5EFF5, ink: 0x4D4351, faint: 0x8C808F, sidebar: 0xEDE4EE,
                accent: 0xB088B4, card: 0xE5EDE8, fresh: 0x7FA894, selection: 0xEADCEC,
                note: L("Pembeye çalan mor")),
        Palette(name: "Kayısı", paper: 0xFAF1E7, ink: 0x56473A, faint: 0x938372, sidebar: 0xF3E7D9,
                accent: 0xD99B6C, card: 0xE9EEE5, fresh: 0x86AA92, selection: 0xF5E1CC,
                note: L("Güneşli, tatlı turuncu")),
        Palette(name: "Pamuk", paper: 0xF8F7F4, ink: 0x3F4044, faint: 0x89898C, sidebar: 0xF0EFEB,
                accent: 0x9AA0C6, card: 0xEEEAF3, fresh: 0x7FA894, selection: 0xE5E7EF,
                note: L("Neredeyse beyaz, yalın")),
        Palette(name: "Deniz köpüğü", paper: 0xEBF4F3, ink: 0x3C4C4D, faint: 0x778989, sidebar: 0xE1ECEB,
                accent: 0x7EAAB6, card: 0xEFE9F2, fresh: 0x79AA95, selection: 0xD5E8E6,
                note: L("Yeşile çalan açık turkuaz")),
        Palette(name: "Sepya", paper: 0xF5EEDC, ink: 0x4A3F30, faint: 0x8E816A, sidebar: 0xEDE4CD,
                accent: 0xA98B62, card: 0xE7E9DA, fresh: 0x8AA584, selection: 0xEADCBE,
                note: L("Fildişi, eski kitap sayfası")),
        Palette(name: "Berrak", paper: 0xFBFAF7, ink: 0x1F2124, faint: 0x6B6E73, sidebar: 0xF1F0EC,
                accent: 0x6A589C, card: 0xECE8F3, fresh: 0x3F7F63, selection: 0xD7E1F0,
                note: L("Yüksek karşıtlık, yine de sakin")),
        Palette(name: "Gece", paper: 0x2A2C30, ink: 0xD9D5CC, faint: 0x77787A, sidebar: 0x25272B,
                accent: 0xB3A5CC, card: 0x35333E, fresh: 0x8FBFA6, selection: 0x3B4741, dark: true,
                note: L("Koyu gri, ılık mürekkep")),
        Palette(name: "Lacivert gece", paper: 0x1F2633, ink: 0xD7DBE3, faint: 0x737B8A, sidebar: 0x1B212C,
                accent: 0x9FB2D8, card: 0x2A3243, fresh: 0x8FBFA6, selection: 0x33405A, dark: true,
                note: L("Derin lacivert")),
        Palette(name: "Mürekkep", paper: 0x1E2027, ink: 0xDAD5CA, faint: 0x75757A, sidebar: 0x1A1C22,
                accent: 0xC6AC8A, card: 0x2C2D35, fresh: 0x9BBF9F, selection: 0x3A3A44, dark: true,
                note: L("Mürekkep karası, altın varak")),
        Palette(name: "Orman gecesi", paper: 0x1F2924, ink: 0xD5DDD5, faint: 0x6F7D74, sidebar: 0x1B241F,
                accent: 0xAEC59E, card: 0x2A3530, fresh: 0x9CC9A9, selection: 0x2F4339, dark: true,
                note: L("Koyu çam yeşili")),
        Palette(name: "Mor akşam", paper: 0x2A2533, ink: 0xDED6E4, faint: 0x7D7487, sidebar: 0x251F2D,
                accent: 0xC4A8D8, card: 0x372F42, fresh: 0x8FBFA6, selection: 0x443A53, dark: true,
                note: L("Alacakaranlık moru")),
    ]
    static var lightPalettes: [Palette] { palettes.filter { !$0.dark } }
    static var darkPalettes: [Palette] { palettes.filter { $0.dark } }

    static let automatic = "Otomatik"

    /// Saklanan tema adının (palet adı ya da "Otomatik") arayüz dilindeki karşılığı.
    /// Saklama ve karşılaştırma hep Türkçe `name` ile yapılır; bu yalnızca gösterim içindir.
    static func gorunenAd(_ name: String) -> String {
        switch name {
        case automatic: return L("Otomatik")
        case "Adaçayı": return L("Adaçayı")
        case "Lavanta": return L("Lavanta")
        case "Şeftali": return L("Şeftali")
        case "Gök": return L("Gök")
        case "Kum": return L("Kum")
        case "Gül": return L("Gül")
        case "Nane": return L("Nane")
        case "Leylak": return L("Leylak")
        case "Kayısı": return L("Kayısı")
        case "Pamuk": return L("Pamuk")
        case "Deniz köpüğü": return L("Deniz köpüğü")
        case "Sepya": return L("Sepya")
        case "Berrak": return L("Berrak")
        case "Gece": return L("Gece")
        case "Lacivert gece": return L("Lacivert gece")
        case "Mürekkep": return L("Mürekkep")
        case "Orman gecesi": return L("Orman gecesi")
        case "Mor akşam": return L("Mor akşam")
        default: return name
        }
    }

    static var themeName: String {
        get { UserDefaults.standard.string(forKey: "tema") ?? automatic }
        set { UserDefaults.standard.set(newValue, forKey: "tema") }
    }

    /// Otomatik temada sistem açıkken / koyuyken kullanılan paletlerin adları.
    static var autoLightName: String {
        get { UserDefaults.standard.string(forKey: "otomatikAcik") ?? "Adaçayı" }
        set { UserDefaults.standard.set(newValue, forKey: "otomatikAcik") }
    }
    static var autoDarkName: String {
        get { UserDefaults.standard.string(forKey: "otomatikKoyu") ?? "Gece" }
        set { UserDefaults.standard.set(newValue, forKey: "otomatikKoyu") }
    }

    static func palette(named name: String) -> Palette? { palettes.first { $0.name == name } }

    static func palette(for ap: NSAppearance?) -> Palette {
        if themeName == automatic {
            let dark = ap?.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return dark ? (palette(named: autoDarkName) ?? darkPalettes[0])
                        : (palette(named: autoLightName) ?? palettes[0])
        }
        return palette(named: themeName) ?? palettes[0]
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

    // MARK: - Sagitta tipleri

    // Başlıklar UserDefaults'ta saklanır: var olanların adını değiştirme.
    static let fonts: [FontChoice] = {
        Fonts.registerBundled()   // ilk erişimde uygulamayla gelen yazı tiplerini kaydet
        /// Uygulamayla gelen aile; delta, x-yüksekliği farkını dengeleyen punto düzeltmesi.
        func b(_ family: String, _ delta: CGFloat) -> (CGFloat) -> NSFont? {
            { Fonts.regular(family: family, size: $0 + delta) }
        }
        return [
            // Sistem
            FontChoice(title: "Iowan Old Style", note: L("Kitap harfi, sıcak")) { NSFont(name: "IowanOldStyle-Roman", size: $0) },
            FontChoice(title: "Charter", note: L("Sağlam, okunaklı")) { NSFont(name: "Charter-Roman", size: $0) },
            FontChoice(title: "New York", note: L("Apple'ın tırnaklısı")) { s in
                NSFont.systemFont(ofSize: s).fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: s) } },
            FontChoice(title: "Athelas", note: L("İnce, zarif")) { NSFont(name: "Athelas-Regular", size: $0) },
            FontChoice(title: "Palatino", note: L("Klasik")) { NSFont(name: "Palatino-Roman", size: $0) },
            FontChoice(title: "Baskerville", note: L("Geleneksel kitap")) { NSFont(name: "Baskerville", size: $0 + 1) },
            FontChoice(title: "Hoefler Text", note: L("Eski üslup")) { NSFont(name: "HoeflerText-Regular", size: $0) },
            FontChoice(title: "Optima", kind: .sans, note: L("Taş yazıt gibi; ğ, ş, İ başka yazı tipinden gelir")) { NSFont(name: "Optima-Regular", size: $0) },
            FontChoice(title: "Avenir Next", kind: .sans, note: L("Geometrik, temiz")) { NSFont(name: "AvenirNext-Regular", size: $0 - 1) },
            FontChoice(title: "Seravek", kind: .sans, note: L("Yumuşak hümanist")) { NSFont(name: "Seravek", size: $0) },
            FontChoice(title: "Daktilo", kind: .mono, note: "American Typewriter") { NSFont(name: "AmericanTypewriter-Light", size: $0 - 1) },
            FontChoice(title: "SF Mono", kind: .mono, note: L("Eş aralıklı")) { .monospacedSystemFont(ofSize: $0 - 2, weight: .regular) },
            // Sagitta ile gelen (hepsi SIL OFL 1.1, bkz. Resources/Fonts/FONTS.md)
            FontChoice(title: "Literata", bundled: true, note: L("Ekranda uzun okuma için"), make: b("Literata", -0.5)),
            FontChoice(title: "EB Garamond", bundled: true, note: L("Rönesans zarafeti"), make: b("EB Garamond", 1.5)),
            FontChoice(title: "Crimson Pro", bundled: true, note: L("Kitap sayfası, ince"), make: b("Crimson Pro", 1.5)),
            FontChoice(title: "Source Serif", bundled: true, note: L("Dengeli, çağdaş"), make: b("Source Serif 4", -0.5)),
            FontChoice(title: "Lora", bundled: true, note: L("Fırça izli, sıcak"), make: b("Lora", -0.5)),
            FontChoice(title: "Spectral", bundled: true, note: L("Hafif, aydınlık"), make: b("Spectral", -0.5)),
            FontChoice(title: "Newsreader", bundled: true, note: L("Gazete sütunu, sakin"), make: b("Newsreader", 0.5)),
            FontChoice(title: "iA Writer Quattro", kind: .sans, bundled: true, note: L("Yazmaya odaklı, yarı eş aralıklı"),
                       make: b("iA Writer Quattro S", -1.5)),
            FontChoice(title: "IBM Plex Sans", kind: .sans, bundled: true, note: L("Açık, net"), make: b("IBM Plex Sans", -1)),
            FontChoice(title: "Courier Prime", kind: .mono, bundled: true, note: L("Gerçek daktilo harfi"),
                       make: b("Courier Prime", -1)),
            FontChoice(title: "iA Writer Duo", kind: .mono, bundled: true, note: L("İki genişlikli, ferah"),
                       make: b("iA Writer Duo S", -2)),
            FontChoice(title: "iA Writer Mono", kind: .mono, bundled: true, note: L("Eş aralıklı, sade"),
                       make: b("iA Writer Mono S", -2)),
            FontChoice(title: "IBM Plex Mono", kind: .mono, bundled: true, note: L("Eş aralıklı, sıcak"),
                       make: b("IBM Plex Mono", -2)),
        ]
    }()

    static func fontChoice(titled t: String) -> FontChoice? { fonts.first { $0.title == t } }

    /// Seçili yazı tipinin türü (Okur Gözü karşıt yazı tipi seçerken kullanır).
    static var fontKind: FontKind { fontChoice(titled: fontTitle)?.kind ?? .serif }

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
        let choice = fontChoice(titled: fontTitle) ?? fonts[0]
        return choice.make(fontSize) ?? NSFont(name: "IowanOldStyle-Roman", size: fontSize) ?? .systemFont(ofSize: fontSize)
    }

    /// Okur Gözü açıkken gövdede geçici olarak kullanılan yazı tipi (nil: yazarın seçtiği).
    static var readerFontTitle: String?
    static var textFont: NSFont {
        readerFontTitle.flatMap { fontChoice(titled: $0)?.make(fontSize) } ?? bodyFont
    }

    static var cardFont: NSFont {
        let base = bodyFont
        let small = NSFont(descriptor: base.fontDescriptor, size: max(14, base.pointSize - 2.5)) ?? base
        return Fonts.italic(small)
    }

    static var titleFont: NSFont {
        NSFont(descriptor: bodyFont.fontDescriptor, size: 14) ?? .systemFont(ofSize: 13)
    }

    // MARK: - Bismillah yazı tipi

    /// Bismillah satırı için seçenekler; ilki varsayılan.
    static let arabicFonts: [ArabicFontChoice] = [
        ArabicFontChoice(title: "Divani Mushaf", note: L("macOS ile gelir; hat gibi, akıcı")) {
            NSFont(name: "DiwanMishafi", size: $0 * 1.8)
        },
        ArabicFontChoice(title: "Amiri", note: L("Nesih, Bulak matbaası üslubu; tüm harekeler tam; Sagitta ile gelir")) {
            Fonts.registerBundled()
            return NSFont(name: "Amiri-Regular", size: $0 * 1.5)
        },
    ]

    static var arabicFontTitle: String {
        get { UserDefaults.standard.string(forKey: "bismillahYaziTipi") ?? arabicFonts[0].title }
        set { UserDefaults.standard.set(newValue, forKey: "bismillahYaziTipi") }
    }

    static var arabicFont: NSFont {
        let choice = arabicFonts.first { $0.title == arabicFontTitle } ?? arabicFonts[0]
        let s = fontSize * 1.8
        return choice.make(fontSize) ?? NSFont(name: "DiwanMishafi", size: s)
            ?? NSFont(name: "GeezaPro", size: s * 0.9) ?? .systemFont(ofSize: s)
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
        a[.font] = Fonts.italic(small)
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
        return [.font: Fonts.italic(small),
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
