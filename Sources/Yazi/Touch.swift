import Foundation

/// Dokunma sözlüğü (~/Yazilar/.yazi/dokunma.json): yazar fn+Z ile Claude'un bir düzeltmesini
/// geri aldıysa o "şu → bu" çifti bir daha uygulanmaz. Karşılaştırma birebirdir (büyük/küçük harf dahil).
struct TouchPair: Codable, Equatable {
    var from: String
    var to: String
    var title: String { "\(from)  ↛  \(to)" }
}

enum Touch {
    private static var url: URL { Store.shared.meta.appendingPathComponent("dokunma.json") }

    static var all: [TouchPair] = load()

    private static func load() -> [TouchPair] {
        guard let d = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([TouchPair].self, from: d)) ?? []
    }

    private static func save() {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        if let d = try? e.encode(all) { try? d.write(to: url, options: .atomic) }
    }

    static func contains(_ from: String, _ to: String) -> Bool {
        all.contains { $0.from == from && $0.to == to }
    }

    /// Geri alınan düzeltmelerden çiftleri ekler. Uzun ya da satır atlayan parçalar alınmaz.
    static func add(_ pairs: [TouchPair]) {
        var changed = false
        for p in pairs {
            let f = p.from.trimmingCharacters(in: .whitespaces), t = p.to.trimmingCharacters(in: .whitespaces)
            guard !f.isEmpty, !t.isEmpty, f != t, f.count <= 60, t.count <= 60,
                  !p.from.contains("\n"), !p.to.contains("\n"), !contains(p.from, p.to) else { continue }
            all.append(p)
            changed = true
        }
        guard changed else { return }
        if all.count > 400 { all.removeFirst(all.count - 400) }
        save()
    }

    static func remove(at i: Int) {
        guard all.indices.contains(i) else { return }
        all.remove(at: i)
        save()
    }
}

/// Her yazının "son bakılan hâli" (~/Yazilar/.yazi/baselines/<ad>): çökme ya da çıkışta zaman
/// aşımı olsa da düzeltilmemiş kısım bir sonraki açılışta yine düzeltilir.
enum Baselines {
    private static var dir: URL { Store.shared.meta.appendingPathComponent("baselines") }
    private static var made = false

    private static func file(_ doc: URL) -> URL { dir.appendingPathComponent(doc.lastPathComponent) }

    static func load(for doc: URL) -> String? {
        try? String(contentsOf: file(doc), encoding: .utf8)
    }

    static func save(_ text: String, for doc: URL) {
        if !made {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            made = true
        }
        try? text.write(to: file(doc), atomically: true, encoding: .utf8)
    }
}
