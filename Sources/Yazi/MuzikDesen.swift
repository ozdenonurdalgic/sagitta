import Foundation

/// TidalCycles'ın mini-notasyonuna benzeyen küçük bir desen dili. Bir desen bir "döngü"yü (burada bir ölçü) böler:
///
///     "0 2 4 ~"          dört eşit adım, sonuncusu sus
///     "0 [2 4] 7"        köşeli parantez adımı alt bölümlere ayırır
///     "<0 3 5>"          her döngüde sıradaki (döngü 0 → 0, döngü 1 → 3 …)
///     "hh*4" "0/2"       hızlandır / yavaşlat (tam sayı)
///     "0!3 2"            tekrar: "0 0 0 2"
///     "4?" "4?0.3"       olasılıkla çal (döngüye göre belirlenimli; aynı döngü hep aynı çıkar)
///     "[0, 4, 7]"        virgül: aynı anda (katman)
///     "bd(3,8)"          öklid ritmi (3 vuruş 8 adıma), "bd(3,8,2)" kaydırmalı
///     "0@3 2"  "0 _ _ 2" uzatma (pay)
///     "[0 | 2 | 4]"      her döngüde rastgele biri (oturum tohumuna bağlı)
///
/// Saf mantık; ses ya da arayüz bilmez (sınama: scripts/test/muzik_test.swift).
indirect enum Desen: Equatable {
    case atom(String)
    case sus
    case dizi([Desen])
    case sira([Desen])
    case yigin([Desen])
    case hizli(Desen, Int)
    case yavas(Desen, Int)
    case belki(Desen, Double)
    case agirlikli([Desen], [Double])   // "a@3 b": a üç pay, b bir pay
    case secim([Desen])                 // "[a | b]": her döngü rastgele biri

    struct Olay: Equatable {
        /// Döngü içindeki başlangıç ve süre (0…1).
        var bas: Double
        var sure: Double
        var deger: String
    }

    /// Ayrıştır; hatalıysa sus döner (çalarken çökmesin).
    static func coz(_ s: String) -> Desen {
        var p = Ayristirici(Array(s))
        return p.yigin(bitis: nil)
    }

    /// `dongu` numaralı döngünün olayları, başlangıca göre sıralı.
    func olaylar(dongu: Int) -> [Olay] {
        var out: [Olay] = []
        topla(dongu: dongu, bas: 0, sure: 1, tohum: 0, &out)
        return out.sorted { $0.bas < $1.bas }
    }

    private func topla(dongu: Int, bas: Double, sure: Double, tohum: UInt64, _ out: inout [Olay]) {
        switch self {
        case .atom(let v):
            out.append(Olay(bas: bas, sure: sure, deger: v))
        case .sus:
            break
        case .dizi(let cs):
            guard !cs.isEmpty else { return }
            let d = sure / Double(cs.count)
            for (i, c) in cs.enumerated() {
                c.topla(dongu: dongu, bas: bas + Double(i) * d, sure: d, tohum: Desen.karistir(tohum, UInt64(i + 1)), &out)
            }
        case .sira(let cs):
            guard !cs.isEmpty else { return }
            let i = ((dongu % cs.count) + cs.count) % cs.count
            // Sıradaki öğenin kendi iç döngüsü, bu öğenin kaçıncı kez çalındığıdır.
            let ic = Desen.tabanBol(dongu, cs.count)
            cs[i].topla(dongu: ic, bas: bas, sure: sure, tohum: Desen.karistir(tohum, UInt64(i + 101)), &out)
        case .yigin(let cs):
            for (i, c) in cs.enumerated() {
                c.topla(dongu: dongu, bas: bas, sure: sure, tohum: Desen.karistir(tohum, UInt64(i + 1001)), &out)
            }
        case .hizli(let c, let n):
            guard n > 0 else { return }
            let d = sure / Double(n)
            for i in 0..<n {
                c.topla(dongu: dongu * n + i, bas: bas + Double(i) * d, sure: d, tohum: tohum, &out)
            }
        case .yavas(let c, let n):
            guard n > 0 else { return }
            // Çocuk n döngüye yayılır; bu döngüye düşen dilimi al, başlangıcı dilimde olanları tut.
            let parca = ((dongu % n) + n) % n
            var ic: [Olay] = []
            c.topla(dongu: Desen.tabanBol(dongu, n), bas: bas - Double(parca) * sure, sure: sure * Double(n),
                    tohum: tohum, &ic)
            let son = bas + sure
            for o in ic where o.bas >= bas - 1e-9 && o.bas < son - 1e-9 {
                out.append(Olay(bas: o.bas, sure: min(o.sure, son - o.bas), deger: o.deger))
            }
        case .agirlikli(let cs, let ws):
            let top = ws.reduce(0, +)
            guard top > 0 else { return }
            var t = bas
            for (i, c) in cs.enumerated() {
                let d = sure * ws[i] / top
                c.topla(dongu: dongu, bas: t, sure: d, tohum: Desen.karistir(tohum, UInt64(i + 1)), &out)
                t += d
            }
        case .secim(let cs):
            guard !cs.isEmpty else { return }
            let h = Desen.karistir(Desen.karistir(tohum, Desen.oturum), UInt64(bitPattern: Int64(dongu)) &+ 0xC401)
            cs[Int(h % UInt64(cs.count))].topla(dongu: dongu, bas: bas, sure: sure, tohum: tohum, &out)
        case .belki(let c, let p):
            let h = Desen.karistir(Desen.karistir(tohum, Desen.oturum), UInt64(bitPattern: Int64(dongu)) &+ 0x51ED)
            let r = Double(h % 10_000) / 10_000
            if r < p { c.topla(dongu: dongu, bas: bas, sure: sure, tohum: tohum, &out) }
        }
    }

    /// Oturum tohumu: ? ve | her açılışta başka sonuç versin (aynı oturumda belirlenimli).
    nonisolated(unsafe) static var oturum: UInt64 = 0

    /// Öklid ritmi (Bjorklund eşdeğeri, Tidal ile aynı yerleşim): k vuruş n adıma, r kaydırma.
    static func oklid(_ k: Int, _ n: Int, _ r: Int = 0) -> [Bool] {
        guard n > 0 else { return [] }
        let k = max(0, min(n, k))
        var a: [[Bool]] = Array(repeating: [true], count: k)
        var b: [[Bool]] = Array(repeating: [false], count: n - k)
        while b.count > 1 {
            let m = min(a.count, b.count)
            let yeni = (0..<m).map { a[$0] + b[$0] }
            let kalan = a.count > m ? Array(a[m...]) : Array(b[m...])
            a = yeni; b = kalan
        }
        let d = (a + b).flatMap { $0 }
        let rr = ((r % n) + n) % n
        return Array(d[rr...] + d[..<rr])
    }

    static func tabanBol(_ a: Int, _ b: Int) -> Int { a >= 0 ? a / b : -((-a + b - 1) / b) }

    static func karistir(_ a: UInt64, _ b: UInt64) -> UInt64 {
        var x = a &* 0x9E37_79B9_7F4A_7C15 ^ (b &+ 0x632B_E59B_D9B4_E019)
        x ^= x >> 30; x = x &* 0xBF58_476D_1CE4_E5B9
        x ^= x >> 27; x = x &* 0x94D0_49BB_1331_11EB
        return x ^ (x >> 31)
    }
}

private struct Ayristirici {
    let c: [Character]
    var i = 0
    init(_ c: [Character]) { self.c = c }

    mutating func bosluk() { while i < c.count, c[i].isWhitespace { i += 1 } }

    /// virgülle ayrılmış diziler
    mutating func yigin(bitis: Character?) -> Desen {
        var parcalar = [dizi(bitis: bitis)]
        while i < c.count, c[i] == "," {
            i += 1
            parcalar.append(dizi(bitis: bitis))
        }
        return parcalar.count == 1 ? parcalar[0] : .yigin(parcalar)
    }

    mutating func dizi(bitis: Character?) -> Desen {
        // "|" ile ayrılmış seçenekler varsa: her döngü rastgele biri.
        var secenekler = [tekDizi(bitis: bitis)]
        while i < c.count, c[i] == "|" {
            i += 1
            secenekler.append(tekDizi(bitis: bitis))
        }
        return secenekler.count == 1 ? secenekler[0] : .secim(secenekler)
    }

    mutating func tekDizi(bitis: Character?) -> Desen {
        var ogeler: [Desen] = []
        var paylar: [Double] = []
        while true {
            bosluk()
            guard i < c.count else { break }
            let ch = c[i]
            if ch == "," || ch == "|" || ch == bitis || ch == "]" || ch == ">" { break }
            if ch == "_", !paylar.isEmpty { i += 1; paylar[paylar.count - 1] += 1; continue }
            guard var t = terim() else { i += 1; continue }
            // son ekler
            var tekrar = 1
            var pay = 1.0
            while i < c.count {
                let s = c[i]
                if s == "*" { i += 1; t = .hizli(t, max(1, Int(sayi() ?? 1))) }
                else if s == "/" { i += 1; t = .yavas(t, max(1, Int(sayi() ?? 1))) }
                else if s == "?" { i += 1; t = .belki(t, sayi() ?? 0.5) }
                else if s == "@" { i += 1; pay = max(0.01, sayi() ?? 1) }
                else if s == "(" {
                    // öklid: (k,n) ya da (k,n,r)
                    i += 1
                    var sayilar: [Int] = []
                    while i < c.count, c[i] != ")" {
                        bosluk()
                        let neg = i < c.count && c[i] == "-"
                        if neg { i += 1 }
                        if let v = sayi() { sayilar.append(neg ? -Int(v) : Int(v)) } else if i < c.count, c[i] != ")" { i += 1 }
                        bosluk()
                        if i < c.count, c[i] == "," { i += 1 }
                    }
                    if i < c.count { i += 1 }
                    if sayilar.count >= 2 {
                        let d = Desen.oklid(sayilar[0], sayilar[1], sayilar.count > 2 ? sayilar[2] : 0)
                        t = .dizi(d.map { $0 ? t : .sus })
                    }
                }
                else if s == "!" {
                    i += 1
                    if let n = sayi() { tekrar += max(1, Int(n)) - 1 } else { tekrar += 1 }
                } else { break }
            }
            for _ in 0..<tekrar { ogeler.append(t); paylar.append(pay) }
        }
        if ogeler.count == 1 { return ogeler[0] }
        if paylar.contains(where: { $0 != 1 }) { return .agirlikli(ogeler, paylar) }
        return .dizi(ogeler)
    }

    mutating func terim() -> Desen? {
        let ch = c[i]
        if ch == "[" {
            i += 1
            let d = yigin(bitis: "]")
            if i < c.count, c[i] == "]" { i += 1 }
            return d
        }
        if ch == "<" {
            i += 1
            let d = yigin(bitis: ">")
            if i < c.count, c[i] == ">" { i += 1 }
            if case .dizi(let cs) = d { return .sira(cs) }
            return .sira([d])
        }
        if ch == "~" { i += 1; return .sus }
        var s = ""
        while i < c.count, c[i].isLetter || c[i].isNumber || c[i] == "." || c[i] == "-" || c[i] == "#" || c[i] == "'" {
            s.append(c[i]); i += 1
        }
        return s.isEmpty ? nil : .atom(s)
    }

    mutating func sayi() -> Double? {
        var s = ""
        while i < c.count, c[i].isNumber || c[i] == "." { s.append(c[i]); i += 1 }
        return Double(s)
    }
}
