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

    /// LCS tablosu en fazla bu kadar hücre olsun (≈8 MB). Daha büyükse cümle düzeyine inilir.
    static var maxCells = 2_000_000

    /// Kelime düzeyinde LCS ile farklı parçaları bulur. Ortak baş ve son kelimeler tabloya
    /// girmez; tablo yine çok büyükse önce cümleler eşleştirilir, değişen cümleler ayrıca
    /// kelime kelime karşılaştırılır.
    static func hunks(_ a: String, _ b: String) -> [Hunk] {
        let x = tokenize(a), y = tokenize(b)
        var ox = [0], oy = [0]                    // jetonların UTF-16 başlangıçları
        ox.reserveCapacity(x.count + 1); oy.reserveCapacity(y.count + 1)
        for t in x { ox.append(ox.last! + t.utf16.count) }
        for t in y { oy.append(oy.last! + t.utf16.count) }
        return blocks(x[...], y[...], coarse: true).map { (i, j) in
            Hunk(o: ox[i.lowerBound]..<ox[i.upperBound], c: oy[j.lowerBound]..<oy[j.upperBound])
        }
    }

    /// Farklı blokların jeton aralıkları (baştan sona). Dilimlerin indeksleri asıl dizinin indeksleridir.
    private static func blocks(_ x: ArraySlice<String>, _ y: ArraySlice<String>,
                               coarse: Bool) -> [(Range<Int>, Range<Int>)] {
        var lx = x.startIndex, ly = y.startIndex
        while lx < x.endIndex && ly < y.endIndex && x[lx] == y[ly] { lx += 1; ly += 1 }
        var hx = x.endIndex, hy = y.endIndex
        while hx > lx && hy > ly && x[hx - 1] == y[hy - 1] { hx -= 1; hy -= 1 }
        let n = hx - lx, m = hy - ly
        if n == 0 && m == 0 { return [] }
        if n == 0 || m == 0 { return [(lx..<hx, ly..<hy)] }
        if n * m <= maxCells { return lcs(x[lx..<hx], y[ly..<hy]) }
        guard coarse else { return [(lx..<hx, ly..<hy)] }

        // Cümle düzeyi: önce cümleleri eşleştir, değişenlerin içine ayrıca bak.
        let sx = sentences(x[lx..<hx]), sy = sentences(y[ly..<hy])
        guard sx.count > 1 || sy.count > 1, sx.count * sy.count <= maxCells else { return [(lx..<hx, ly..<hy)] }
        let kx = sx.map { x[$0].joined() }, ky = sy.map { y[$0].joined() }
        var out: [(Range<Int>, Range<Int>)] = []
        for (si, sj) in lcs(kx[...], ky[...]) {
            if si.isEmpty || sj.isEmpty {
                // Yalnızca eklenen ya da silinen cümleler.
                let a = si.isEmpty ? (si.lowerBound < sx.count ? sx[si.lowerBound].lowerBound : hx) : sx[si.lowerBound].lowerBound
                let b = si.isEmpty ? a : sx[si.upperBound - 1].upperBound
                let c = sj.isEmpty ? (sj.lowerBound < sy.count ? sy[sj.lowerBound].lowerBound : hy) : sy[sj.lowerBound].lowerBound
                let d = sj.isEmpty ? c : sy[sj.upperBound - 1].upperBound
                out += blocks(x[a..<b], y[c..<d], coarse: false)
                continue
            }
            // Değişen cümleler sırayla eşlenir (sonuncusu kalanları da alır), her çift ayrıca karşılaştırılır.
            let k = min(si.count, sj.count)
            for q in 0..<k {
                let a = sx[si.lowerBound + q].lowerBound
                let b = q == k - 1 ? sx[si.upperBound - 1].upperBound : sx[si.lowerBound + q].upperBound
                let c = sy[sj.lowerBound + q].lowerBound
                let d = q == k - 1 ? sy[sj.upperBound - 1].upperBound : sy[sj.lowerBound + q].upperBound
                out += blocks(x[a..<b], y[c..<d], coarse: false)
            }
        }
        return out
    }

    /// Jetonları cümlelere böler (sonlandırıcılar cümleye dahil).
    private static func sentences(_ t: ArraySlice<String>) -> [Range<Int>] {
        var out: [Range<Int>] = []
        var s = t.startIndex
        var i = t.startIndex
        while i < t.endIndex {
            if t[i].utf16.count == 1, terminators.contains(t[i].utf16.first!) {
                var j = i + 1
                while j < t.endIndex, t[j].utf16.count == 1, terminators.contains(t[j].utf16.first!) { j += 1 }
                out.append(s..<j)
                s = j; i = j
            } else { i += 1 }
        }
        if s < t.endIndex { out.append(s..<t.endIndex) }
        return out
    }

    /// Klasik LCS; eşleşmeyen ardışık parçalar tek blok olur.
    private static func lcs<T: Equatable>(_ x: ArraySlice<T>, _ y: ArraySlice<T>) -> [(Range<Int>, Range<Int>)] {
        let n = x.count, m = y.count, bx = x.startIndex, by = y.startIndex
        let w = m + 1
        var dp = [Int32](repeating: 0, count: (n + 1) * w)
        for i in stride(from: n - 1, through: 0, by: -1) {
            for j in stride(from: m - 1, through: 0, by: -1) {
                dp[i * w + j] = x[bx + i] == y[by + j] ? dp[(i + 1) * w + j + 1] + 1
                    : max(dp[(i + 1) * w + j], dp[i * w + j + 1])
            }
        }
        var out: [(Range<Int>, Range<Int>)] = []
        var i = 0, j = 0
        var cur: (Range<Int>, Range<Int>)? = nil
        func flush() { if let c = cur { out.append((c.0.lowerBound + bx..<c.0.upperBound + bx, c.1.lowerBound + by..<c.1.upperBound + by)); cur = nil } }
        while i < n || j < m {
            if i < n && j < m && x[bx + i] == y[by + j] {
                flush(); i += 1; j += 1
            } else if j < m && (i == n || dp[i * w + j + 1] >= dp[(i + 1) * w + j]) {
                if cur == nil { cur = (i..<i, j..<j) }
                cur!.1 = cur!.1.lowerBound..<(j + 1); j += 1
            } else {
                if cur == nil { cur = (i..<i, j..<j) }
                cur!.0 = cur!.0.lowerBound..<(i + 1); i += 1
            }
        }
        flush()
        return out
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

    /// Yalnızca `keep` dediklerinin tersi (ör. silinen notlar geri gelmesin). Ötekiler kalıcı
    /// sayılır; bağlam onlar uygulanmış metinden alınır ki ters değişiklikler yerini bulsun.
    static func inverse(of plan: [(NSRange, Change)], original: String, keeping keep: (Change) -> Bool) -> [Change] {
        let m = NSMutableString(string: original)
        for (r, c) in plan where !keep(c) { m.replaceCharacters(in: r, with: c.to) }   // sondan başa: aralıklar geçerli
        var kept: [(NSRange, Change)] = []
        for (r, c) in plan where keep(c) {
            let shift = plan.reduce(0) { acc, p in
                !keep(p.1) && p.0.location < r.location ? acc + (p.1.to as NSString).length - p.0.length : acc
            }
            kept.append((NSRange(location: r.location + shift, length: r.length), c))
        }
        return inverse(of: kept, original: m as String)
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

    /// Bölge `limit`ten uzunsa sonunu bir cümle sonuna (yoksa boşluğa) çeker. Kalan kısım
    /// sonraki tura bekler.
    static func clip(_ reg: NSRange, in ns: NSString, limit: Int) -> NSRange {
        guard reg.length > limit else { return reg }
        let hard = reg.location + limit
        let floor = reg.location + limit / 4
        var cut = hard
        while cut > floor && !terminators.contains(ns.character(at: cut - 1)) { cut -= 1 }
        if cut <= floor {
            cut = hard
            while cut > floor && ns.character(at: cut - 1) != 32 { cut -= 1 }
            if cut <= floor { cut = ns.rangeOfComposedCharacterSequence(at: hard).location }
        }
        if cut <= reg.location { cut = hard }
        return NSRange(location: reg.location, length: cut - reg.location)
    }

    /// Akıllı tur eşiği: periyodik tur yalnızca bekleyen bölge ~400 karakteri bulduysa,
    /// bir paragraf bittiyse ya da metin 20 dakikadır bekliyorsa gider.
    static func roundDue(old: NSString, new: NSString, protect: Int, waited: TimeInterval) -> Bool {
        if waited >= 20 * 60 { return true }
        guard let (reg, _) = region(old: old, new: new, includeTail: false, protect: protect) else { return true }
        if reg.length == 0 { return false }
        if reg.length >= 400 { return true }
        var j = reg.upperBound
        while j < new.length {
            let c = new.character(at: j)
            if c == 10 { return true }
            if c != 32 && c != 9 && c != 13 { break }
            j += 1
        }
        return false
    }

    /// İki metnin ortak sonunun uzunluğu (en fazla `limit`).
    static func commonSuffix(_ a: NSString, _ b: NSString, limit: Int) -> Int {
        var s = 0
        while s < limit && s < a.length && s < b.length
                && a.character(at: a.length - 1 - s) == b.character(at: b.length - 1 - s) { s += 1 }
        // Bir vekil çiftini ortadan bölme.
        while s > 0, (0xDC00...0xDFFF).contains(a.character(at: a.length - s)) { s -= 1 }
        return s
    }

}
