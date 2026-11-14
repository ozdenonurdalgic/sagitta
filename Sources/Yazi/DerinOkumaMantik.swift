import Foundation

// Derin okuma (fn 3): yazının kendisi yan yana iki kopya olarak, şaşı bakışla derin görünür.
// Burada yalnızca saf mantık var: metnin hangi parçası ne kadar önde. Çizim DerinOkuma.swift'te.
//
// Derinlik anlamdan gelir:
//   şu anki cümle (İleri modda son cümle; serbest modda imlecin cümlesi) en önde,
//   onun paragrafı biraz geride, eski paragraflar giderek daha geride,
//   ⟦notlar⟧ metnin önünde ayrı bir katmanda süzülür.
// z: 0 ekran düzlemi, artı öne, eksi geriye.

enum DerinOkumaMantik {
    enum Tur: Equatable { case metin, simdiki, not }

    struct Parca: Equatable {
        let range: NSRange
        let z: Double
        let tur: Tur
    }

    static let simdikiZ = 1.0
    static let paragrafZ = 0.45
    static let notZ = 1.35
    static let adim = 0.3
    static let enGeri = -0.75

    /// Paragraf derinliği: şu anki paragraf `paragrafZ`; her eski paragraf `adim` kadar geride, en çok `enGeri`.
    /// Şu anki paragraftan sonrakiler (serbest modda imleç ortadaysa) aynı kuralla, uzaklığa göre.
    static func paragrafDerinligi(uzaklik: Int) -> Double {
        max(enGeri, paragrafZ - adim * Double(abs(uzaklik)))
    }

    /// Metni derinlik parçalarına böler. `imlec`: şu anki cümleyi belirleyen konum (İleri modda metnin sonu).
    /// Bismillah satırı (varsa) dışarıda kalır; boş paragraflar parça üretmez. Parçalar sıralı ve örtüşmez.
    static func parcalar(_ ns: NSString, imlec: Int) -> [Parca] {
        let paras = paragraflar(ns)
        guard !paras.isEmpty else { return [] }
        let loc = min(max(0, imlec), ns.length)
        // İmlecin paragrafı: içinde olduğu ya da ondan önceki son paragraf.
        var cur = paras.count - 1
        for (i, p) in paras.enumerated() {
            if loc < p.location { cur = max(0, i - 1); break }
            if loc <= p.upperBound { cur = i; break }
        }
        // Şu anki cümle: imlecin içinde ya da hemen önünde biten cümle.
        let sents = ReadingLogic.sentences(ns, in: paras[cur])
        var simdiki: NSRange?
        for s in sents where s.location <= loc { simdiki = s }
        if simdiki == nil { simdiki = sents.first }

        var out: [Parca] = []
        for (i, p) in paras.enumerated() {
            let z = paragrafDerinligi(uzaklik: i - cur)
            // Paragrafı şu anki cümle ve notlarla böl.
            var kesik: [(NSRange, Double, Tur)] = []
            if i == cur, let s = simdiki { kesik.append((s, simdikiZ, .simdiki)) }
            for n in notlar(ns, in: p) { kesik.append((n, notZ, .not)) }
            out += bol(p, z: z, ustune: kesik)
        }
        return out
    }

    /// Gösterilecek paragraflar: bismillahtan sonra, boş olmayan (yalnızca nottan oluşanlar dahil).
    static func paragraflar(_ ns: NSString) -> [NSRange] {
        var out: [NSRange] = []
        let start = ReadingLogic.bodyStart(ns)
        guard start < ns.length else { return [] }
        ns.enumerateSubstrings(in: NSRange(location: start, length: ns.length - start),
                               options: [.byParagraphs, .substringNotRequired]) { _, r, _, _ in
            if !ns.substring(with: r).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { out.append(r) }
        }
        return out
    }

    /// Paragraf içindeki kapalı ⟦notlar⟧.
    static func notlar(_ ns: NSString, in p: NSRange) -> [NSRange] {
        var out: [NSRange] = []
        var start: Int?
        for i in p.location..<p.upperBound {
            let c = ns.character(at: i)
            if c == ReadingLogic.noteOpen { start = i }
            else if c == ReadingLogic.noteClose, let s = start {
                out.append(NSRange(location: s, length: i + 1 - s))
                start = nil
            }
        }
        return out
    }

    /// `p` aralığını taban derinlikte bırakır; `ustune` aralıkları (sonraki öncekinin üstüne yazar) kendi derinliğinde.
    static func bol(_ p: NSRange, z: Double, ustune: [(NSRange, Double, Tur)]) -> [Parca] {
        guard p.length > 0 else { return [] }
        // Her karakterin katmanı; paragraflar kısa olduğundan doğrudan dizi yeterli.
        var zs = [Double](repeating: z, count: p.length)
        var ts = [Tur](repeating: .metin, count: p.length)
        for (r, zz, t) in ustune {
            let a = max(r.location, p.location), b = min(r.upperBound, p.upperBound)
            guard a < b else { continue }
            for i in a..<b { zs[i - p.location] = zz; ts[i - p.location] = t }
        }
        var out: [Parca] = []
        var s = 0
        for i in 1...p.length where i == p.length || zs[i] != zs[s] || ts[i] != ts[s] {
            out.append(Parca(range: NSRange(location: p.location + s, length: i - s), z: zs[s], tur: ts[s]))
            s = i
        }
        return out
    }

    /// Claude'un düzelttiği kelimenin öne çıkışı: `t` saniyede 0 → 1 → 0 (0,35 sn'de tepe, ~2,5 sn'de oturur).
    static func sicrama(_ t: Double) -> Double {
        if t <= 0 { return 0 }
        if t < 0.35 { let u = t / 0.35; return u * u * (3 - 2 * u) }
        let u = (t - 0.35) / 2.2
        if u >= 1 { return 0 }
        return 1 - u * u * (3 - 2 * u)
    }

    /// Sıçrayan aralıkları (Claude'un yeni düzelttikleri) parçalara ekler: kesişen yer `dz` kadar öne çıkar.
    /// Parçalar bölünür; sıra ve örtüşmezlik korunur.
    static func sicrat(_ ps: [Parca], _ pops: [(range: NSRange, dz: Double)]) -> [Parca] {
        let pops = pops.filter { $0.dz != 0 && $0.range.length > 0 }
        guard !pops.isEmpty else { return ps }
        var out: [Parca] = []
        for p in ps {
            // Parçanın içindeki kesim noktaları.
            var cuts = Set([p.range.location, p.range.upperBound])
            for q in pops {
                for c in [q.range.location, q.range.upperBound] where c > p.range.location && c < p.range.upperBound { cuts.insert(c) }
            }
            let sorted = cuts.sorted()
            for (a, b) in zip(sorted, sorted.dropFirst()) {
                let dz = pops.filter { $0.range.location <= a && b <= $0.range.upperBound }.map(\.dz).max() ?? 0
                out.append(Parca(range: NSRange(location: a, length: b - a), z: p.z + dz, tur: p.tur))
            }
        }
        return out
    }

    /// Şaşı bakış (cross-eye) için yatay kayma: soldaki kopya sağ göze, sağdaki sol göze.
    /// Öndeki parça iki kopyada birbirinden uzaklaşır (solda sola, sağda sağa); gözler daha çok kesişir.
    static func kayma(z: Double, birim: Double, sag: Bool) -> Double {
        (sag ? 1 : -1) * z * birim / 2
    }
}
