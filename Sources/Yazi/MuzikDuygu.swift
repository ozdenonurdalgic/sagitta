import Foundation

/// Müziğin ruh hâli. Otomatik modda son dakikada yazılandan yerel bir sözlükle tahmin edilir
/// (isteğe bağlı: Claude haiku). Saf mantık; sınama: scripts/test/muzik_test.swift.
enum Duygu: String, CaseIterable {
    case sakin, huzunlu, umutlu, coskulu, gergin

    var baslik: String {
        switch self {
        case .sakin: return "Sakin"
        case .huzunlu: return "Hüzünlü"
        case .umutlu: return "Umutlu"
        case .coskulu: return "Coşkulu"
        case .gergin: return "Derin, gergin"
        }
    }

    /// Kelime kökleri (sadeleştirilmiş: küçük harf, Türkçe harfler ASCII'ye). Kelimenin başı köke uyarsa sayılır.
    static let sozluk: [Duygu: [String]] = [
        .huzunlu: ["huzun", "uzgun", "uzul", "agla", "gozyas", "kayip", "kaybet", "olum", "oldu ", "vefat", "yalniz",
                   "ozle", "hasret", "keder", "veda", "ayrilik", "ayril", "gitti", "karanlik", "soguk", "yorgun",
                   "kirik", "kirgin", "pisman", "eksik", "bos ", "sessizce", "yitir", "matem", "aci ", "acili", "yas ",
                   "garip", "gurbet", "sizla", "inle", "sold", "hazan", "son kez", "artik yok", "keske"],
        .umutlu: ["umut", "yarin", "sabah", "gunes", "isik", "bahar", "cicek", "filiz", "basla", "yeni", "insallah",
                  "dua", "sukur", "elhamdulillah", "rahmet", "sefkat", "sevgi", "sev", "tebessum", "guven", "inan",
                  "kavus", "doga", "tohum", "sifa", "kurtul", "aydin", "safak", "nur ", "nurlu", "bereket", "hayir"],
        .coskulu: ["mutlu", "sevin", "gul", "kahkaha", "cos", "dans", "sarki", "heyecan", "harika", "muhtesem",
                   "kos", "ucu", "ucmak", "kutla", "bayram", "dugun", "zafer", "kazan", "eglen", "oyun", "hizli",
                   "parla", "yasasin", "bravo", "super", "mukemmel", "neses", "nesel", "canli", "atesli"],
        .sakin: ["sessiz", "huzur", "deniz", "ruzgar", "yavas", "dinlen", "sukun", "nefes", "agac", "bulut", "dere",
                 "orman", "cay", "kahve", "kitap", "pencere", "yagmur", "kar ", "aksam", "sakin", "dingin", "durgun",
                 "uyku", "ruya", "hafif", "ilik", "yumusak", "sukunet", "tefekkur", "zikir", "kuran", "namaz"],
        .gergin: ["korku", "kork", "kaygi", "endise", "ofke", "kizgin", "kizdi", "sinir", "savas", "tehlike", "gergin",
                  "kavga", "bagir", "panik", "kac", "titre", "zulum", "kan ", "kanli", "dusman", "tehdit", "felaket",
                  "kriz", "baski", "ihanet", "yalan", "nefret", "isyan", "firtina", "deprem", "carpis", "gizem"],
    ]

    /// Metinden ruh hâli; yeterli işaret yoksa nil (müzik olduğu gibi kalır).
    static func tahmin(_ metin: String) -> Duygu? {
        let puan = puanlar(metin)
        guard let (d, p) = puan.max(by: { $0.value < $1.value }), p >= 2 else { return nil }
        // Berabere en yüksekler varsa karar verme.
        if puan.values.filter({ $0 == p }).count > 1 { return nil }
        return d
    }

    static func puanlar(_ metin: String) -> [Duygu: Double] {
        // sadelestir çıktısı tümüyle ASCII: bayt ofsetleri karakter ofsetidir.
        let u = Array((" " + sadelestir(metin) + " ").utf8)
        var puan: [Duygu: Double] = [:]
        var basla: [Int] = []
        for i in 1..<u.count where u[i] != 32 && u[i - 1] == 32 { basla.append(i) }
        for (d, kokler) in sozluk {
            let kb = kokler.map { Array($0.utf8) }
            var n = 0.0
            for b in basla {
                for k in kb where b + k.count <= u.count {
                    if u[b..<(b + k.count)].elementsEqual(k) { n += 1; break }
                }
            }
            if n > 0 { puan[d] = n }
        }
        // Noktalama da bir ipucu: ünlemler coşku, üç nokta hüzün, soru işaretleri gerginlik.
        let unlem = Double(metin.filter { $0 == "!" }.count)
        if unlem >= 2 { puan[.coskulu, default: 0] += min(2, unlem / 2) }
        let ucNokta = Double(metin.components(separatedBy: "...").count - 1 + metin.filter { $0 == "…" }.count)
        if ucNokta >= 2 { puan[.huzunlu, default: 0] += 1 }
        return puan
    }

    /// Küçük harf, Türkçe harfler ASCII'ye; harf ve boşluk dışı karakterler boşluk.
    static func sadelestir(_ s: String) -> String {
        var out = ""
        out.reserveCapacity(s.count)
        for ch in s.lowercased(with: Locale(identifier: "tr_TR")) {
            switch ch {
            case "ç": out.append("c")
            case "ğ": out.append("g")
            case "ı", "i", "î": out.append("i")
            case "ö": out.append("o")
            case "ş": out.append("s")
            case "ü", "û": out.append("u")
            case "â": out.append("a")
            default:
                if ch.isASCII, ch.isLetter { out.append(ch) } else { out.append(" ") }
            }
        }
        return out
    }
}

/// Son dakikanın yazısı: zaman damgalı karakterler. Yazma hızı ve duygu buradan.
struct YazmaIzi {
    private(set) var olaylar: [(t: TimeInterval, ch: Character)] = []
    let pencere: TimeInterval = 60

    mutating func ekle(_ s: String, t: TimeInterval) {
        for ch in s { olaylar.append((t, ch)) }
        kirp(t)
    }

    mutating func sil(t: TimeInterval) {
        if !olaylar.isEmpty { olaylar.removeLast() }
        kirp(t)
    }

    mutating func kirp(_ t: TimeInterval) {
        if let i = olaylar.firstIndex(where: { $0.t >= t - pencere }) { olaylar.removeFirst(i) }
        else { olaylar.removeAll() }
    }

    /// Son dakikada dakikada karakter.
    func hiz(t: TimeInterval) -> Double { Double(olaylar.filter { $0.t >= t - pencere }.count) * 60 / pencere }

    var metin: String { String(olaylar.map(\.ch)) }

    /// Yazma hızından enerji (0…1): ~20 kar/dk altı durgun, ~260 üstü dolu.
    static func enerji(hiz: Double) -> Double { max(0, min(1, (hiz - 20) / 240)) }
}
