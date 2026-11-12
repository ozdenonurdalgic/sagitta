import Foundation

/// Bir düzeltme: `from` → `to`. Metinde yerini bulmak için iki yanındaki küçük bağlamla
/// birlikte aranır; böylece 5 dakika içinde metin kaysa bile doğru yere uygulanır,
/// o kısım değiştiyse hiç dokunulmaz.
struct Change {
    let before: String
    let from: String
    let to: String
    let after: String
    /// Metinde beklenen yaklaşık konum (UTF-16).
    let hint: Int
    /// Aynı düzeltmenin ileri ve geri hâllerini eşleştirmek için.
    var id: Int = 0

    var reversed: Change { Change(before: before, from: to, to: from, after: after, hint: hint, id: id) }
}

enum Diff {
    static let contextLength = 14

    /// Metni kelime ve tek tek diğer karakterler olarak parçalar.
    static func tokenize(_ s: String) -> [String] {
        var out: [String] = []
        var word = ""
        for ch in s {
            if ch.isLetter || ch.isNumber {
                word.append(ch)
            } else {
                if !word.isEmpty { out.append(word); word = "" }
                out.append(String(ch))
            }
        }
        if !word.isEmpty { out.append(word) }
        return out
    }

    struct Hunk { var o: Range<Int>; var c: Range<Int> }   // UTF-16 aralıkları

    /// Kelime düzeyinde LCS ile farklı parçaları bulur.
    static func hunks(_ a: String, _ b: String) -> [Hunk] {
        let x = tokenize(a), y = tokenize(b)
        let n = x.count, m = y.count
        if n == 0 && m == 0 { return [] }
        var dp = [[Int32]](repeating: [Int32](repeating: 0, count: m + 1), count: n + 1)
        for i in stride(from: n - 1, through: 0, by: -1) {
            for j in stride(from: m - 1, through: 0, by: -1) {
                dp[i][j] = x[i] == y[j] ? dp[i + 1][j + 1] + 1 : max(dp[i + 1][j], dp[i][j + 1])
            }
        }
        var result: [Hunk] = []
        var i = 0, j = 0, oi = 0, cj = 0
        var cur: Hunk? = nil
        func flush() { if let h = cur { result.append(h); cur = nil } }
        while i < n || j < m {
            if i < n && j < m && x[i] == y[j] {
                flush()
                oi += x[i].utf16.count; cj += y[j].utf16.count
                i += 1; j += 1
            } else if j < m && (i == n || dp[i][j + 1] >= dp[i + 1][j]) {
                let l = y[j].utf16.count
                if cur == nil { cur = Hunk(o: oi..<oi, c: cj..<cj) }
                cur!.c = cur!.c.lowerBound..<(cj + l)
                cj += l; j += 1
            } else {
                let l = x[i].utf16.count
                if cur == nil { cur = Hunk(o: oi..<oi, c: cj..<cj) }
                cur!.o = cur!.o.lowerBound..<(oi + l)
                oi += l; i += 1
            }
        }
        flush()
        return result
    }

    /// Bölgenin orijinali ve düzeltilmişinden, sondan başa uygulanacak değişiklikleri üretir.
    /// `pre`/`post`: bölgenin hemen önündeki ve arkasındaki metin (bağlam için).
    /// `base`: `pre`nin metindeki başlangıç konumu.
    static func changes(original: String, corrected: String, pre: String, post: String, base: Int) -> [Change] {
        let oFull = (pre + original + post) as NSString
        let cFull = (pre + corrected + post) as NSString
        let shift = (pre as NSString).length
        // Sondan başa uygulanacak: öncesi orijinal metinden, sonrası düzeltilmiş metinden.
        return hunks(original, corrected).enumerated().reversed().map { (idx, h) in
            let oS = h.o.lowerBound + shift, oE = h.o.upperBound + shift
            let cE = h.c.upperBound + shift
            let bStart = max(0, oS - contextLength)
            let before = oFull.substring(with: NSRange(location: bStart, length: oS - bStart))
            let aLen = min(contextLength, cFull.length - cE)
            let after = cFull.substring(with: NSRange(location: cE, length: aLen))
            return Change(before: before,
                          from: oFull.substring(with: NSRange(location: oS, length: oE - oS)),
                          to: cFull.substring(with: NSRange(location: h.c.lowerBound + shift, length: h.c.count)),
                          after: after,
                          hint: base + oS, id: idx)
        }
    }

    /// Değişikliğin metindeki yerini bulur. Önce tam bağlamla, bulamazsa kısa bağlamla
    /// (ama yalnızca beklenen konumun yakınında) arar.
    static func locate(_ c: Change, in s: NSString, before limit: Int) -> NSRange? {
        if let r = search(c.before, c.from, c.after, hint: c.hint, in: s, limit: limit, maxDistance: nil) { return r }
        let shortB = String(c.before.suffix(5)), shortA = String(c.after.prefix(5))
        if shortB + shortA == c.before + c.after { return nil }
        return search(shortB, c.from, shortA, hint: c.hint, in: s, limit: limit, maxDistance: 400)
    }

    private static func search(_ before: String, _ from: String, _ after: String, hint: Int,
                               in s: NSString, limit: Int, maxDistance: Int?) -> NSRange? {
        let needle = before + from + after
        let fromLen = (from as NSString).length
        guard (needle as NSString).length > 0, fromLen > 0 || !before.isEmpty || !after.isEmpty else { return nil }
        let bLen = (before as NSString).length
        var best: Int? = nil
        var search = NSRange(location: 0, length: s.length)
        while search.length > 0 {
            let r = s.range(of: needle, options: [.literal], range: search)
            if r.location == NSNotFound { break }
            let pos = r.location + bLen
            if pos + fromLen <= limit, maxDistance == nil || abs(pos - hint) <= maxDistance! {
                if best == nil || abs(pos - hint) < abs(best! - hint) { best = pos }
            }
            let next = r.location + 1
            search = NSRange(location: next, length: s.length - next)
        }
        guard let b = best else { return nil }
        return NSRange(location: b, length: fromLen)
    }

    /// Değişiklikleri (sondan başa sıralı) bir metne uygulanmış gibi simüle eder.
    /// Dönen aralıklar, *başlangıç* metnindeki aralıklardır (sondan başa gidildiği için kaymaz).
    static func plan(_ changes: [Change], on text: String, protecting cursor: NSRange?) -> [(NSRange, Change)] {
        let s = NSMutableString(string: text)
        var limit = s.length
        var out: [(NSRange, Change)] = []
        for c in changes {
            guard let r = locate(c, in: s, before: limit) else { continue }
            if let cur = cursor, intersectsStrictly(r, cur) { continue }
            s.replaceCharacters(in: r, with: c.to)
            out.append((r, c))
            limit = r.location
        }
        return out
    }

    /// Uygulanmış bir planın tersini, metnin gerçek hâline bakarak üretir.
    /// `plan`: başlangıç metnindeki aralıklar, sondan başa sıralı. Dönen liste de sondan başa.
    static func inverse(of plan: [(NSRange, Change)], original: String) -> [Change] {
        let o = original as NSString
        let f = NSMutableString(string: original)
        for (r, c) in plan { f.replaceCharacters(in: r, with: c.to) }
        var delta = 0
        var out: [Change] = []
        for (r, c) in plan.reversed() {           // baştan sona
            let loc = r.location + delta
            let toLen = (c.to as NSString).length
            let bS = max(0, loc - contextLength)
            let before = f.substring(with: NSRange(location: bS, length: loc - bS))
            let aLen = min(contextLength, o.length - r.upperBound)
            let after = o.substring(with: NSRange(location: r.upperBound, length: aLen))
            out.append(Change(before: before, from: c.to, to: c.from, after: after, hint: loc, id: c.id))
            delta += toLen - r.length
        }
        return out.reversed()
    }

    static func apply(_ changes: [Change], to text: String) -> String {
        applyReporting(changes, to: text).0
    }

    static func applyReporting(_ changes: [Change], to text: String) -> (String, [Change]) {
        let s = NSMutableString(string: text)
        let p = plan(changes, on: text, protecting: nil)
        for (r, c) in p { s.replaceCharacters(in: r, with: c.to) }
        return (s as String, p.map(\.1))
    }

    private static func intersectsStrictly(_ r: NSRange, _ cur: NSRange) -> Bool {
        if cur.length == 0 { return cur.location > r.location && cur.location < r.location + r.length }
        return NSIntersectionRange(r, cur).length > 0
    }

    // MARK: - Değişen bölge

    static let terminators: Set<unichar> = Set(".!?…\n".utf16)

    /// Değişen bölgeyi cümle sınırlarına genişletir. Yarım kalan son cümle (imlecin
    /// yazdığı yer) `includeTail` değilse dışarıda kalır ve sonraki tura bırakılır.
    static func region(old: NSString, new: NSString, includeTail: Bool, protect: Int) -> (NSRange, Int?)? {
        let n = new.length, o = old.length
        var p = 0
        while p < n && p < o && new.character(at: p) == old.character(at: p) { p += 1 }
        var s = 0
        while s < n - p && s < o - p && new.character(at: n - 1 - s) == old.character(at: o - 1 - s) { s += 1 }
        let changedEnd = n - s
        if changedEnd <= p && n <= o { return nil }  // yalnızca silme

        var start = max(protect, min(p, n))
        while start > protect && !terminators.contains(new.character(at: start - 1)) { start -= 1 }
        var end = max(changedEnd, start)
        while end < n && !terminators.contains(new.character(at: end)) { end += 1 }
        while end < n && terminators.contains(new.character(at: end)) && new.character(at: end) != 10 { end += 1 }
        // Kapanış tırnağı/parantez.
        while end < n, let c = UnicodeScalar(new.character(at: end)), "\"'”’)»".unicodeScalars.contains(c) { end += 1 }

        let ws = CharacterSet.whitespacesAndNewlines
        func isWS(_ i: Int) -> Bool { UnicodeScalar(new.character(at: i)).map { ws.contains($0) } ?? false }
        while start < end && isWS(start) { start += 1 }
        while end > start && isWS(end - 1) { end -= 1 }

        var tail: Int? = nil
        if !includeTail {
            var last = n
            while last > 0 && isWS(last - 1) { last -= 1 }
            let reachesEnd = end >= last
            let finished = end > start && terminators.contains(new.character(at: end - 1))
            if reachesEnd && !finished {
                // Bölge içindeki son cümle sonunu bul; ondan sonrası yarım.
                var cut = end
                while cut > start && !terminators.contains(new.character(at: cut - 1)) { cut -= 1 }
                var t = cut
                while t < n && isWS(t) { t += 1 }
                tail = t
                end = cut
                while end > start && isWS(end - 1) { end -= 1 }
            }
        }
        return (NSRange(location: start, length: max(0, end - start)), tail)
    }

}
