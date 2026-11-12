import Foundation

// Okuma özelliklerinin saf mantığı (AppKit yok; swiftc ile ayrıca sınanabilir).

enum ReadingLogic {
    static let noteOpen: unichar = 0x27E6    // ⟦
    static let noteClose: unichar = 0x27E7   // ⟧

    /// Bismillah paragrafının bittiği yer.
    static func bodyStart(_ ns: NSString) -> Int {
        guard ns.length > 0 else { return 0 }
        let p = ns.paragraphRange(for: NSRange(location: 0, length: 0))
        return ns.substring(with: p).hasPrefix("بِسْمِ") ? p.upperBound : 0
    }

    /// ⟦notlar⟧ çıkarılmış metin (açık not sona kadar sayılır).
    static func stripNotes(_ s: String) -> String {
        var out = "", depth = 0
        for ch in s {
            if ch == "⟦" { depth += 1; continue }
            if ch == "⟧" { depth = max(0, depth - 1); continue }
            if depth == 0 { out.append(ch) }
        }
        return out
    }

    /// Bir aralıkta not olmayan parçaların maskesi: true = not içi.
    static func noteMask(_ ns: NSString) -> [Bool] {
        var mask = [Bool](repeating: false, count: ns.length)
        var inNote = false
        for i in 0..<ns.length {
            let c = ns.character(at: i)
            if c == noteOpen { inNote = true }
            mask[i] = inNote
            if c == noteClose { inNote = false }
        }
        return mask
    }

    // MARK: - Cümleler

    static func isSentenceEnd(_ c: unichar) -> Bool {
        c == 46 || c == 33 || c == 63 || c == 0x2026   // . ! ? …
    }

    static func isSpace(_ c: unichar) -> Bool { c == 32 || c == 9 || c == 10 || c == 13 || c == 0xA0 || c == 0x2028 }

    /// Bir paragrafın cümleleri (baştaki/sondaki boşluklar hariç).
    static func sentences(_ ns: NSString, in para: NSRange) -> [NSRange] {
        var out: [NSRange] = []
        var start = para.location
        let end = para.upperBound
        var i = para.location
        var inNote = false
        func push(_ a: Int, _ b: Int) {
            var a = a, b = b
            while a < b, isSpace(ns.character(at: a)) { a += 1 }
            while b > a, isSpace(ns.character(at: b - 1)) { b -= 1 }
            if b > a { out.append(NSRange(location: a, length: b - a)) }
        }
        while i < end {
            let c = ns.character(at: i)
            if c == noteOpen { inNote = true } else if c == noteClose { inNote = false }
            if !inNote, isSentenceEnd(c) {
                // Ardışık noktalama ve kapanan tırnak/parantez cümleye dahil.
                var j = i + 1
                while j < end {
                    let d = ns.character(at: j)
                    if isSentenceEnd(d) || d == 34 || d == 39 || d == 41 || d == 0x201D || d == 0x2019 || d == 0xBB { j += 1 } else { break }
                }
                if j >= end || isSpace(ns.character(at: j)) {
                    push(start, j)
                    start = j
                    i = j
                    continue
                }
            }
            i += 1
        }
        push(start, end)
        return out
    }

    /// Paragraflar (bismillah ve boşlar hariç), içerik aralığı olarak.
    static func paragraphs(_ ns: NSString, from: Int = 0) -> [NSRange] {
        var out: [NSRange] = []
        let start = max(from, bodyStart(ns))
        guard start < ns.length else { return [] }
        let r = NSRange(location: start, length: ns.length - start)
        ns.enumerateSubstrings(in: r, options: [.byParagraphs, .substringNotRequired]) { _, range, _, _ in
            let t = stripNotes(ns.substring(with: range)).trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { out.append(range) }
        }
        return out
    }

    // MARK: - İskelet

    struct OutlineItem: Equatable {
        let range: NSRange       // paragrafın tamamı
        let first: String        // ilk cümle (notsuz)
        let words: Int
    }

    static func wordCount(_ s: String) -> Int {
        s.split { $0.isWhitespace }.filter { $0.contains { $0.isLetter || $0.isNumber } }.count
    }

    static func outline(_ text: String, maxFirst: Int = 140) -> [OutlineItem] {
        let ns = text as NSString
        return paragraphs(ns).compactMap { p in
            let body = stripNotes(ns.substring(with: p))
            let words = wordCount(body)
            guard words > 0 else { return nil }
            let sents = sentences(ns, in: p)
            var first = sents.lazy.map { stripNotes(ns.substring(with: $0)).trimmingCharacters(in: .whitespaces) }
                .first { !$0.isEmpty } ?? body
            first = first.replacingOccurrences(of: "  ", with: " ")
            if first.count > maxFirst { first = String(first.prefix(maxFirst - 1)).trimmingCharacters(in: .whitespaces) + "…" }
            return OutlineItem(range: p, first: first, words: words)
        }
    }

    // MARK: - Sesli okuma

    /// `from` konumunun paragrafından başlayarak okunacak cümleler: (aralık, söylenecek metin).
    static func speechQueue(_ text: String, from: Int) -> [(NSRange, String)] {
        let ns = text as NSString
        let loc = max(0, min(from, ns.length))
        let pStart = ns.length == 0 ? 0 : ns.paragraphRange(for: NSRange(location: min(loc, max(0, ns.length - 1)), length: 0)).location
        var out: [(NSRange, String)] = []
        for p in paragraphs(ns, from: loc >= ns.length ? ns.length : pStart) {
            for s in sentences(ns, in: p) {
                let spoken = stripNotes(ns.substring(with: s)).split { $0.isWhitespace }.joined(separator: " ")
                if spoken.contains(where: { $0.isLetter || $0.isNumber }) { out.append((s, spoken)) }
            }
        }
        return out
    }

    // MARK: - Yankı haritası

    /// Türkçe harfleri sadeleştirir ve küçültür: "Işığı" → "isigi".
    static func fold(_ s: String) -> String {
        var out = ""
        for ch in s.lowercased(with: Locale(identifier: "tr_TR")) {
            switch ch {
            case "ç": out.append("c")
            case "ğ": out.append("g")
            case "ı", "î": out.append("i")
            case "ö": out.append("o")
            case "ş": out.append("s")
            case "ü", "û": out.append("u")
            case "â": out.append("a")
            case "i̇": out.append("i")
            default: out.append(ch)
            }
        }
        return out.replacingOccurrences(of: "\u{307}", with: "")
    }

    /// Sık geçen, tekrarı yankı sayılmayan kelimeler (sadeleştirilmiş hâlleriyle).
    static let stopwords: Set<String> = [
        "acaba", "ancak", "artik", "aslinda", "bana", "bazen", "bazi", "belki", "ben", "beni", "benim",
        "bile", "bir", "biraz", "birlikte", "biri", "birsey", "bize", "biz", "bizim", "boyle", "bu",
        "buna", "bunu", "bunun", "bunlar", "bunlari", "burada", "cok", "cunku", "daha", "dahi", "diye",
        "gibi", "gore", "hangi", "hala", "hem", "hep", "hepsi", "her", "herkes", "hic", "icin", "ile",
        "ise", "iste", "kadar", "kendi", "kendini", "kendisi", "kim", "kimse", "neden", "nasil", "nerede",
        "niye", "olan", "olarak", "oldu", "oldugu", "olmak", "olur", "ona", "onu", "onun", "onlar",
        "orada", "oyle", "sana", "sanki", "seni", "senin", "sey", "seyi", "seyler", "simdi", "siz",
        "sonra", "sadece", "tum", "uzere", "yani", "yine", "zaten", "degil", "var", "yok", "ama",
        "fakat", "veya", "ya", "da", "de", "ki", "mi", "mu", "ne", "ve", "en", "pek", "bile", "once",
        "kez", "bir", "iki", "uc", "dort", "bes", "ilk", "son", "diger", "baska", "boylece", "ayni",
        "beri", "dogru", "karsi", "ait", "arasinda", "icinde", "uzerine", "zaman", "ister", "kendine",
        "olsun", "olsa", "olmus", "olacak", "olmadi", "oluyor", "geliyor", "diyor", "dedi", "etti",
        "etmek", "eden", "yapti", "bunlarin", "onlarin", "bizi", "sizi", "iken", "ayrica", "elbette",
    ]

    /// Kaba kök: sadeleştirilmiş ilk 5 harf; kısa ya da sık kelimelerde nil.
    static func stem(_ word: String) -> String? {
        let f = fold(word)
        let letters = String(f.filter { $0.isLetter })
        guard letters.count >= 4, !stopwords.contains(letters) else { return nil }
        return String(letters.prefix(5))
    }

    /// Kökü ~`window` karakter içinde tekrar eden kelimelerin aralıkları (bismillah ve notlar hariç).
    static func echoes(_ text: String, window: Int = 300) -> [NSRange] {
        let ns = text as NSString
        let start = bodyStart(ns)
        guard start < ns.length else { return [] }
        let mask = noteMask(ns)
        var last: [String: NSRange] = [:]
        var marked = Set<Int>()
        var out: [NSRange] = []
        ns.enumerateSubstrings(in: NSRange(location: start, length: ns.length - start),
                               options: [.byWords, .localized]) { w, r, _, _ in
            guard let w, r.location < mask.count, !mask[r.location], let st = stem(w) else { return }
            if let prev = last[st], r.location - prev.upperBound <= window {
                if marked.insert(prev.location).inserted { out.append(prev) }
                if marked.insert(r.location).inserted { out.append(r) }
            }
            last[st] = r
        }
        return out.sorted { $0.location < $1.location }
    }

    // MARK: - İlham önbelleği

    /// İki metin arasında kabaca kaç karakter değişti (ortak baş ve son dışarıda).
    static func roughChange(_ a: String, _ b: String) -> Int {
        let x = Array(a.utf16), y = Array(b.utf16)
        var p = 0
        while p < x.count, p < y.count, x[p] == y[p] { p += 1 }
        var s = 0
        while s < x.count - p, s < y.count - p, x[x.count - 1 - s] == y[y.count - 1 - s] { s += 1 }
        return max(x.count, y.count) - p - s
    }

    // MARK: - Kesikler defteri

    static func cutEntry(_ text: String, date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMMM yyyy, HH.mm"
        return "=== \(f.string(from: date)) ===\n\(text)\n\n"
    }

    /// Defter dosyasından kesikler (en yenisi başta): (tarih, metin).
    static func parseCuts(_ file: String) -> [(String, String)] {
        var out: [(String, String)] = []
        var date: String? = nil
        var lines: [String] = []
        func flush() {
            if let d = date {
                let t = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { out.append((d, t)) }
            }
            lines = []
        }
        for line in file.components(separatedBy: "\n") {
            if line.hasPrefix("=== "), line.hasSuffix(" ==="), line.count > 8 {
                flush()
                date = String(line.dropFirst(4).dropLast(4))
            } else {
                lines.append(line)
            }
        }
        flush()
        return out.reversed()
    }
}
