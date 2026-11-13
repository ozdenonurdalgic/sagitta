import AppKit

/// Açılıp kapanabilen özellikler (Yazı → Özellikler). Daktilo zili dışında hepsi varsayılan olarak açık.
enum Feature: String, CaseIterable {
    // Düzeltme hattı
    case dokunma, hizliNot, kaliplar, turEsigi, ilhamOnbellek
    // Okuma ve gözden geçirme
    case iskelet, okurGozu, sesliOkuma, yanki, kesikler
    // Ritüel ve atmosfer
    case yarinSatiri, esik, temmet, sayoZili, yaprak, vakitIsigi, murekkepIzi

    var title: String {
        switch self {
        case .dokunma: return "Dokunma sözlüğü (fn Z ile geri alınanı bir daha düzeltme)"
        case .hizliNot: return "Hızlı notlar  ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧"
        case .kaliplar: return "Dinî kalıplar ve hazır kısaltmalar"
        case .turEsigi: return "Akıllı tur (yeterli yeni metin birikince düzelt)"
        case .ilhamOnbellek: return "İlham önbelleği (metin değişmediyse aynı ilham)"
        case .iskelet: return "İskelet  fn O"
        case .okurGozu: return "Okur Gözü  fn R"
        case .sesliOkuma: return "Sesli okuma  fn B"
        case .yanki: return "Yankı haritası (Okur Gözü'nde tekrarlar)"
        case .kesikler: return "Kesikler defteri (uzun silmeler saklanır)"
        case .yarinSatiri: return "Yarın için tek satır (kapanışta)"
        case .esik: return "Eşik (açılış ritüeli)"
        case .temmet: return "Temmet (bitiş satırı)"
        case .sayoZili: return "Daktilo zili ve şaryo sesi"
        case .yaprak: return "Yaprak (daktiloda sayfa hissi)"
        case .vakitIsigi: return "Vakit ışığı (tema gün boyu kayar)"
        case .murekkepIzi: return "Mürekkep izi (kenar çubuğunda günlük leke)"
        }
    }

    /// Menüde grup başlıkları için.
    static let groups: [(String, [Feature])] = [
        ("Düzeltme", [.dokunma, .hizliNot, .kaliplar, .turEsigi, .ilhamOnbellek]),
        ("Okuma", [.iskelet, .okurGozu, .sesliOkuma, .yanki, .kesikler]),
        ("Ritüel ve atmosfer", [.yarinSatiri, .esik, .temmet, .sayoZili, .yaprak, .vakitIsigi, .murekkepIzi]),
    ]

    /// Varsayılan durum (sadelik, v1.1): düzeltme hattı ve Okur Gözü açık; ritüeller, görsel süsler
    /// ve öbür okuma araçları kapalı gelir, isteyen Özellikler'den açar.
    var defaultOn: Bool {
        switch self {
        case .dokunma, .hizliNot, .kaliplar, .turEsigi, .ilhamOnbellek, .okurGozu: return true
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
