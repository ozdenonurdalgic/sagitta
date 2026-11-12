import Foundation

/// Yazarın notlarla tanımladığı kalıcı kurallar (~/Yazilar/.yazi/kurallar.json).
/// - Değiştirme kuralı ("/bs" → "Bismillahirrahmanirrahim"): uygulama kendisi yapar, token harcamaz.
/// - Genel kural ("ki'leri ayrı yaz"): düzeltme turunda Claude'a ek talimat olarak gider.
/// Kurallar yalnızca henüz kontrol edilmemiş (yeni yazılan) metne uygulanır.
struct Rule: Codable, Equatable {
    var bul: String?
    var yerine: String?
    var kural: String?

    var isReplacement: Bool { !(bul ?? "").isEmpty }
    var title: String {
        isReplacement ? "\(bul!)  →  \(yerine ?? "")" : (kural ?? "")
    }
}

enum Rules {
    private static var url: URL { Store.shared.meta.appendingPathComponent("kurallar.json") }

    static var all: [Rule] = load()

    private static func load() -> [Rule] {
        guard let d = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Rule].self, from: d)) ?? []
    }

    private static func save() {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        if let d = try? e.encode(all) { try? d.write(to: url, options: .atomic) }
    }

    /// Yeni kural ekler; aynı tetikleyici varsa günceller. Eklenenleri döndürür.
    @discardableResult
    static func add(_ new: [Rule]) -> [Rule] {
        var added: [Rule] = []
        for var r in new.prefix(10) {
            if r.isReplacement {
                r.bul = r.bul!.trimmingCharacters(in: .whitespaces)
                r.kural = nil
                guard !r.bul!.isEmpty, r.bul!.count <= 60, (r.yerine ?? "").count <= 2000 else { continue }
                all.removeAll { $0.bul == r.bul }
            } else {
                guard let k = r.kural?.trimmingCharacters(in: .whitespacesAndNewlines), !k.isEmpty, k.count <= 300 else { continue }
                r = Rule(bul: nil, yerine: nil, kural: k)
                if all.contains(r) { continue }
            }
            all.append(r)
            added.append(r)
        }
        if all.count > 60 { all.removeFirst(all.count - 60) }
        save()
        return added
    }

    static func remove(at i: Int) {
        guard all.indices.contains(i) else { return }
        all.remove(at: i)
        save()
    }

    static func parse(_ obj: [String: Any]) -> [Rule] {
        guard let list = obj["kurallar"] as? [[String: Any]] else { return [] }
        return list.compactMap { d in
            let bul = d["bul"] as? String, yerine = d["yerine"] as? String, kural = d["kural"] as? String
            if let bul, !bul.isEmpty { return Rule(bul: bul, yerine: yerine ?? "", kural: nil) }
            if let kural, !kural.isEmpty { return Rule(bul: nil, yerine: nil, kural: kural) }
            return nil
        }
    }

    /// Değiştirme kurallarını uygular (tetikleyici harf/rakamla bitişik değilse).
    static func apply(to s: String) -> String {
        var out = s
        for r in all where r.isReplacement {
            let pat = "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: r.bul!) + "(?![\\p{L}\\p{N}])"
            guard let re = try? NSRegularExpression(pattern: pat) else { continue }
            out = re.stringByReplacingMatches(in: out, range: NSRange(location: 0, length: (out as NSString).length),
                                              withTemplate: NSRegularExpression.escapedTemplate(for: r.yerine ?? ""))
        }
        return out
    }

    /// Düzeltme promptuna eklenecek genel kurallar.
    static var promptSuffix: String {
        let g = all.compactMap { $0.isReplacement ? nil : $0.kural }
        guard !g.isEmpty else { return "" }
        return "\nYazarın kendi kuralları (bunlara da uy):\n" + g.map { "- \($0)" }.joined(separator: "\n")
    }
}
