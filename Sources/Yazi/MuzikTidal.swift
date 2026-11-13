import Foundation

/// TidalCycles'ın küçük bir yorumlayıcısı. Müzik Tidal koduyla yazılır:
///
///     d1 $ n "k7" # s "pad" # legato 1.15 # gain 0.55
///     d2 $ every 4 rev $ sometimesBy 0.2 (ply 2) $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano" # legato 2  -- enerji 0
///     d3 $ s "bd(3,8)" # gain 0.5                                                                       -- enerji 0.6
///
/// n: o ölçünün akor kökünden gam derecesi; "k", "k7", "k9" akor. s: piyano, epiyano, pad, kalimba, bas, bd, br, hh, cin.
/// Denetimler: n note s sound gain pan (0…1) legato octave (5 = olağan) delay (room da olur).
/// Dönüşümler: fast slow hurry rev palindrome iter ply degrade degradeBy sometimesBy sometimes often rarely almostNever
///   always every whenmod off jux superimpose chunk stack cat fastcat silence id; işleçler: $ # |+ |- + - ~> <~ . (bileşim)
/// Satır sonundaki "-- enerji 0.4" (ya da "-- enerji 0.2-0.7") satırın çaldığı yazma enerjisi aralığıdır.
/// Saf mantık; sınama: scripts/test/muzik_test.swift.

struct Kontrol: Equatable {
    var n: Double?
    var akor: String?
    var s: String?
    var gain: Double?
    var pan: Double?
    var legato: Double?
    var octave: Double?
    var delay: Double?

    /// Sağdakinin değerleri soldakini ezer (Tidal'ın # işleci).
    func ustune(_ o: Kontrol) -> Kontrol {
        Kontrol(n: o.n ?? n, akor: o.akor ?? akor, s: o.s ?? s, gain: o.gain ?? gain, pan: o.pan ?? pan,
                legato: o.legato ?? legato, octave: o.octave ?? octave, delay: o.delay ?? delay)
    }

    /// Sayısal alanları topla (|+). Akor ve ses adı soldan kalır.
    func topla(_ o: Kontrol, _ isaret: Double) -> Kontrol {
        func t(_ a: Double?, _ b: Double?) -> Double? { b.map { (a ?? 0) + isaret * $0 } ?? a }
        return Kontrol(n: t(n, o.n), akor: akor ?? o.akor, s: s ?? o.s, gain: t(gain, o.gain), pan: t(pan, o.pan),
                       legato: t(legato, o.legato), octave: t(octave, o.octave), delay: t(delay, o.delay))
    }
}

struct TOlay: Equatable {
    var bas: Double      // döngü içinde 0…1
    var sure: Double
    var k: Kontrol
}

/// Bir desen: döngü numarası → o döngüde başlayan olaylar.
struct Pat {
    let sorgu: (Int) -> [TOlay]
    init(_ f: @escaping (Int) -> [TOlay]) { sorgu = f }

    static let sessiz = Pat { _ in [] }
    static func sabit(_ k: Kontrol) -> Pat { Pat { _ in [TOlay(bas: 0, sure: 1, k: k)] } }

    /// Mini-notasyondan; her atom `cevir` ile denetime dönüşür (dönüşmeyen atlanır).
    static func mini(_ s: String, _ cevir: @escaping (String) -> Kontrol?) -> Pat {
        let d = Desen.coz(s)
        return Pat { c in d.olaylar(dongu: c).compactMap { o in cevir(o.deger).map { TOlay(bas: o.bas, sure: o.sure, k: $0) } } }
    }

    // MARK: Zaman

    /// Mutlak zaman ölçekle: k > 1 hızlı, k < 1 yavaş.
    func hizli(_ k: Double) -> Pat {
        guard k > 0, k.isFinite else { return .sessiz }
        if k == 1 { return self }
        return Pat { c in
            let a = Double(c) * k, b = Double(c + 1) * k
            var out: [TOlay] = []
            var sc = Int(floor(a))
            while Double(sc) < b - 1e-9 {
                for o in self.sorgu(sc) {
                    let t = Double(sc) + o.bas
                    if t >= a - 1e-9, t < b - 1e-9 {
                        out.append(TOlay(bas: max(0, (t - a) / k), sure: o.sure / k, k: o.k))
                    }
                }
                sc += 1
                if sc - Int(floor(a)) > 64 { break }
            }
            return out
        }
    }

    /// İleri kaydır (t ~> p).
    func kaydir(_ t: Double) -> Pat {
        guard t.isFinite else { return .sessiz }
        if t == 0 { return self }
        return Pat { c in
            var out: [TOlay] = []
            let a = Double(c) - t, b = a + 1
            var sc = Int(floor(a))
            while Double(sc) < b - 1e-9 {
                for o in self.sorgu(sc) {
                    let u = Double(sc) + o.bas
                    if u >= a - 1e-9, u < b - 1e-9 { out.append(TOlay(bas: max(0, u - a), sure: o.sure, k: o.k)) }
                }
                sc += 1
            }
            return out
        }
    }

    func ters() -> Pat {
        Pat { c in self.sorgu(c).map { TOlay(bas: max(0, 1 - $0.bas - $0.sure), sure: $0.sure, k: $0.k) }.sorted { $0.bas < $1.bas } }
    }

    func ply(_ n: Int) -> Pat {
        guard n > 1 else { return self }
        return Pat { c in
            self.sorgu(c).flatMap { o in (0..<n).map { i in TOlay(bas: o.bas + Double(i) * o.sure / Double(n), sure: o.sure / Double(n), k: o.k) } }
        }
    }

    // MARK: Değer

    func birlestir(_ q: Pat, _ f: @escaping (Kontrol, Kontrol) -> Kontrol) -> Pat {
        Pat { c in
            let qs = q.sorgu(c)
            return self.sorgu(c).compactMap { o in
                guard let e = qs.first(where: { o.bas >= $0.bas - 1e-9 && o.bas < $0.bas + $0.sure - 1e-9 }) else { return nil }
                return TOlay(bas: o.bas, sure: o.sure, k: f(o.k, e.k))
            }
        }
    }

    /// Olay başına belirlenimli zar (oturum tohumu + döngü + başlangıç + tuz).
    static func zar(_ c: Int, _ bas: Double, _ tuz: UInt64) -> Double {
        let h = Desen.karistir(Desen.karistir(Desen.oturum ^ tuz, UInt64(bitPattern: Int64(c))), UInt64(bas * 1_000_003))
        return Double(h % 1_000_000) / 1_000_000
    }

    /// Olayların p kadarını g'den (dönüştürülmüş desen), kalanını kendisinden al.
    func secerek(_ p: Double, _ g: Pat, tuz: UInt64) -> Pat {
        return Pat { c in
            let a = self.sorgu(c).filter { Pat.zar(c, $0.bas, tuz) >= p }
            let b = g.sorgu(c).filter { Pat.zar(c, $0.bas, tuz) < p }
            return (a + b).sorted { $0.bas < $1.bas }
        }
    }

    func seyrelt(_ p: Double, tuz: UInt64) -> Pat {
        Pat { c in self.sorgu(c).filter { Pat.zar(c, $0.bas, tuz ^ 0xDE6) >= p } }
    }

    static func yigin(_ ps: [Pat]) -> Pat { Pat { c in ps.flatMap { $0.sorgu(c) }.sorted { $0.bas < $1.bas } } }

    /// Her döngüde sıradaki (slowcat).
    static func sira(_ ps: [Pat]) -> Pat {
        guard !ps.isEmpty else { return .sessiz }
        return Pat { c in
            let n = ps.count
            let i = ((c % n) + n) % n
            return ps[i].sorgu(Desen.tabanBol(c, n))
        }
    }
}

// MARK: - Değerler ve yorumlayıcı

struct TidalHata: Error, CustomStringConvertible {
    let description: String
    init(_ s: String) { description = s }
}

indirect enum TDeger {
    case sayi(Double)
    case yazi(String)
    case desen(Pat)
    case fn((TDeger) throws -> TDeger)
    case liste([TDeger])

    func sayiOl() throws -> Double {
        switch self {
        case .sayi(let x): return x
        case .yazi(let s): if let x = Double(s) { return x }
        default: break
        }
        throw TidalHata("sayı bekleniyordu")
    }

    func desenOl() throws -> Pat {
        switch self {
        case .desen(let p): return p
        case .yazi(let s): return Pat.mini(s) { Tidal.nKontrol($0) ?? Kontrol(s: $0) }
        case .sayi(let x): return .sabit(Kontrol(n: x))
        case .liste(let l): return .yigin(try l.map { try $0.desenOl() })
        case .fn: throw TidalHata("desen yerine fonksiyon")
        }
    }

    func fnOl() throws -> (TDeger) throws -> TDeger {
        if case .fn(let f) = self { return f }
        throw TidalHata("fonksiyon bekleniyordu")
    }

    func cagir(_ x: TDeger) throws -> TDeger { try fnOl()(x) }
}

enum Tidal {
    /// "0", "-2", "3.5", "k7" → n denetimi.
    static func nKontrol(_ s: String) -> Kontrol? {
        if let x = Double(s) { return Kontrol(n: x) }
        if s.hasPrefix("k") || s.hasPrefix("c'") {
            // "k7" ya da "k7'2" (kökten 2 derece yukarı akor)
            let parca = s.split(separator: "'", maxSplits: 1)
            let ust = parca.count > 1 ? Double(parca[1]) ?? 0 : 0
            let ad = String(parca[0])
            guard ["k", "k7", "k9", "k6", "k4"].contains(ad) else { return nil }
            return Kontrol(n: ust, akor: ad)
        }
        return nil
    }

    static let seslerin: Set<String> = ["piyano", "epiyano", "pad", "kalimba", "bas", "bd", "br", "hh", "cin",
                                       "superpiano", "rhodes", "bass", "bell", "kick", "brush", "shaker"]

    // MARK: Yerleşikler

    private static func f1(_ g: @escaping (TDeger) throws -> TDeger) -> TDeger { .fn(g) }
    private static func f2(_ g: @escaping (TDeger, TDeger) throws -> TDeger) -> TDeger { .fn { a in .fn { b in try g(a, b) } } }
    private static func f3(_ g: @escaping (TDeger, TDeger, TDeger) throws -> TDeger) -> TDeger {
        .fn { a in .fn { b in .fn { c in try g(a, b, c) } } }
    }
    private static func pd(_ g: @escaping (Pat) throws -> Pat) -> TDeger { f1 { .desen(try g(try $0.desenOl())) } }
    private static func fp(_ f: TDeger) -> (Pat) throws -> Pat { { p in try f.cagir(.desen(p)).desenOl() } }

    /// Sayısal denetim: sayı ya da mini-notasyon dizesi.
    private static func denetim(_ yaz: @escaping (Double) -> Kontrol) -> TDeger {
        f1 { v in
            switch v {
            case .sayi(let x): return .desen(.sabit(yaz(x)))
            case .yazi(let s): return .desen(Pat.mini(s) { Double($0).map(yaz) })
            case .desen(let p): return .desen(p)
            default: throw TidalHata("denetim değeri")
            }
        }
    }

    private static var tuzSayac: UInt64 = 0
    private static func tuz() -> UInt64 { tuzSayac &+= 0x9E37; return tuzSayac }

    static func yerlesikler() -> [String: TDeger] {
        var y: [String: TDeger] = [:]
        let nf: TDeger = f1 { v in
            switch v {
            case .sayi(let x): return .desen(.sabit(Kontrol(n: x)))
            case .yazi(let s): return .desen(Pat.mini(s, nKontrol))
            case .desen(let p): return .desen(p)
            default: throw TidalHata("n değeri")
            }
        }
        y["n"] = nf; y["note"] = nf
        let sf: TDeger = f1 { v in
            guard case .yazi(let s) = v else { throw TidalHata("s bir dize ister") }
            return .desen(Pat.mini(s) { Kontrol(s: $0) })
        }
        y["s"] = sf; y["sound"] = sf
        y["gain"] = denetim { Kontrol(gain: $0) }
        y["pan"] = denetim { Kontrol(pan: $0) }
        y["legato"] = denetim { Kontrol(legato: $0) }
        y["octave"] = denetim { Kontrol(octave: $0) }
        y["delay"] = denetim { Kontrol(delay: $0) }
        y["room"] = y["delay"]

        y["silence"] = .desen(.sessiz)
        y["id"] = f1 { $0 }
        y["rev"] = pd { $0.ters() }
        y["palindrome"] = pd { p in let r = p.ters(); return Pat { c in (c % 2 == 0 ? p : r).sorgu(c) } }
        y["fast"] = f2 { k, p in .desen(try p.desenOl().hizli(try k.sayiOl())) }
        y["density"] = y["fast"]
        y["hurry"] = y["fast"]
        y["slow"] = f2 { k, p in let x = try k.sayiOl(); return .desen(try p.desenOl().hizli(x == 0 ? 0 : 1 / x)) }
        y["ply"] = f2 { k, p in .desen(try p.desenOl().ply(Int(try k.sayiOl()))) }
        y["iter"] = f2 { k, p in
            let n = max(1, Int(try k.sayiOl())), q = try p.desenOl()
            let parcalar = (0..<n).map { q.kaydir(-Double($0) / Double(n)) }
            return .desen(Pat { c in parcalar[((c % n) + n) % n].sorgu(c) })
        }
        y["degradeBy"] = f2 { a, p in let t = tuz(); return .desen(try p.desenOl().seyrelt(try a.sayiOl(), tuz: t)) }
        y["degrade"] = pd { $0.seyrelt(0.5, tuz: tuz()) }
        y["sometimesBy"] = f3 { a, f, p in
            let t = tuz(), q = try p.desenOl(); return .desen(q.secerek(try a.sayiOl(), try fp(f)(q), tuz: t))
        }
        for (ad, olas) in [("sometimes", 0.5), ("often", 0.75), ("rarely", 0.25), ("almostNever", 0.1),
                           ("almostAlways", 0.9), ("always", 1.0), ("never", 0.0)] {
            y[ad] = f2 { f, p in let t = tuz(), q = try p.desenOl(); return .desen(q.secerek(olas, try fp(f)(q), tuz: t)) }
        }
        y["every"] = f3 { n, f, p in
            let k = max(1, Int(try n.sayiOl())), q = try p.desenOl(), g = try fp(f)(q)
            return .desen(Pat { c in (c % k == 0 ? g : q).sorgu(c) })
        }
        y["whenmod"] = .fn { a in .fn { b in .fn { f in .fn { p in
            let x = max(1, Int(try a.sayiOl())), z = Int(try b.sayiOl())
            let q = try p.desenOl(), g = try fp(f)(q)
            return .desen(Pat { c in (((c % x) + x) % x >= z ? g : q).sorgu(c) })
        } } } }
        y["off"] = f3 { t, f, p in
            let q = try p.desenOl()
            return .desen(.yigin([q, try fp(f)(q.kaydir(try t.sayiOl()))]))
        }
        y["superimpose"] = f2 { f, p in let q = try p.desenOl(); return .desen(.yigin([q, try fp(f)(q)])) }
        y["jux"] = f2 { f, p in
            let q = try p.desenOl()
            let sol = q.birlestir(.sabit(Kontrol(pan: 0.15))) { $0.ustune($1) }
            let sag = try fp(f)(q).birlestir(.sabit(Kontrol(pan: 0.85))) { $0.ustune($1) }
            return .desen(.yigin([sol, sag]))
        }
        y["chunk"] = f3 { n, f, p in
            let k = max(1, Int(try n.sayiOl())), q = try p.desenOl(), g = try fp(f)(q)
            return .desen(Pat { c in
                let i = Double(((c % k) + k) % k) / Double(k), j = i + 1 / Double(k)
                let ic: (TOlay) -> Bool = { $0.bas >= i - 1e-9 && $0.bas < j - 1e-9 }
                return (q.sorgu(c).filter { !ic($0) } + g.sorgu(c).filter(ic)).sorted { $0.bas < $1.bas }
            })
        }
        y["stack"] = f1 { l in
            guard case .liste(let a) = l else { return .desen(try l.desenOl()) }
            return .desen(.yigin(try a.map { try $0.desenOl() }))
        }
        y["cat"] = f1 { l in
            guard case .liste(let a) = l else { return .desen(try l.desenOl()) }
            return .desen(.sira(try a.map { try $0.desenOl() }))
        }
        y["slowcat"] = y["cat"]
        y["fastcat"] = f1 { l in
            guard case .liste(let a) = l else { return .desen(try l.desenOl()) }
            return .desen(Pat.sira(try a.map { try $0.desenOl() }).hizli(Double(max(1, a.count))))
        }
        return y
    }

    // MARK: İşleçler

    static let oncelik: [String: (Int, Bool)] = [  // (öncelik, sağa bağlı)
        "$": (0, true), "#": (1, false), "|>": (1, false), "|<": (1, false),
        "~>": (5, false), "<~": (5, false),
        "+": (6, false), "-": (6, false), "|+": (6, false), "|-": (6, false), "|+|": (6, false), "+|": (6, false),
        "*": (7, false), "/": (7, false), ".": (9, true),
    ]

    static func islec(_ op: String, _ a: TDeger, _ b: TDeger) throws -> TDeger {
        switch op {
        case "$": return try a.cagir(b)
        case ".":
            let f = try a.fnOl(), g = try b.fnOl()
            return .fn { x in try f(try g(x)) }
        case "#", "|>": return .desen(try a.desenOl().birlestir(try b.desenOl()) { $0.ustune($1) })
        case "|<": return .desen(try a.desenOl().birlestir(try b.desenOl()) { $1.ustune($0) })
        case "~>", "<~":
            let isaret = op == "~>" ? 1.0 : -1.0
            return .desen(try b.desenOl().kaydir(isaret * (try a.sayiOl())))
        case "+", "-", "|+", "|-", "|+|", "+|":
            let isaret: Double = op.contains("-") ? -1 : 1
            if case .sayi(let x) = a, case .sayi(let y) = b { return .sayi(x + isaret * y) }
            return .desen(try a.desenOl().birlestir(try b.desenOl()) { $0.topla($1, isaret) })
        case "*":
            if case .sayi(let x) = a, case .sayi(let y) = b { return .sayi(x * y) }
            throw TidalHata("* yalnızca sayılarda")
        case "/":
            if case .sayi(let x) = a, case .sayi(let y) = b, y != 0 { return .sayi(x / y) }
            throw TidalHata("/ yalnızca sayılarda")
        default: throw TidalHata("bilinmeyen işleç \(op)")
        }
    }

    // MARK: Ayrıştırıcı

    enum Simge: Equatable { case sayi(Double), yazi(String), ad(String), islec(String), ac, kapa, kac, kkapa, virgul }

    static func simgeler(_ s: String) throws -> [Simge] {
        let c = Array(s)
        var i = 0
        var out: [Simge] = []
        let islecHarf: Set<Character> = ["$", "#", "|", "+", "-", "*", "/", "~", ">", "<", "."]
        while i < c.count {
            let ch = c[i]
            if ch.isWhitespace { i += 1; continue }
            if ch == "\"" {
                var j = i + 1
                while j < c.count, c[j] != "\"" { j += 1 }
                guard j < c.count else { throw TidalHata("kapanmayan tırnak") }
                out.append(.yazi(String(c[(i + 1)..<j]))); i = j + 1; continue
            }
            if ch.isNumber {
                var j = i
                while j < c.count, c[j].isNumber || (c[j] == "." && j + 1 < c.count && c[j + 1].isNumber) { j += 1 }
                out.append(.sayi(Double(String(c[i..<j])) ?? 0)); i = j; continue
            }
            if ch.isLetter || ch == "_" {
                var j = i
                while j < c.count, c[j].isLetter || c[j].isNumber || c[j] == "_" || c[j] == "'" { j += 1 }
                out.append(.ad(String(c[i..<j]))); i = j; continue
            }
            switch ch {
            case "(": out.append(.ac); i += 1; continue
            case ")": out.append(.kapa); i += 1; continue
            case "[": out.append(.kac); i += 1; continue
            case "]": out.append(.kkapa); i += 1; continue
            case ",": out.append(.virgul); i += 1; continue
            default: break
            }
            if islecHarf.contains(ch) {
                var j = i
                while j < c.count, islecHarf.contains(c[j]) { j += 1 }
                let op = String(c[i..<j])
                guard oncelik[op] != nil else { throw TidalHata("bilinmeyen işleç \(op)") }
                out.append(.islec(op)); i = j; continue
            }
            throw TidalHata("beklenmeyen karakter \(ch)")
        }
        return out
    }

    struct Ayristirici {
        let s: [Simge]
        var i = 0
        let ortam: [String: TDeger]

        var bak: Simge? { i < s.count ? s[i] : nil }

        mutating func ifade(_ enAz: Int = 0) throws -> TDeger {
            var sol = try uygulama()
            while case .islec(let op)? = bak, let (p, sag) = oncelik[op], p >= enAz {
                // Sol kesit "(x +)" için: işleçten sonra ")" geliyorsa dur.
                if i + 1 < s.count, s[i + 1] == .kapa { break }
                i += 1
                let r = try ifade(sag ? p : p + 1)
                sol = try islec(op, sol, r)
            }
            return sol
        }

        func atomBaslar(_ x: Simge?) -> Bool {
            switch x {
            case .sayi?, .yazi?, .ad?, .ac?, .kac?: return true
            default: return false
            }
        }

        mutating func uygulama() throws -> TDeger {
            var f = try atom()
            while atomBaslar(bak) {
                let a = try atom()
                f = try f.cagir(a)
            }
            return f
        }

        mutating func atom() throws -> TDeger {
            guard let t = bak else { throw TidalHata("ifade yarım kaldı") }
            i += 1
            switch t {
            case .sayi(let x): return .sayi(x)
            case .yazi(let y): return .yazi(y)
            case .ad(let a):
                guard let v = ortam[a] else { throw TidalHata("bilinmeyen: \(a)") }
                return v
            case .kac:
                var l: [TDeger] = []
                if bak == .kkapa { i += 1; return .liste([]) }
                while true {
                    l.append(try ifade())
                    if bak == .virgul { i += 1; continue }
                    guard bak == .kkapa else { throw TidalHata("] bekleniyordu") }
                    i += 1; break
                }
                return .liste(l)
            case .ac:
                // Sağ kesit: (# gain 0.8), (|+ n 7), (0.25 ~>) — ya da eksi sayı (-0.25).
                if case .islec(let op)? = bak {
                    i += 1
                    if op == "-", case .sayi(let x)? = bak, i + 1 < s.count, s[i + 1] == .kapa {
                        i += 2; return .sayi(-x)
                    }
                    let r = try ifade((oncelik[op]?.0 ?? 0) + 1)
                    guard bak == .kapa else { throw TidalHata(") bekleniyordu") }
                    i += 1
                    return .fn { x in try islec(op, x, r) }
                }
                let e = try ifade()
                if case .islec(let op)? = bak, i + 1 < s.count, s[i + 1] == .kapa {
                    i += 2
                    return .fn { y in try islec(op, e, y) }
                }
                guard bak == .kapa else { throw TidalHata(") bekleniyordu") }
                i += 1
                return e
            default: throw TidalHata("beklenmeyen simge")
            }
        }
    }

    static func degerlendir(_ kod: String) throws -> Pat {
        var a = Ayristirici(s: try simgeler(kod), ortam: yerlesikler())
        let v = try a.ifade()
        guard a.i == a.s.count else { throw TidalHata("fazladan simge") }
        return try v.desenOl()
    }
}

/// Bir Tidal programı: dN satırları.
struct TidalProgram {
    struct Satir {
        var ad: String
        var kod: String
        var desen: Pat
        var enerji: ClosedRange<Double>
    }
    var satirlar: [Satir] = []
    var hatalar: [String] = []

    /// Metni ayrıştır. Hatalı satır atlanır (hata listesine yazılır), gerisi çalar.
    static func coz(_ metin: String) -> TidalProgram {
        var p = TidalProgram()
        var bloklar: [(String, String)] = []
        for ham in metin.components(separatedBy: .newlines) {
            let t = ham.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || t.hasPrefix("--") || t == "hush" { continue }
            if let r = t.range(of: #"^d\d+\s*\$"#, options: .regularExpression) {
                bloklar.append((String(t[..<r.upperBound].dropLast()).trimmingCharacters(in: .whitespaces),
                                String(t[r.upperBound...])))
            } else if !bloklar.isEmpty, ham.first?.isWhitespace == true {
                bloklar[bloklar.count - 1].1 += " " + t
            } else {
                p.hatalar.append("dN $ ile başlamayan satır: \(t.prefix(40))")
            }
        }
        for (ad, govde) in bloklar {
            var kod = govde
            var enerji: ClosedRange<Double> = 0...1
            if let r = kod.range(of: "--") {
                let yorum = kod[r.upperBound...].lowercased()
                kod = String(kod[..<r.lowerBound])
                if let m = yorum.range(of: #"enerji\s*[0-9.]+(\s*-\s*[0-9.]+)?"#, options: .regularExpression) {
                    let sayilar = yorum[m].split(whereSeparator: { !$0.isNumber && $0 != "." }).compactMap { Double($0) }
                    if let a = sayilar.first { enerji = a...(sayilar.count > 1 ? max(a, sayilar[1]) : 1) }
                }
            }
            do {
                let d = try Tidal.degerlendir(kod)
                p.satirlar.append(Satir(ad: ad, kod: govde.trimmingCharacters(in: .whitespaces), desen: d, enerji: enerji))
            } catch {
                p.hatalar.append("\(ad): \(error)")
            }
        }
        return p
    }

    var metin: String { satirlar.map { "\($0.ad) $ \($0.kod)" }.joined(separator: "\n") }
}
