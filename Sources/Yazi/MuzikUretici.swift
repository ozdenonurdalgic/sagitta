import Foundation

/// Üretken besteci: aynı duygu her seferinde tanınır kalır ama müzik tekrarlamaz.
/// Oturum tohumu her açılışta yenidir. Müzik bölümlerden oluşur (8 ya da 16 ölçü); her bölüm bir akor dizisi,
/// bir motif, katman çeşitleri ve bir arpej şekli seçer. Ezgi, motiften dört ölçülük cümleler kurar:
/// motif → çeşitleme → karşıtlık → kapanış (kök ya da üçlüde uzun nota).
/// Saf mantık; çıktı MuzikDesen mini-notasyonudur. Sınama: scripts/test/muzik_test.swift.

/// Küçük, hızlı, tohumlanabilir rastgele sayı üreteci (SplitMix64).
struct Zar: RandomNumberGenerator {
    var durum: UInt64
    init(_ tohum: UInt64) { durum = tohum }
    mutating func next() -> UInt64 {
        durum &+= 0x9E37_79B9_7F4A_7C15
        var z = durum
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func olasilik(_ p: Double) -> Bool { Double.random(in: 0..<1, using: &self) < p }
    mutating func sec<T>(_ a: [T]) -> T { a[Int.random(in: 0..<a.count, using: &self)] }
}

/// Bir motif: 8 sekizlik adım, her biri akor kökünden gam derecesi ya da sus (nil).
typealias Motif = [Int?]

enum Uretici {
    /// Akor sesleri (kökten derece): güçlü zamanlarda bunlara çekilir.
    static let akorSesleri = [0, 2, 4, 7, 9]

    /// Ritim kalıpları (x = nota, . = sus), 8 sekizlik.
    static let ritimler = ["x.xx.x..", "x..x..x.", "x.x.x...", "..x.xx.x", "x...x.x.", "xx.x..x.", "x..xx...",
                           ".x.x.xx.", "x.x..xx.", "x....x.x"]

    /// Kurallı motif: ritim kalıbı + akor seslerine yaslanan rastgele yürüyüş.
    static func motif(_ z: inout Zar, aralik: ClosedRange<Int> = -2...9) -> Motif {
        let r = Array(z.sec(ritimler))
        var d = z.sec([0, 2, 4, 4, 7])
        var m: Motif = []
        for (i, c) in r.enumerated() {
            guard c == "x" else { m.append(nil); continue }
            if !m.isEmpty {
                let adim = z.sec([-2, -1, -1, 1, 1, 2, 2, 3, -3, 0])
                d += adim
                if i % 4 == 0, !akorSesleri.contains(d) {      // güçlü zaman: en yakın akor sesine
                    d = akorSesleri.min { abs($0 - d) < abs($1 - d) }!
                }
            }
            d = min(aralik.upperBound, max(aralik.lowerBound, d))
            m.append(d)
        }
        return m
    }

    /// Dışarıdan gelen (yerel modelin) motifini doğrula; işe yaramazsa nil.
    static func dogrula(_ a: [Int]) -> Motif? {
        guard a.count >= 8 else { return nil }
        let m: Motif = a.prefix(8).map { $0 < 0 ? nil : min(9, $0) }
        let notalar = m.compactMap { $0 }
        guard notalar.count >= 3, Set(notalar).count >= 2 else { return nil }
        // Ardışık büyük sıçramaları yumuşat (> 5 derece).
        var out = m
        var son: Int?
        for i in 0..<8 {
            guard let v = out[i] else { continue }
            if let s = son, abs(v - s) > 5 { out[i] = s + (v > s ? 3 : -3) }
            son = out[i]
        }
        return out
    }

    /// Cümlenin p. ölçüsü (0…3) için ezgi deseni.
    static func olcu(_ m: Motif, p: Int, enerji: Double, _ z: inout Zar) -> String {
        var a = m
        switch p % 4 {
        case 0:
            break
        case 1:
            // Çeşitleme: üçlü kaydır, son yarıyı değiştir ya da ters çevir.
            switch Int.random(in: 0..<3, using: &z) {
            case 0: a = a.map { $0.map { $0 + 2 } }
            case 1:
                var d = a.compactMap { $0 }.first ?? 0
                for i in 4..<8 where a[i] != nil { d += z.sec([-1, 1, 2, -2]); a[i] = max(-2, min(9, d)) }
            default:
                let ilk = a.compactMap { $0 }.first ?? 0
                a = a.map { $0.map { max(-2, min(9, 2 * ilk - $0)) } }
            }
        case 2:
            // Karşıtlık: yeni bir parça, motifin ilk notasından yürür.
            var y = motif(&z)
            if let ilk = a.compactMap({ $0 }).first, let i = y.firstIndex(where: { $0 != nil }) { y[i] = ilk }
            a = y
        default:
            // Kapanış: ilk yarı motif, sonra köke (ya da üçlüye) uzun iniş.
            for i in 4..<8 { a[i] = nil }
            a[4] = z.olasilik(0.7) ? 0 : 2
        }
        // Enerji: düşükte zayıf zamanlardan nota düşer, yüksekte geçiş notası eklenir.
        var parca: [String] = []
        for i in 0..<8 {
            guard let v = a[i] else { parca.append("~"); continue }
            if i % 2 == 1, enerji < 0.3, z.olasilik(0.45) { parca.append("~"); continue }
            if enerji > 0.55, i < 7, a[i + 1] == nil, z.olasilik(0.35 * enerji) {
                parca.append("[\(v) \(v + z.sec([-1, 1]))]")
            } else { parca.append("\(v)") }
        }
        return parca.joined(separator: " ")
    }

    /// Arpej şekli: akor seslerinden 8 adım.
    static func arpej(_ z: inout Zar) -> String {
        let sesler = z.sec([[0, 2, 4, 7], [0, 4, 7, 9], [0, 2, 4, 6], [-3, 0, 2, 4], [0, 4, 6, 9]])
        let sekil: [Int]
        switch Int.random(in: 0..<4, using: &z) {
        case 0: sekil = [0, 1, 2, 3, 2, 1, 0, 1]
        case 1: sekil = [0, 2, 1, 3, 0, 2, 1, 3]
        case 2: sekil = [0, 1, 2, 3, 3, 2, 1, 0]
        default: sekil = [0, 2, 3, 1, 2, 0, 3, 2]
        }
        return sekil.enumerated().map { i, k in
            let v = "\(sesler[k])"
            return i % 2 == 1 && z.olasilik(0.25) ? v + "?" : v
        }.joined(separator: " ")
    }
}

/// Bir bölümün kararları.
struct Bolum {
    var bas: Int             // genel ölçü sayacında başlangıç
    var uzunluk: Int         // ölçü (8 ya da 16)
    var ilerleyis: [Int]
    var transpoz: Int        // yarım ses
    var bpm: Double
    var program: TidalProgram
    var kaynak: String       // "üretici", "yerel model", "kendi kodun"
}

/// Ruh hâlinin malzemesi: canlı kodlayıcı her bölümde bunlardan Tidal kodu yazar.
struct Palet {
    var ezgiSes: [String]
    var ezgiOktav: Int
    var ezgiLegato = 2.0
    var arpejSes: [String]
    var arpejOktav: Int
    var arpejEnerji = 0.35
    var padAkor: [String]
    var padOktav: Int
    var bas: [String]
    var basEnerji = 0.5
    /// Hazır satırlar (gövde; "-- enerji" dahil olabilir). Her bölüm her gruptan rastgele biri.
    var eslik: [String] = []
    var ritim: [[String]] = []
    var ezgiDonusum: [String]
    var oklidHh = false
}

extension Uretici {
    /// Bölümün Tidal programı. `yerel` yerel modelin önerdiği ezgi satırıdır (gövde, "d2 $" olmadan).
    static func program(_ p: Palet, uzunluk: Int, _ z: inout Zar, yerel: String?) -> String {
        var satir: [String] = []
        func f(_ x: Double) -> String { String(format: "%.2f", x) }
        // Pad
        satir.append("d1 $ n \"\(z.sec(p.padAkor))\" # s \"pad\" # octave \(p.padOktav) # legato 1.15 # gain 0.5")
        // Ezgi: iki cümle (8 ölçü); ikincisi motifin çeşitlemesi.
        let ses = z.sec(p.ezgiSes)
        var m = motif(&z)
        var olculer: [String] = []
        for c in 0..<2 {
            if c == 1, z.olasilik(0.5) { m = m.map { $0.map { $0 + z.sec([0, 2, -2]) } } }
            for k in 0..<4 { olculer.append("[" + olcu(m, p: k, enerji: 0.5, &z) + "]") }
        }
        let govde = "n \"<\(olculer.joined(separator: " "))>\" # s \"\(ses)\" # octave \(p.ezgiOktav)"
            + " # legato \(f(p.ezgiLegato)) # gain 0.55 # delay 0.25"
        let ezgi = yerel ?? (z.sec(p.ezgiDonusum) + govde)
        satir.append("d2 $ \(ezgi)  -- enerji 0.3")
        satir.append("d3 $ degradeBy 0.4 $ \(govde)  -- enerji 0-0.3")
        // Arpej
        let a1 = arpej(&z), a2 = z.olasilik(0.5) ? arpej(&z) : a1
        let arpSar = z.sec(["", "sometimesBy 0.2 (ply 2) $ ", "every 4 rev $ ", "rarely (0.125 ~>) $ "])
        satir.append("d4 $ \(arpSar)n \"<[\(a1)] [\(a2)]>\" # s \"\(z.sec(p.arpejSes))\" # octave \(p.arpejOktav)"
                     + " # legato 1.5 # gain 0.32 # pan \(f(0.3 + 0.4 * Double.random(in: 0...1, using: &z))) # delay 0.2  -- enerji \(f(p.arpejEnerji))")
        if !p.eslik.isEmpty { satir.append("d5 $ " + z.sec(p.eslik)) }
        satir.append("d6 $ n \"\(z.sec(p.bas))\" # s \"bas\" # octave 3 # legato 0.9 # gain 0.45 # delay 0  -- enerji \(f(p.basEnerji))")
        for (i, grup) in p.ritim.enumerated() where !grup.isEmpty { satir.append("d\(7 + i) $ " + z.sec(grup)) }
        if p.oklidHh {
            let k = z.sec([3, 5, 5, 7]), r = Int.random(in: 0..<4, using: &z)
            satir.append("d12 $ sometimesBy 0.25 (fast 2) $ s \"hh(\(k),8,\(r))\" # gain 0.35 # pan 0.7  -- enerji 0.7")
        }
        _ = uzunluk
        return satir.joined(separator: "\n")
    }
}
