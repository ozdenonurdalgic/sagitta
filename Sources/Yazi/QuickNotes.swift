import Foundation

/// Hızlı notlar: Claude'a gitmeden uygulamanın kendisinin işlediği kısa notlar.
///   ⟦x⟧  nottan önceki son kelimeyi siler
///   ⟦xx⟧ nottan önceki son cümleyi siler
///   ⟦p⟧  notun yerinde paragraf açar
///   ⟦?⟧  "buraya dön" işareti: metinde kalır, Claude'a hiç gitmez
/// Not içeriği boşluklardan arındırılıp büyük/küçük harfe bakılmadan karşılaştırılır.
enum QuickNotes {
    enum Kind { case word, sentence, paragraph, marker }

    static func kind(of note: NSRange, in ns: NSString) -> Kind? {
        guard note.length >= 2 else { return nil }
        let inner = ns.substring(with: NSRange(location: note.location + 1, length: note.length - 2))
        switch inner.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "x": return .word
        case "xx": return .sentence
        case "p": return .paragraph
        case "?": return .marker
        default: return nil
        }
    }

    /// Metindeki "buraya dön" işaretleri.
    static func markers(_ ns: NSString) -> [NSRange] {
        Notes.scan(ns).closed.filter { kind(of: $0, in: ns) == .marker }
    }

    /// Düzeltme turunu bekleten notlar var mı? (⟦?⟧ bekletmez.)
    static func blocking(_ s: String, quick: Bool) -> Bool {
        guard Notes.has(s) else { return false }
        guard quick else { return true }
        let ns = s as NSString
        let all = Notes.scan(ns)
        return all.open != nil || all.closed.contains { kind(of: $0, in: ns) != .marker }
    }

    /// Claude'a gidecek notlar: hızlı notlar hariç.
    static func forClaude(_ ns: NSString, quick: Bool) -> [NSRange] {
        let closed = Notes.scan(ns).closed
        return quick ? closed.filter { kind(of: $0, in: ns) == nil } : closed
    }

    // MARK: - Yerel uygulama

    private static func isSpace(_ c: unichar) -> Bool { c == 32 || c == 9 }
    private static func isWS(_ c: unichar) -> Bool { c == 32 || c == 9 || c == 10 || c == 13 }
    private static func isAlnum(_ c: unichar) -> Bool {
        guard let u = UnicodeScalar(c) else { return true }   // vekil çifti: harf say
        return CharacterSet.alphanumerics.contains(u)
    }
    private static let closers: Set<unichar> = Set("\"'”’)»".utf16)

    /// ⟦x⟧ ⟦xx⟧ ⟦p⟧ notlarının etkisi + notların silinmesi, sondan başa sıralı `Change` listesi.
    /// Not silmeleri ayrı `Change`dir; böylece fn+Z silinen kelimeyi geri getirir, notu getirmez.
    static func changes(in text: String, protect: Int) -> [Change] {
        let ns = text as NSString
        let len = ns.length
        let closed = Notes.scan(ns).closed
        var targets: [(NSRange, String)] = []
        var prevEnd = protect
        for n in closed {
            defer { prevEnd = max(prevEnd, n.upperBound) }
            guard let k = kind(of: n, in: ns), k != .marker else { continue }
            let floor = max(protect, prevEnd)
            let after: unichar? = n.upperBound < len ? ns.character(at: n.upperBound) : nil

            if k == .paragraph {
                var ps = n.location
                while ps > floor && isSpace(ns.character(at: ps - 1)) { ps -= 1 }
                var pe = n.upperBound
                while pe < len && isSpace(ns.character(at: pe)) { pe += 1 }
                targets.append((NSRange(location: ps, length: n.location - ps), "\n"))
                targets.append((NSRange(location: n.location, length: pe - n.location), ""))
                continue
            }

            // Silinecek parçanın sonu: nottan önceki boşluklar atlanır.
            var e = n.location
            while e > floor && isSpace(ns.character(at: e - 1)) { e -= 1 }
            var ws = e
            if k == .word {
                while ws > floor, !isWS(ns.character(at: ws - 1)), !Notes.isMarker(ns.character(at: ws - 1)) { ws -= 1 }
            } else {
                var t = e
                while t > floor, closers.contains(ns.character(at: t - 1))
                        || (Diff.terminators.contains(ns.character(at: t - 1)) && ns.character(at: t - 1) != 10) { t -= 1 }
                ws = t
                while ws > floor, !Diff.terminators.contains(ns.character(at: ws - 1)),
                      !Notes.isMarker(ns.character(at: ws - 1)) { ws -= 1 }
                while ws < e && isWS(ns.character(at: ws)) { ws += 1 }
            }
            if ws < e {
                // İki boşluk yan yana kalmasın: arkada harf yoksa öndeki boşluklar da gider.
                if after == nil || !isAlnum(after!) {
                    while ws > floor && isSpace(ns.character(at: ws - 1)) { ws -= 1 }
                }
                targets.append((NSRange(location: ws, length: n.location - ws), ""))
            }
            targets.append((n, ""))
        }
        return build(targets, in: text)
    }

    /// Hedefleri sondan başa `Change`lere çevirir; öncesi bağlamı özgün metinden, sonrası
    /// değişmiş metinden (Diff.plan'ın beklediği gibi).
    static func build(_ targets: [(NSRange, String)], in text: String) -> [Change] {
        let sorted = targets.sorted {
            $0.0.location != $1.0.location ? $0.0.location > $1.0.location : $0.0.length > $1.0.length
        }
        let m = NSMutableString(string: text)
        var out: [Change] = []
        var floor = Int.max
        for (i, (r, to)) in sorted.enumerated() where r.upperBound <= floor {
            if r.length == 0 && to.isEmpty { continue }
            let bS = max(0, r.location - Diff.contextLength)
            let before = m.substring(with: NSRange(location: bS, length: r.location - bS))
            let from = m.substring(with: r)
            m.replaceCharacters(in: r, with: to)
            let aS = r.location + (to as NSString).length
            let after = m.substring(with: NSRange(location: aS, length: min(Diff.contextLength, m.length - aS)))
            if before.isEmpty && after.isEmpty && from.isEmpty { continue }
            out.append(Change(before: before, from: from, to: to, after: after, hint: r.location, id: i))
            floor = r.location
        }
        return out
    }

    // MARK: - ⟦?⟧ işaretlerini Claude'dan saklamak

    /// İşaretleri metinden çıkarır. Dönen konumlar çıkarılmış metindeki UTF-16 konumlarıdır.
    /// İşaretin iki yanı da boşluksa öndeki boşluk da işaretle birlikte saklanır.
    static func strip(_ s: String) -> (String, [(Int, String)]) {
        let ns = s as NSString
        let ms = markers(ns)
        guard !ms.isEmpty else { return (s, []) }
        let out = NSMutableString(string: s)
        var removed: [(NSRange, String)] = []
        for r0 in ms {
            var r = r0
            if r.location > 0, ns.character(at: r.location - 1) == 32,
               r.upperBound < ns.length, ns.character(at: r.upperBound) == 32 {
                r = NSRange(location: r.location - 1, length: r.length + 1)
            }
            removed.append((r, ns.substring(with: r)))
        }
        var shift = 0
        var positions: [(Int, String)] = []
        for (r, t) in removed {
            positions.append((r.location - shift, t))
            shift += r.length
        }
        for (r, _) in removed.reversed() { out.deleteCharacters(in: r) }
        return (out as String, positions)
    }

    /// Çıkarılan işaretleri düzeltilmiş metinde karşılık gelen yerlere geri koyar.
    static func reinsert(_ markers: [(Int, String)], stripped: String, corrected: String) -> String {
        guard !markers.isEmpty else { return corrected }
        let hunks = Diff.hunks(stripped, corrected)
        let out = NSMutableString(string: corrected)
        var mapped: [(Int, String)] = []
        for (p, t) in markers {
            var q = p
            for h in hunks {
                if h.o.upperBound <= p && h.o.lowerBound < p {
                    q += h.c.count - h.o.count
                } else if h.o.lowerBound < p && p < h.o.upperBound {
                    q = h.c.upperBound
                    break
                } else if h.o.lowerBound >= p { break }
            }
            mapped.append((min(max(0, q), out.length), t))
        }
        for (q, t) in mapped.reversed() { out.insert(t, at: q) }
        return out as String
    }

    /// Bölge bir notu ortadan bölüyorsa (⟦?⟧ içindeki "?" cümle sonu sayılır) notu bütünüyle içine alır.
    static func expand(_ reg: NSRange, in ns: NSString) -> NSRange {
        var lo = reg.location, hi = reg.upperBound
        for n in Notes.scan(ns).closed {
            if n.location < lo && lo < n.upperBound { lo = n.location }
            if n.location < hi && hi < n.upperBound { hi = n.upperBound }
        }
        return NSRange(location: lo, length: hi - lo)
    }
}
