import Foundation

/// Diller. İki ayrı seçim var:
/// - Arayüz dili (menüler, ayarlar, kılavuz): `Dil.arayuz`, değişince uygulama yeniden başlar.
/// - Yazı dili (Claude neyi, hangi kurallarla düzeltir): `Dil.yazi`, hemen geçerli.
///
/// Çeviri: kaynak metin Türkçedir ve anahtar da odur. `L("Ayarlar")` arayüz dili Türkçe değilse
/// Resources/Lang/<dil>.json içinde "Ayarlar" anahtarını arar; yoksa Türkçesini döndürür.
/// Değişken içeren metinler biçim dizesiyle yazılır: `L("“%@” kestirmesi eksik", ad)`.
enum Dil: String, CaseIterable {
    case tr, az, en

    /// Kendi dilinde adı (seçim listelerinde).
    var ad: String {
        switch self {
        case .tr: return "Türkçe"
        case .az: return "Azərbaycanca"
        case .en: return "English"
        }
    }

    var locale: Locale {
        switch self {
        case .tr: return Locale(identifier: "tr_TR")
        case .az: return Locale(identifier: "az_AZ")
        case .en: return Locale(identifier: "en_US")
        }
    }

    static let arayuzKey = "arayuzDili"
    static let yaziKey = "yaziDili"

    /// Sistem dillerinden ilk uyan; hiçbiri değilse İngilizce. Eski kurulumda (ayar yok,
    /// kurulum tamam) Türkçe kalır.
    static var sistem: Dil {
        if UserDefaults.standard.bool(forKey: "kurulumTamam") { return .tr }
        for id in Locale.preferredLanguages {
            let kod = String(id.prefix(2))
            if let d = Dil(rawValue: kod) { return d }
        }
        return .en
    }

    /// Bu oturumda geçerli arayüz dili (açılışta bir kez okunur; değişince yeniden başlatılır).
    static let arayuz: Dil = {
        if let s = UserDefaults.standard.string(forKey: arayuzKey), let d = Dil(rawValue: s) { return d }
        return sistem
    }()

    /// Ayarlarda seçili arayüz dili (yeniden başlatmayı bekleyen seçim dahil).
    static var seciliArayuz: Dil {
        get { UserDefaults.standard.string(forKey: arayuzKey).flatMap(Dil.init(rawValue:)) ?? arayuz }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: arayuzKey) }
    }

    /// Yazı dili: Claude'un düzeltme dili. Seçilmemişse arayüz diliyle aynı.
    static var yazi: Dil {
        get { UserDefaults.standard.string(forKey: yaziKey).flatMap(Dil.init(rawValue:)) ?? arayuz }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: yaziKey)
            NotificationCenter.default.post(name: degisti, object: nil)
        }
    }

    static let degisti = Notification.Name("SagittaYaziDiliDegisti")

    // MARK: - Çeviri tablosu

    fileprivate static let tablo: [String: String] = {
        guard arayuz != .tr, let u = kaynak("Lang/\(arayuz.rawValue).json"),
              let data = try? Data(contentsOf: u),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return [:] }
        return obj
    }()

    /// Paketteki ya da (swift run ile) kaynak ağacındaki Resources/<yol>.
    static func kaynak(_ yol: String) -> URL? {
        let fm = FileManager.default
        if let u = Bundle.main.resourceURL?.appendingPathComponent(yol), fm.fileExists(atPath: u.path) { return u }
        var dir = Bundle.main.executableURL?.deletingLastPathComponent()
        for _ in 0..<6 {
            guard let d = dir else { break }
            let u = d.appendingPathComponent("Resources/\(yol)")
            if fm.fileExists(atPath: u.path) { return u }
            dir = d.deletingLastPathComponent()
        }
        return nil
    }
}

/// Arayüz metnini çevirir. Anahtar Türkçe kaynak metindir; çevirisi yoksa kendisi döner.
func L(_ tr: String) -> String {
    Dil.tablo[tr] ?? tr
}

/// Biçim dizeli çeviri: `L("%d kelime", n)`, `L("“%@” bulunamadı", ad)`.
func L(_ tr: String, _ args: CVarArg...) -> String {
    String(format: Dil.tablo[tr] ?? tr, locale: Dil.arayuz.locale, arguments: args)
}
