import Foundation

// Ritüel özelliklerinin saf (arayüzsüz) hesapları: tarih satırı, son cümle, kelime sayısı,
// güneş vakitleri, vakit ışığı tonu, mürekkep izi sayımı. Yalnızca Foundation; ayrı test edilir.

enum Takvim {
    static let aylar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                        "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
    static let hicriAylar = ["Muharrem", "Safer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir",
                             "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"]

    /// "12 Kasım 2026"; `ayOnce` ile "November 12, 2026".
    static func miladi(_ d: Date, tz: TimeZone = .current, aylar ay: [String] = aylar, ayOnce: Bool = false) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let c = cal.dateComponents([.day, .month, .year], from: d)
        let adi = ay.count == 12 ? ay[c.month! - 1] : aylar[c.month! - 1]
        return ayOnce ? "\(adi) \(c.day!), \(c.year!)" : "\(c.day!) \(adi) \(c.year!)"
    }

    /// "21 Cemaziyelevvel 1448"
    static func hicri(_ d: Date, tz: TimeZone = .current, aylar ay: [String] = hicriAylar) -> String {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = tz
        let c = cal.dateComponents([.day, .month, .year], from: d)
        guard let day = c.day, let m = c.month, let y = c.year, (1...12).contains(m) else { return "" }
        return "\(day) \((ay.count == 12 ? ay : hicriAylar)[m - 1]) \(y)"
    }

    /// 1234 → "1.234" (`ayrac` ile "1,234").
    static func sayi(_ n: Int, ayrac: String = ".") -> String {
        let s = String(n)
        var out = ""
        for (i, ch) in s.reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append(ayrac) }
            out.append(ch)
        }
        return String(out.reversed())
    }
}

/// Bitiş satırındaki tarih ve sayının dil biçimi. Varsayılanlar Türkçedir; bu dosya ayrı derlenip
/// sınandığı için çeviri burada yapılmaz, çağıran (Ritual.swift) arayüz diline göre doldurur.
struct TarihBicimi {
    var aylar = Takvim.aylar
    var hicriAylar = Takvim.hicriAylar
    /// true: "November 12, 2026"
    var ayOnce = false
    /// Sayıdan sonra gelen kelime: "1.234 kelime".
    var kelime = "kelime"
    /// Tek kelimede (varsa) tekil biçim: "1 word".
    var kelimeTekil: String? = nil
    var binlik = "."
}

/// Temmet (bitiş) satırı.
enum TemmetSatiri {
    static let prefix = "Temmet · "
    /// Dinî paket kapalıyken bitiş satırı "Son" ile başlar, hicri tarih yer almaz.
    static let plainPrefix = "Son · "
    static let prefixes = [prefix, plainPrefix]

    /// Önekler ("Temmet · ", "Son · ") belgede saklanır ve satırı tanıtır: hiçbir dilde çevrilmez.
    static func make(date: Date, words: Int, tz: TimeZone = .current, dini: Bool = true,
                     bicim b: TarihBicimi = TarihBicimi()) -> String {
        var parts = [Takvim.miladi(date, tz: tz, aylar: b.aylar, ayOnce: b.ayOnce)]
        let h = dini ? Takvim.hicri(date, tz: tz, aylar: b.hicriAylar) : ""
        if !h.isEmpty { parts.append(h) }
        let kelime = words == 1 ? (b.kelimeTekil ?? b.kelime) : b.kelime
        parts.append("\(Takvim.sayi(words, ayrac: b.binlik)) \(kelime)")
        return (dini ? prefix : plainPrefix) + parts.joined(separator: " · ")
    }

    static func isTemmet(_ paragraph: String) -> Bool { prefixes.contains { paragraph.hasPrefix($0) } }

    /// Metindeki (son) Temmet paragrafının aralığı, satır sonu dahil.
    static func range(in ns: NSString) -> NSRange? {
        var found: NSRange? = nil
        for pfx in prefixes {
            var search = NSRange(location: 0, length: ns.length)
            while search.length > 0 {
                let r = ns.range(of: pfx, options: [.literal], range: search)
                if r.location == NSNotFound { break }
                if r.location == 0 || ns.character(at: r.location - 1) == 10 {
                    let p = ns.paragraphRange(for: NSRange(location: r.location, length: 0))
                    if found == nil || p.location > found!.location { found = p }
                }
                let next = r.upperBound
                search = NSRange(location: next, length: ns.length - next)
            }
        }
        return found
    }
}

enum Metin {
    static let bismillahPrefix = "بِسْمِ"

    /// Bismillah, Temmet ve ⟦notlar⟧ dışındaki gövde.
    static func body(_ text: String) -> String {
        var paras = text.components(separatedBy: "\n")
        if let f = paras.first, f.hasPrefix(bismillahPrefix) { paras.removeFirst() }
        paras.removeAll { TemmetSatiri.isTemmet($0) }
        var s = paras.joined(separator: "\n")
        // Notlar (kapanmamış olan da) okunacak metin değil.
        while let a = s.range(of: "⟦") {
            let b = s.range(of: "⟧", range: a.upperBound..<s.endIndex)
            s.removeSubrange(a.lowerBound..<(b?.upperBound ?? s.endIndex))
        }
        return s
    }

    static func wordCount(_ text: String) -> Int {
        body(text).split(whereSeparator: { $0.isWhitespace }).filter { w in
            w.contains { $0.isLetter || $0.isNumber }
        }.count
    }

    static let terminators: Set<Character> = [".", "!", "?", "…", "\n"]
    static let closers: Set<Character> = ["\"", "'", "”", "’", ")", "»"]

    /// Yazının son cümlesi: yarım kalan varsa o, yoksa son tamamlanan. Çok uzunsa sonu, "…" ile.
    static func lastSentence(_ text: String, limit: Int = 160) -> String? {
        let chars = Array(body(text))
        var end = chars.count
        while end > 0 && chars[end - 1].isWhitespace { end -= 1 }
        guard end > 0 else { return nil }
        var tailEnd = end
        // Tamamlanmış son cümle: noktayı ve kapanış tırnağını cümleye kat.
        while tailEnd > 0 && (closers.contains(chars[tailEnd - 1]) ||
                              (terminators.contains(chars[tailEnd - 1]) && chars[tailEnd - 1] != "\n")) {
            tailEnd -= 1
        }
        var start = tailEnd
        while start > 0 && !terminators.contains(chars[start - 1]) { start -= 1 }
        var s = String(chars[start..<end]).split(separator: " ").joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard s.contains(where: { $0.isLetter }) else { return nil }
        if s.count > limit {
            let cut = String(s.suffix(limit))
            // Kelimenin ortasından başlamasın.
            if let sp = cut.firstIndex(of: " ") { s = "…" + cut[cut.index(after: sp)...] } else { s = "…" + cut }
        }
        return s
    }
}

// MARK: - Güneş ve vakitler

/// Bir günün yaklaşık vakitleri (yerel astronomik hesap, ağ yok).
struct Vakitler {
    let imsak, gunes, ogle, ikindi, aksam, yatsi: Date
    let gunBasi: Date   // yerel gece yarısı
}

enum Gunes {
    private static func rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func deg(_ r: Double) -> Double { r * 180 / .pi }
    private static func fix(_ a: Double, _ b: Double) -> Double { let x = a.truncatingRemainder(dividingBy: b); return x < 0 ? x + b : x }

    /// Eğim (derece) ve zaman denklemi (saat), J2000'den gün sayısıyla.
    static func position(_ n: Double) -> (decl: Double, eqt: Double) {
        let g = fix(357.529 + 0.98560028 * n, 360)
        let q = fix(280.459 + 0.98564736 * n, 360)
        let l = fix(q + 1.915 * sin(rad(g)) + 0.020 * sin(rad(2 * g)), 360)
        let e = 23.439 - 0.00000036 * n
        let ra = fix(deg(atan2(cos(rad(e)) * sin(rad(l)), cos(rad(l)))) / 15, 24)
        let d = deg(asin(sin(rad(e)) * sin(rad(l))))
        var eqt = q / 15 - ra
        if eqt > 12 { eqt -= 24 }
        if eqt < -12 { eqt += 24 }
        return (d, eqt)
    }

    static func vakitler(for date: Date, lat: Double, lon: Double, tz: TimeZone = .current) -> Vakitler {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = tz
        let c = local.dateComponents([.year, .month, .day], from: date)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let base = utc.date(from: c)!                       // o günün 00.00 UTC'si
        let gunBasi = local.date(from: c)!
        let n = base.timeIntervalSince1970 / 86400 + 2440587.5 - 2451545.0 + 0.5 - lon / 360
        let (decl, eqt) = position(n)
        let noon = 12 - lon / 15 - eqt                      // UTC saati
        func arc(_ alt: Double) -> Double {
            let v = (sin(rad(alt)) - sin(rad(decl)) * sin(rad(lat))) / (cos(rad(decl)) * cos(rad(lat)))
            return deg(acos(min(1, max(-1, v)))) / 15
        }
        let asrAlt = deg(atan(1 / (1 + tan(rad(abs(lat - decl))))))
        func at(_ h: Double) -> Date { base.addingTimeInterval(h * 3600) }
        return Vakitler(imsak: at(noon - arc(-18)), gunes: at(noon - arc(-0.833)), ogle: at(noon),
                        ikindi: at(noon + arc(asrAlt)), aksam: at(noon + arc(-0.833)),
                        yatsi: at(noon + arc(-17)), gunBasi: gunBasi)
    }

    /// Konum: UserDefaults "enlem"/"boylam"; yoksa saat diliminden tahmin, enlem 41 (İstanbul).
    static func konum(tz: TimeZone = .current, defaults: UserDefaults = .standard) -> (lat: Double, lon: Double) {
        let lat = defaults.object(forKey: "enlem") as? Double
        let lon = defaults.object(forKey: "boylam") as? Double
        if let lat, let lon { return (lat, lon) }
        if tz.identifier == "Europe/Istanbul" { return (lat ?? 41.0, lon ?? 28.98) }
        let now = Date()
        let std = Double(tz.secondsFromGMT(for: now)) - tz.daylightSavingTimeOffset(for: now)
        return (lat ?? 41.0, lon ?? std / 3600 * 15)
    }
}

// MARK: - Vakit ışığı

/// Kâğıda karışacak hafif ton: renk ve oran (en çok ~%8).
struct Ton: Equatable {
    var r, g, b: Double     // 0…1
    var amount: Double

    init(_ hex: UInt32, _ amount: Double) {
        r = Double((hex >> 16) & 0xFF) / 255
        g = Double((hex >> 8) & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
        self.amount = amount
    }
    init(r: Double, g: Double, b: Double, amount: Double) { self.r = r; self.g = g; self.b = b; self.amount = amount }

    static let yok = Ton(0, 0)

    /// İki ton arası: renkler oranlarıyla ağırlıklı karışır (oranı 0 olanın rengi önemsiz).
    static func lerp(_ a: Ton, _ b: Ton, _ t: Double) -> Ton {
        let wa = a.amount * (1 - t), wb = b.amount * t
        let amt = wa + wb
        guard amt > 0.000001 else { return .yok }
        return Ton(r: (a.r * wa + b.r * wb) / amt, g: (a.g * wa + b.g * wb) / amt,
                   b: (a.b * wa + b.b * wb) / amt, amount: amt)
    }
}

enum VakitIsigi {
    static let seher  = Ton(0x8A8CC4, 0.07)   // soluk lacivert / lavanta
    static let kusluk = Ton(0xF0B48E, 0.06)   // şeftali
    static let ogle   = Ton.yok               // nötr
    static let ikindi = Ton(0xE4CC86, 0.06)   // saman
    static let aksam  = Ton(0xD39AA6, 0.07)   // tozlu gül
    static let yatsi  = Ton(0x6F6294, 0.06)   // loş menekşe
    static let gece   = Ton(0x5A5180, 0.08)   // gece yarısından sonra biraz daha loş

    /// Günün çapaları; aradaki her an yumuşakça karışır.
    static func anchors(_ v: Vakitler) -> [(Date, Ton)] {
        let raw: [(Date, Ton)] = [
            (v.gunBasi, gece),
            (v.imsak, seher),
            (v.gunes.addingTimeInterval(45 * 60), kusluk),
            (v.ogle.addingTimeInterval(-75 * 60), ogle),
            (v.ogle.addingTimeInterval(60 * 60), ogle),
            (v.ikindi.addingTimeInterval(20 * 60), ikindi),
            (v.aksam, aksam),
            (v.yatsi.addingTimeInterval(30 * 60), yatsi),
            (v.gunBasi.addingTimeInterval(24 * 3600), gece),
        ]
        // Sıra bozulursa (kutuplara yakın yaz geceleri) bozan çapayı at.
        var out: [(Date, Ton)] = []
        for a in raw where out.last.map({ a.0 > $0.0 }) ?? true { out.append(a) }
        return out
    }

    static func ton(at date: Date, _ v: Vakitler) -> Ton {
        let a = anchors(v)
        guard let first = a.first, let last = a.last else { return .yok }
        if date <= first.0 { return first.1 }
        if date >= last.0 { return last.1 }
        for i in 1..<a.count where date <= a[i].0 {
            let t0 = a[i - 1].0, t1 = a[i].0
            let p = date.timeIntervalSince(t0) / t1.timeIntervalSince(t0)
            let s = p * p * (3 - 2 * p)
            return Ton.lerp(a[i - 1].1, a[i].1, s)
        }
        return last.1
    }
}

// MARK: - Mürekkep izi

enum MurekkepSayim {
    /// `git log -p --unified=0 --format=gün:%ad --date=short` çıktısından gün → eklenen harf sayısı.
    static func parse(_ log: String) -> [String: Int] {
        var out: [String: Int] = [:]
        var day: String? = nil
        log.enumerateLines { line, _ in
            if line.hasPrefix("gün:") {
                day = String(line.dropFirst(4)).trimmingCharacters(in: .whitespaces)
            } else if let d = day, line.hasPrefix("+"), !line.hasPrefix("+++"),
                      !line.hasPrefix("+" + Metin.bismillahPrefix) {
                let n = line.dropFirst().reduce(0) { $0 + ($1.isLetter ? 1 : 0) }
                if n > 0 { out[d, default: 0] += n }
            }
        }
        return out
    }

    /// Bir günün lekesi: 0 → yok; yoksa yarıçap (pt) ve saydamlık. ~3000 harf "dolu" sayılır.
    static func leke(_ harf: Int) -> (radius: Double, alpha: Double)? {
        guard harf > 0 else { return nil }
        let s = min(1, (Double(harf) / 3000).squareRoot())
        return (2.6 + 5.4 * s, 0.16 + 0.38 * s)
    }
}
