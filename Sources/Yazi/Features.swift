import AppKit

/// Açılıp kapanabilen özellikler (Sagitta → Özellikler). Daktilo zili dışında hepsi varsayılan olarak açık.
enum Feature: String, CaseIterable {
    // Düzeltme hattı
    case dokunma, hizliNot, turEsigi, ilhamOnbellek
    // Okuma ve gözden geçirme
    case iskelet, okurGozu, sesliOkuma, yanki, kesikler, derinOkuma
    // Ritüel ve atmosfer
    case yarinSatiri, esik, temmet, sayoZili, yaprak, vakitIsigi, murekkepIzi

    var title: String {
        switch self {
        case .dokunma: return L("Dokunma sözlüğü (fn Z ile geri alınanı bir daha düzeltme)")
        case .hizliNot: return L("Hızlı notlar  ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧")
        case .turEsigi: return L("Akıllı tur (yeterli yeni metin birikince düzelt)")
        case .ilhamOnbellek: return L("İlham önbelleği (metin değişmediyse aynı ilham)")
        case .iskelet: return L("İskelet  fn O")
        case .okurGozu: return L("Okur Gözü  fn R")
        case .sesliOkuma: return L("Sesli okuma  fn B")
        case .yanki: return L("Yankı haritası (Okur Gözü'nde tekrarlar)")
        case .kesikler: return L("Kesikler defteri (uzun silmeler saklanır)")
        case .derinOkuma: return L("Derin okuma kendiliğinden (yarım dakika dokunmayınca)")
        case .yarinSatiri: return L("Yarın için tek satır (kapanışta)")
        case .esik: return L("Eşik (açılış ritüeli)")
        case .temmet: return L("Temmet (bitiş satırı)")
        case .sayoZili: return L("Satır sonu zili ve şaryo sesi")
        case .yaprak: return L("Yaprak (İleri modda sayfa hissi)")
        case .vakitIsigi: return L("Vakit ışığı (tema gün boyu kayar)")
        case .murekkepIzi: return L("Mürekkep izi (kenar çubuğunda günlük leke)")
        }
    }

    /// Menüde grup başlıkları için.
    static let groups: [(String, [Feature])] = [
        (L("Düzeltme"), [.dokunma, .hizliNot, .turEsigi, .ilhamOnbellek]),
        (L("Okuma"), [.iskelet, .okurGozu, .sesliOkuma, .yanki, .kesikler, .derinOkuma]),
        (L("Ritüel ve atmosfer"), [.yarinSatiri, .esik, .temmet, .sayoZili, .yaprak, .vakitIsigi, .murekkepIzi]),
    ]

    /// Varsayılan durum (sadelik, v1.1): düzeltme hattı ve Okur Gözü açık; ritüeller, görsel süsler
    /// ve öbür okuma araçları kapalı gelir, isteyen Özellikler'den açar.
    var defaultOn: Bool {
        switch self {
        case .dokunma, .hizliNot, .turEsigi, .ilhamOnbellek, .okurGozu: return true
        default: return false
        }
    }

    var isOn: Bool {
        get { UserDefaults.standard.object(forKey: "ozellik." + rawValue) as? Bool ?? defaultOn }
        nonmutating set {
            UserDefaults.standard.set(newValue, forKey: "ozellik." + rawValue)
            NotificationCenter.default.post(name: Feature.changed, object: self)
        }
    }

    static let changed = Notification.Name("YaziOzellikDegisti")
}
