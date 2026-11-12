import Foundation

/// Daktilo modu notları: yazar geri dönemediği için önceki metinde yapmak istediği
/// değişikliği ⟦ … ⟧ arasına yazar. Düzeltme zamanı gelince Claude bunları uygular,
/// notlar metinden silinir.
enum Notes {
    static let open = "⟦"
    static let close = "⟧"
    static let openChar: unichar = 0x27E6
    static let closeChar: unichar = 0x27E7

    static func isMarker(_ c: unichar) -> Bool { c == openChar || c == closeChar }

    /// Kapanmış notlar (baştan sona) ve varsa hâlâ açık olan not.
    static func scan(_ ns: NSString) -> (closed: [NSRange], open: NSRange?) {
        var closed: [NSRange] = []
        var start: Int? = nil
        for i in 0..<ns.length {
            let c = ns.character(at: i)
            if c == openChar {
                if start == nil { start = i }
            } else if c == closeChar, let o = start {
                closed.append(NSRange(location: o, length: i - o + 1))
                start = nil
            }
        }
        return (closed, start.map { NSRange(location: $0, length: ns.length - $0) })
    }

    static func has(_ s: String) -> Bool { s.contains(open) }

    /// `loc` konumu açık bir notun içinde mi?
    static func isOpen(_ ns: NSString, at loc: Int) -> Bool {
        guard loc > 0 else { return false }
        let r = NSRange(location: 0, length: min(loc, ns.length))
        let o = ns.range(of: open, options: [.literal, .backwards], range: r)
        guard o.location != NSNotFound else { return false }
        let c = ns.range(of: close, options: [.literal, .backwards], range: r)
        return c.location == NSNotFound || c.location < o.location
    }

    /// Claude'un yanıtı: {"degisiklikler":[{"bul":"…","yerine":"…"}]}
    static func json(_ t: String) -> [String: Any] {
        guard let a = t.firstIndex(of: "{"), let b = t.lastIndex(of: "}"), a < b,
              let data = String(t[a...b]).data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return obj
    }

    static func parse(_ obj: [String: Any]) -> [(bul: String, yerine: String)] {
        guard let list = obj["degisiklikler"] as? [[String: Any]] else { return [] }
        return list.prefix(30).compactMap { d in
            guard let bul = d["bul"] as? String, !bul.isEmpty, bul.count <= 3000,
                  !bul.contains(open), !bul.contains(close) else { return nil }
            let yerine = (d["yerine"] as? String ?? "")
                .replacingOccurrences(of: open, with: "").replacingOccurrences(of: close, with: "")
            return bul == yerine ? nil : (bul, yerine)
        }
    }

    /// Notların silinmesi + istenen düzenlemeler, sondan başa sıralı `Change` listesi olarak.
    /// `sent`: Claude'a gönderilen notların metni (o arada yazılan yeni notlara dokunulmaz).
    static func changes(edits: [(bul: String, yerine: String)], sent: [String], in text: String) -> [Change] {
        let ns = text as NSString
        let all = scan(ns)
        let blocked = all.closed + (all.open.map { [$0] } ?? [])

        // Gönderilen notların şimdiki yerleri (sondan başa).
        var targets: [(NSRange, String)] = []
        var end = ns.length
        for n in sent.reversed() {
            let r = ns.range(of: n, options: [.literal, .backwards], range: NSRange(location: 0, length: end))
            guard r.location != NSNotFound else { continue }
            targets.append((widenForSpace(r, in: ns), ""))
            end = r.location
        }
        guard let limit = targets.first?.0.upperBound else { return [] }

        func free(_ r: NSRange) -> Bool {
            !blocked.contains { NSIntersectionRange($0, r).length > 0 || $0.contains(r.location) } &&
            !targets.contains { NSIntersectionRange($0.0, r).length > 0 }
        }

        // Her düzenleme: notlardan önceki, notların dışındaki en yakın eşleşme.
        for e in edits {
            for opts: NSString.CompareOptions in [[.literal, .backwards], [.backwards, .caseInsensitive, .diacriticInsensitive]] {
                var hi = limit
                var found: NSRange? = nil
                while hi > 0 {
                    let r = ns.range(of: e.bul, options: opts, range: NSRange(location: 0, length: hi))
                    if r.location == NSNotFound { break }
                    if free(r) { found = r; break }
                    hi = r.upperBound - 1
                }
                if let r = found { targets.append((r, e.yerine)); break }
            }
        }

        // Sondan başa uygula; öncesi bağlamı özgün metinden, sonrası değişmiş metinden.
        let sorted = targets.sorted { $0.0.location > $1.0.location }
        let m = NSMutableString(string: text)
        var out: [Change] = []
        var floor = Int.max
        for (i, (r, to)) in sorted.enumerated() where r.upperBound <= floor {
            let bS = max(0, r.location - Diff.contextLength)
            let before = m.substring(with: NSRange(location: bS, length: r.location - bS))
            let from = m.substring(with: r)
            m.replaceCharacters(in: r, with: to)
            let aS = r.location + (to as NSString).length
            let after = m.substring(with: NSRange(location: aS, length: min(Diff.contextLength, m.length - aS)))
            out.append(Change(before: before, from: from, to: to, after: after, hint: r.location, id: i))
            floor = r.location
        }
        return out
    }

    /// Not silinince iki boşluk yan yana kalmasın.
    private static func widenForSpace(_ r: NSRange, in ns: NSString) -> NSRange {
        let a = r.upperBound
        guard a < ns.length, ns.character(at: a) == 32 else { return r }
        let b = r.location == 0 ? 10 : ns.character(at: r.location - 1)
        return (b == 32 || b == 10) ? NSRange(location: r.location, length: r.length + 1) : r
    }
}
