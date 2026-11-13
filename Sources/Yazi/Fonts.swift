import AppKit
import CoreText

/// Uygulamayla gelen yazı tipleri (Resources/Fonts, hepsi SIL OFL 1.1; bkz. FONTS.md).
/// Yalnızca bu süreç için kaydedilir; sisteme kurulmaz, başka uygulamalarda görünmez.
enum Fonts {
    /// İlk çağrıda bir kez çalışır; sonraki çağrılar bir şey yapmaz.
    /// Theme.fonts ve Theme.arabicFont ilk erişimde bunu kendisi çağırır.
    static func registerBundled() { _ = registered }

    /// Kaydedilen dosya sayısı (tanı için).
    static var count: Int { registered }

    private static let registered: Int = {
        guard let dir = Bundle.main.resourceURL?.appendingPathComponent("Fonts"),
              let walker = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil) else { return 0 }
        var n = 0
        for case let url as URL in walker where ["ttf", "otf"].contains(url.pathExtension.lowercased()) {
            var err: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &err) {
                n += 1
            } else if let e = err?.takeRetainedValue(),
                      CFErrorGetCode(e) != CTFontManagerError.alreadyRegistered.rawValue {
                NSLog("Sagitta: yazı tipi kaydedilemedi: %@ (%@)", url.lastPathComponent, e.localizedDescription)
            }
        }
        return n
    }()

    /// Aileden düz (roman, normal kalınlık) yüz. Değişken yazı tiplerinde varsayılan örnek 400'dür.
    static func regular(family: String, size: CGFloat) -> NSFont? {
        registerBundled()
        let fm = NSFontManager.shared
        if let f = fm.font(withFamily: family, traits: [], weight: 5, size: size),
           !fm.traits(of: f).contains(.italicFontMask) { return f }
        let d = NSFontDescriptor(fontAttributes: [.family: family, .face: "Regular"])
        return NSFont(descriptor: d, size: size)
    }

    /// Bir yazı tipinin italiği: önce NSFontManager (gerçek italik yüzü bulur),
    /// olmazsa aynı ailenin "Italic" yüzü; ikisi de yoksa olduğu gibi.
    static func italic(_ font: NSFont) -> NSFont {
        let fm = NSFontManager.shared
        let conv = fm.convert(font, toHaveTrait: .italicFontMask)
        if fm.traits(of: conv).contains(.italicFontMask) { return conv }
        if let fam = font.familyName {
            let d = NSFontDescriptor(fontAttributes: [.family: fam, .face: "Italic"])
            if let f = NSFont(descriptor: d, size: font.pointSize),
               fm.traits(of: f).contains(.italicFontMask) { return f }
        }
        return conv
    }
}
