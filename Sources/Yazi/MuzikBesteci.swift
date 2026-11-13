import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Yerel model besteci: cihaz içi Apple modeli (FoundationModels; indirme yok, ücretsiz, internet yok)
/// ruh hâline uygun bir Tidal ezgi satırı yazar. Satır yorumlayıcıdan geçer ve sınanır; uymazsa atılır.
/// Model yoksa (eski macOS, Apple Intelligence kapalı) sessizce devre dışıdır; müzik üreticiyle sürer.
final class MuzikBesteci {
    static let shared = MuzikBesteci()

    private var mesgul = false
    private var sonIstek: TimeInterval = 0
    private(set) var durum = "denenmedi"

    var kullanilabilir: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    func uyan() { sonIstek = 0 }

    /// Bu ruh hâli için öneri kuyruğu azsa bir tane daha iste (en sık dakikada bir).
    func iste(_ d: Duygu, palet: Palet, mevcut: Int) {
        let now = ProcessInfo.processInfo.systemUptime
        guard !mesgul, mevcut < 2, now - sonIstek > 60, kullanilabilir else { return }
        mesgul = true
        sonIstek = now
        #if canImport(FoundationModels)
        if #available(macOS 26, *) {
            Task.detached(priority: .utility) {
                let sonuc = await Self.uret(d, palet: palet)
                await MainActor.run {
                    self.mesgul = false
                    if let s = sonuc {
                        Muzik.shared.oneriler[d, default: []].append(s)
                        self.durum = "son öneri kabul edildi"
                    } else {
                        self.durum = "son öneri reddedildi"
                    }
                }
            }
            return
        }
        #endif
        mesgul = false
    }

    /// Modelin adımlarını şarkı gibi yap: tekrar eden nota tutulur (sus), büyük sıçrama yumuşar,
    /// seyrek ruh hâllerinde zayıf zamanların çoğu susar. 10 = sus.
    static func incelt(_ a: [Int], seyrek: Bool, _ z: inout Zar) -> [String] {
        var out: [String] = []
        var son: Int?
        for (i, ham) in a.enumerated() {
            guard ham < 10 else { out.append("~"); continue }
            var v = ham
            if let s = son, abs(v - s) > 5 { v = s + (v > s ? 3 : -3) }
            if v == son || (seyrek && i % 2 == 1 && z.olasilik(0.7)) { out.append("~"); continue }
            out.append("\(v)")
            son = v
        }
        return out
    }

    /// Önerilen gövdeyi sına; uygunsa çalınacak biçime (ses ve oktav sabitlenmiş) getir.
    static func dogrula(_ ham: String, palet: Palet, ses: String) -> String? {
        var kod = ham.trimmingCharacters(in: .whitespacesAndNewlines)
        kod = kod.replacingOccurrences(of: "`", with: "")
        if let r = kod.range(of: #"^d\d+\s*\$"#, options: .regularExpression) { kod = String(kod[r.upperBound...]) }
        if let r = kod.range(of: "--") { kod = String(kod[..<r.lowerBound]) }
        kod = kod.components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        guard !kod.isEmpty, kod.count < 400 else { return nil }
        let son = "(\(kod)) # s \"\(ses)\" # octave \(palet.ezgiOktav) # legato \(String(format: "%.2f", palet.ezgiLegato))"
            + " # delay 0.25"
        guard let p = try? Tidal.degerlendir(son) else { return nil }
        var notalar = Set<Double>()
        var toplam = 0
        for c in 0..<8 {
            let o = p.sorgu(c)
            guard o.count <= 24 else { return nil }
            toplam += o.count
            for e in o {
                guard let n = e.k.n, (-7...14).contains(n) else { return nil }
                notalar.insert(n)
            }
        }
        guard toplam >= 8, notalar.count >= 3 else { return nil }
        return son.contains("# gain") ? son : son + " # gain 0.55"
    }

    #if canImport(FoundationModels)
    /// Yapılandırılmış öneri: model ölçüleri sayı dizisi olarak verir ve bir Tidal dönüşümü seçer;
    /// Tidal satırını buradan biz kurarız (serbest metinde model sözdizimini çoğu kez bozuyordu).
    @available(macOS 26, *)
    @Generable struct Olcu {
        @Guide(description: "8 steps. Each is a scale degree from -3 to 9 relative to the chord root (0 root, 2 third, 4 fifth, 7 octave). 10 means rest.",
               .count(8), .element(.range(-3...10)))
        var adimlar: [Int]
    }

    @available(macOS 26, *)
    @Generable struct Ezgi {
        @Guide(description: "Four bars forming one phrase: statement, variation, contrast, cadence ending on 0 or 2.", .count(4))
        var olculer: [Olcu]
        @Guide(description: "A TidalCycles transformation to apply to the melody.",
               .anyOf(["none", "every 4 rev", "every 3 (0.125 ~>)", "sometimesBy 0.2 (ply 2)", "off 0.25 (|+ n 2)",
                       "jux rev", "iter 4", "rarely (|+ n 7)", "every 2 (0.25 ~>)"]))
        var donusum: String
    }

    /// Modelin ezgisini Tidal satırına çevir.
    @available(macOS 26, *)
    static func tidal(_ e: Ezgi, seyrek: Bool) -> String {
        var z = Zar(UInt64.random(in: 1...UInt64.max))
        let olculer = e.olculer.map { o in
            "[" + Self.incelt(o.adimlar, seyrek: seyrek, &z).joined(separator: " ") + "]"
        }
        let sar = e.donusum == "none" ? "" : e.donusum + " $ "
        return sar + "n \"<" + olculer.joined(separator: " ") + ">\""
    }

    @available(macOS 26, *)
    static func uret(_ d: Duygu, palet: Palet) async -> String? {
        let ruh: String
        switch d {
        case .sakin: ruh = "calm, spacious, gentle; few notes, many rests, small steps"
        case .huzunlu: ruh = "melancholic and slow; falling lines, sighing two-note figures, long rests"
        case .umutlu: ruh = "hopeful and warm; rising lines, gentle leaps up to the fifth"
        case .coskulu: ruh = "joyful and lively; syncopated, more notes, playful repeats"
        case .gergin: ruh = "dark and tense; low, sparse, half steps around the root, unresolved"
        }
        let talimat = """
        You compose short melodies for quiet background music that accompanies a writer. \
        Melodies must be singable: mostly stepwise motion, a clear motif that returns, and rests to breathe. \
        Put chord tones (0, 2, 4, 7) on steps 1 and 5 of each bar.
        """
        let ses = palet.ezgiSes.randomElement() ?? "piyano"
        do {
            let s = LanguageModelSession(instructions: talimat)
            let r = try await s.respond(to: "Mood: \(ruh). Compose a new phrase (seed \(Int.random(in: 1...9999))).",
                                        generating: Ezgi.self, options: GenerationOptions(temperature: 1.0))
            return dogrula(tidal(r.content, seyrek: [.sakin, .huzunlu, .gergin].contains(d)), palet: palet, ses: ses)
        } catch {
            return nil
        }
    }
    #endif
}
