import Foundation

/// Paketler: bir arada açılıp kapanan, kişisel tercihe bağlı öğe grupları (Ayarlar → Paketler).
/// Özelliklerden farkı: bir paket birden çok yere dokunur ve kurulumda sorulur. İleride başka
/// paketler de buraya eklenir.
enum Paket: String, CaseIterable {
    /// Bismillah ile açılan yazılar, dinî kalıplar ve kısaltmalar, Temmet'te hicri tarih, Arapça yazı tipi.
    case dini

    var title: String {
        switch self {
        case .dini: return L("Dinî paket")
        }
    }

    var detail: String {
        switch self {
        case .dini: return L("Yeni yazılar bismillah ile açılır; inşallah, selamün aleyküm gibi kalıplar doğru yazılır, /sav, /ra gibi kısaltmalar açılır; bitiş satırında hicri tarih yer alır.")
        }
    }

    private var key: String { "paket." + rawValue }

    /// Varsayılan kapalı. Paketlerden önce kurulmuş Sagitta'da (kurulum tamam, paket hiç seçilmemiş)
    /// dinî öğeler zaten açıktı: orada açık sayılır ki kimsenin alışkanlığı bozulmasın.
    var isOn: Bool {
        get {
            let d = UserDefaults.standard
            if let v = d.object(forKey: key) as? Bool { return v }
            return self == .dini && d.bool(forKey: "kurulumTamam")
        }
        nonmutating set {
            UserDefaults.standard.set(newValue, forKey: key)
            NotificationCenter.default.post(name: Paket.changed, object: self)
        }
    }

    static let changed = Notification.Name("YaziPaketDegisti")
}
