import AppKit

/// Yazarken arkada çalan müzik (fn M, varsayılan kapalı). Müzik Tidal koduyla yazılır (MuzikTidal):
/// bir canlı kodlayıcı (MuzikUretici) her bölümde (8 ya da 16 ölçü) ruh hâlinin paletinden yeni bir program yazar;
/// yerel model (MuzikBesteci, cihaz içi Apple modeli) ara ara ezgi satırı önerir. Sesler MuzikSentez'de yerelde üretilir.
/// Otomatik modda yazma hızı enerjiyi (hangi satırlar çalar), son dakikanın duygusu ruh hâlini (gam, tempo, palet)
/// belirler. İstenirse program kullanıcının kendi Tidal dosyasından okunur (.yazi/muzik.tidal).
final class Muzik {
    static let shared = Muzik()
    static let degisti = Notification.Name("YaziMuzikDegisti")
    static let programDegisti = Notification.Name("YaziMuzikProgramDegisti")

    // MARK: - Ayarlar (UserDefaults)

    private let d = UserDefaults.standard

    var acik: Bool {
        get { d.bool(forKey: "muzik.acik") }
        set { d.set(newValue, forKey: "muzik.acik"); newValue ? basla() : bitir(); duyur() }
    }

    /// "otomatik" ya da bir Duygu.rawValue
    var mod: String {
        get { d.string(forKey: "muzik.mod") ?? "otomatik" }
        set {
            d.set(newValue, forKey: "muzik.mod")
            if let x = Duygu(rawValue: newValue) { istenen = x }
            duyur()
        }
    }

    static let duzeyler: [(String, Double)] = [("Fısıltı", 0.22), ("Kısık", 0.4), ("Orta", 0.65), ("Yüksek", 0.95)]
    var duzeyAdi: String {
        get { d.string(forKey: "muzik.duzey") ?? "Kısık" }
        set { d.set(newValue, forKey: "muzik.duzey"); if acik { sentez.hedefDuzey = duzey }; duyur() }
    }
    private var duzey: Double { Self.duzeyler.first { $0.0 == duzeyAdi }?.1 ?? 0.4 }

    var claudeDuygu: Bool {
        get { d.bool(forKey: "muzik.claude") }
        set { d.set(newValue, forKey: "muzik.claude"); duyur() }
    }

    var yagmur: Bool {
        get { d.object(forKey: "muzik.yagmur") as? Bool ?? true }
        set { d.set(newValue, forKey: "muzik.yagmur"); duyur() }
    }

    /// Yerel model ezgi önersin (cihaz içi, ücretsiz; yoksa kendiliğinden devre dışı).
    var yerelModel: Bool {
        get { d.object(forKey: "muzik.yerelModel") as? Bool ?? true }
        set { d.set(newValue, forKey: "muzik.yerelModel"); duyur() }
    }

    /// Program kullanıcının kendi Tidal dosyasından.
    var kendiKod: Bool {
        get { d.bool(forKey: "muzik.kendiKod") }
        set {
            d.set(newValue, forKey: "muzik.kendiKod")
            if newValue { kodDosyasiHazirla() }
            yeniBolumIste = true
            duyur()
        }
    }

    var kodDosyasi: URL { Store.shared.meta.appendingPathComponent("muzik.tidal") }

    private func duyur() { NotificationCenter.default.post(name: Self.degisti, object: self) }

    // MARK: - Durum

    private lazy var sentez = MuzikSentez()
    private var zamanlayici: Timer?
    private var olcu = 0                    // genel ölçü sayacı
    private var sonrakiOlcu: Int64 = 0      // örnek
    private(set) var duygu: Duygu = .sakin
    private var istenen: Duygu = .sakin
    private var aday: Duygu?
    private(set) var enerji = 0.15
    private var iz = YazmaIzi()
    private var sonAnaliz: TimeInterval = 0
    private var sonClaude: TimeInterval = 0
    private var claudeBekliyor = false
    private var zar = Zar(UInt64.random(in: 1...UInt64.max))
    private var tempoOynama = 0.0
    private(set) var bolum: Bolum?
    private var yeniBolumIste = false
    private var kodTarihi: Date?
    private(set) var kodHatalari: [String] = []
    /// Yerel modelin önerdiği ezgi satırları, ruh hâline göre.
    var oneriler: [Duygu: [String]] = [:]

    /// Açılışta kayıtlı ayara göre başlat.
    func hazirla() {
        if let x = Duygu(rawValue: mod) { istenen = x; duygu = x }
        if acik { basla() }
    }

    func degistir() { acik.toggle() }

    /// Yazılan karakterler (tuş izleyicisinden). ⌫ için sil.
    func yazildi(_ e: NSEvent) {
        guard acik else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if e.keyCode == 51 { iz.sil(t: now); return }
        guard let s = e.characters, !s.isEmpty, s.unicodeScalars.allSatisfy({ $0.value >= 32 || $0 == "\r" }) else { return }
        iz.ekle(s == "\r" ? "\n" : s, t: now)
    }

    /// Çalan programın metni (Çalan Kod penceresi için), üstünde durum satırları.
    var calanKod: String {
        guard let b = bolum else { return "-- müzik çalmıyor (fn M)" }
        var s = "-- ruh hâli: \(duygu.baslik.lowercased()) · enerji \(String(format: "%.2f", enerji))"
        s += " · \(Int(b.bpm.rounded())) bpm · ölçü \(olcu - b.bas + 1)/\(b.uzunluk) · \(b.kaynak)\n"
        if !kodHatalari.isEmpty { s += kodHatalari.map { "-- HATA \($0)" }.joined(separator: "\n") + "\n" }
        return s + "\n" + b.program.satirlar.map { st in
            let calar = st.enerji.contains(enerji) ? "" : "  -- (şu an susuyor)"
            return "\(st.ad) $ \(st.kod)\(calar)"
        }.joined(separator: "\n\n")
    }

    private func basla() {
        Desen.oturum = zar.next()
        tempoOynama = Double.random(in: -4...4, using: &zar)
        sentez.baslat()
        guard sentez.calisiyor else { return }
        sentez.hedefDuzey = duzey
        if zamanlayici == nil {
            sonrakiOlcu = sentez.saat + Int64(0.15 * sentez.sr)
            yeniBolumIste = true
            let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.tik() }
            RunLoop.main.add(t, forMode: .common)
            zamanlayici = t
        }
        MuzikBesteci.shared.uyan()
    }

    private func bitir() {
        sentez.hedefDuzey = 0
        sentez.temizle(sonrasi: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            guard let self, !self.acik else { return }
            self.zamanlayici?.invalidate()
            self.zamanlayici = nil
            self.sentez.durdur()
            self.bolum = nil
            NotificationCenter.default.post(name: Self.programDegisti, object: self)
        }
    }

    // MARK: - Şef

    private func tik() {
        let now = ProcessInfo.processInfo.systemUptime
        if now - sonAnaliz > 8 { analiz(now); sonAnaliz = now }
        planlaIleri()
    }

    private func planlaIleri() {
        let sr = sentez.sr
        let saat = sentez.saat
        if sonrakiOlcu < saat { sonrakiOlcu = saat + Int64(0.1 * sr) }
        while sonrakiOlcu < saat + Int64(0.6 * sr) {
            bolumGerekirse()
            guard let b = bolum else { return }
            let stil = Stil.hepsi[duygu] ?? Stil.hepsi[.sakin]!
            let uzunluk = 4 * 60 / b.bpm
            planla(stil, b, yerel: olcu - b.bas, bas: sonrakiOlcu, uzunluk: uzunluk, sr: sr)
            sentez.gecikmeSure = 60 / b.bpm * 0.75
            sentez.parlaklik = 0.3 + 0.6 * enerji
            sentez.hisirtiDuzey = yagmur ? stil.doku : 0
            sonrakiOlcu += Int64(uzunluk * sr)
            olcu += 1
        }
    }

    /// Bölüm bittiyse, ruh hâli değiştiyse ya da kod dosyası değiştiyse yeni program.
    private func bolumGerekirse() {
        var gerek = bolum == nil || yeniBolumIste || duygu != istenen
        if let b = bolum, olcu - b.bas >= b.uzunluk { gerek = true }
        if kendiKod, let t = kodDegisti() { kodTarihi = t; gerek = true }
        guard gerek else { return }
        yeniBolumIste = false
        let degisti = duygu != istenen
        duygu = istenen
        let stil = Stil.hepsi[duygu] ?? Stil.hepsi[.sakin]!
        let eski = bolum
        // Akor dizisi: öncekinden farklı olsun; ara ara ton kayar (en çok ±2 yarım ses, kökün çevresinde kalır).
        var ilerleyis = zar.sec(stil.ilerleyisler)
        if stil.ilerleyisler.count > 1, let e = eski, !degisti {
            while ilerleyis == e.ilerleyis { ilerleyis = zar.sec(stil.ilerleyisler) }
        }
        var transpoz = degisti ? 0 : (eski?.transpoz ?? 0)
        if !degisti, zar.olasilik(0.25) { transpoz = zar.sec([-2, 0, 2].filter { $0 != transpoz }) }
        let uzunluk = zar.olasilik(0.6) ? 8 : 16
        var program: TidalProgram
        var kaynak: String
        if kendiKod {
            let metin = (try? String(contentsOf: kodDosyasi, encoding: .utf8)) ?? ""
            program = TidalProgram.coz(metin)
            kaynak = "kendi kodun"
        } else {
            var yerel: String?
            if yerelModel, var l = oneriler[duygu], !l.isEmpty, zar.olasilik(0.6) {
                yerel = l.removeFirst()
                oneriler[duygu] = l
            }
            let metin = Uretici.program(stil.palet, uzunluk: uzunluk, &zar, yerel: yerel)
            program = TidalProgram.coz(metin)
            kaynak = yerel == nil ? "üretici" : "ezgi: yerel model"
        }
        kodHatalari = program.hatalar
        bolum = Bolum(bas: olcu, uzunluk: kendiKod ? 16 : uzunluk, ilerleyis: ilerleyis, transpoz: transpoz,
                      bpm: stil.bpm + tempoOynama, program: program, kaynak: kaynak)
        NotificationCenter.default.post(name: Self.programDegisti, object: self)
        if !kendiKod, yerelModel { MuzikBesteci.shared.iste(duygu, palet: stil.palet, mevcut: oneriler[duygu]?.count ?? 0) }
    }

    private func kodDegisti() -> Date? {
        let t = (try? FileManager.default.attributesOfItem(atPath: kodDosyasi.path))?[.modificationDate] as? Date
        return t != kodTarihi ? t : nil
    }

    /// Kendi kod dosyası yoksa çalan programla (açıklamalı) oluştur.
    func kodDosyasiHazirla() {
        guard !FileManager.default.fileExists(atPath: kodDosyasi.path) else { return }
        var metin = """
        -- Sagitta müziği: Tidal kodu. Kaydettiğinde bir sonraki ölçüde çalar.
        -- n: akor kökünden gam derecesi (gam ve akorlar ruh hâlinden), "k" "k7" "k9" akor.
        -- s: piyano epiyano pad kalimba bas cin · bd br hh (davul)
        -- denetimler: gain pan (0-1) legato octave (5 olağan) delay
        -- dönüşümler: every sometimesBy often rarely off jux ply iter chunk fast slow rev degradeBy stack cat
        -- satır sonu "-- enerji 0.4" ya da "-- enerji 0-0.3": yalnızca o yazma enerjisinde çalar.

        """
        let stil = Stil.hepsi[duygu] ?? Stil.hepsi[.sakin]!
        var z = Zar(UInt64.random(in: 1...UInt64.max))
        metin += bolum.map { b in b.program.satirlar.map { "\($0.ad) $ \($0.kod)" }.joined(separator: "\n\n") }
            ?? Uretici.program(stil.palet, uzunluk: 8, &z, yerel: nil).replacingOccurrences(of: "\n", with: "\n\n")
        try? metin.write(to: kodDosyasi, atomically: true, encoding: .utf8)
    }

    /// Sınama ve dinleme için motorsuz çizim (scripts/test/muzik_dinle.swift).
    func cevrimdisi(_ d: Duygu, enerji e: Double, saniye: Double) -> (l: [Float], r: [Float], sr: Double) {
        istenen = d; duygu = d; enerji = e
        Desen.oturum = zar.next()
        sentez.hedefDuzey = duzey
        sonrakiOlcu = sentez.saat
        yeniBolumIste = true
        let n = Int(saniye * sentez.sr), blok = 512
        var L = [Float](repeating: 0, count: n), R = L
        var i = 0
        while i < n {
            planlaIleri()
            let k = min(blok, n - i)
            L.withUnsafeMutableBufferPointer { lb in R.withUnsafeMutableBufferPointer { rb in
                sentez.uret(lb.baseAddress! + i, rb.baseAddress! + i, k) } }
            i += k
        }
        return (L, R, sentez.sr)
    }

    private func analiz(_ now: TimeInterval) {
        iz.kirp(now)
        let hedef = YazmaIzi.enerji(hiz: iz.hiz(t: now))
        // Hızlanınca çabuk, yavaşlayınca ağır ağır.
        enerji += (hedef - enerji) * (hedef > enerji ? 0.45 : 0.18)
        NotificationCenter.default.post(name: Self.programDegisti, object: self)
        guard mod == "otomatik" else { return }
        if claudeDuygu, !claudeBekliyor, now - sonClaude > 180, iz.metin.count >= 150 { claudeyaSor(now) }
        guard let t = Duygu.tahmin(iz.metin) else { aday = nil; return }
        // Aynı öneri iki kez üst üste gelirse geç (müzik bir cümle yüzünden sıçramasın).
        if t == aday, t != istenen { istenen = t; duyur() }
        aday = t
    }

    private func claudeyaSor(_ now: TimeInterval) {
        claudeBekliyor = true
        sonClaude = now
        let secenekler = Duygu.allCases.map(\.rawValue).joined(separator: ", ")
        let sistem = """
        Bir yazarın son dakikada yazdığı metni okuyup arka plan müziği için tek bir ruh hâli seç. \
        Yalnızca şu kelimelerden birini yaz, başka hiçbir şey yazma: \(secenekler).
        """
        Claude.run(model: "haiku", system: sistem, input: iz.metin, timeout: 40) { [weak self] r in
            guard let self else { return }
            self.claudeBekliyor = false
            guard case .success(let rep) = r else { return }
            Claude.logUsage(kind: "muzik", rep)
            let w = rep.text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            if let x = Duygu(rawValue: w), self.mod == "otomatik" { self.istenen = x; self.aday = x; self.duyur() }
        }
    }

    private func planla(_ stil: Stil, _ b: Bolum, yerel: Int, bas: Int64, uzunluk: Double, sr: Double) {
        let n = b.ilerleyis.count
        let kok = b.ilerleyis[((yerel % n) + n) % n]
        var z = Zar(Desen.karistir(Desen.oturum, UInt64(olcu)))
        for st in b.program.satirlar where st.enerji.contains(enerji) || (enerji < 0.001 && st.enerji.lowerBound == 0) {
            for o in st.desen.sorgu(yerel) {
                let k = o.k
                guard let calgi = Self.calgi(k.s ?? "piyano") else { continue }
                let vurmali = [.kick, .firca, .hisirti].contains(calgi)
                let insan = (Double.random(in: 0...1, using: &z) - 0.5) * (vurmali ? 0.004 : 0.012)
                let zaman = bas + Int64(max(0, o.bas * uzunluk + insan) * sr)
                let guc = (k.gain ?? 0.6) * (0.82 + 0.18 * Double.random(in: 0...1, using: &z)) * (0.85 + 0.3 * enerji)
                let sure = o.sure * uzunluk * (k.legato ?? 1)
                let pan = ((k.pan ?? 0.5) * 2 - 1) + (Double.random(in: -0.15...0.15, using: &z))
                let fs = vurmali ? [60.0] : frekanslar(k, stil: stil, kok: kok, transpoz: b.transpoz)
                for f in fs {
                    sentez.ekle(.init(zaman: zaman, calgi: calgi, frekans: f, sure: sure, guc: min(1.2, guc),
                                      pan: max(-1, min(1, pan)), gonder: k.delay ?? (vurmali ? 0 : 0.15)))
                }
            }
        }
    }

    static func calgi(_ s: String) -> MuzikSentez.Calgi? {
        switch s {
        case "piyano", "superpiano", "piano": return .piyano
        case "epiyano", "rhodes": return .epiyano
        case "pad": return .pad
        case "kalimba": return .kalimba
        case "bas", "bass": return .bas
        case "bd", "kick": return .kick
        case "br", "brush", "sn": return .firca
        case "hh", "shaker": return .hisirti
        case "cin", "bell": return .cin
        default: return nil
        }
    }

    /// n = akor kökünden gam derecesi; akor varsa akor sesleri; octave 5 = stilin kök oktavı.
    private func frekanslar(_ k: Kontrol, stil: Stil, kok: Int, transpoz: Int) -> [Double] {
        let gn = stil.gam.count
        let taban = kok + Int((k.n ?? 0).rounded())
        let oktav = Int(((k.octave ?? 5) - 5).rounded()) * 12
        func hz(_ derece: Int) -> Double {
            let o = Desen.tabanBol(derece, gn)
            let m = stil.kokMidi + transpoz + oktav + stil.gam[derece - o * gn] + 12 * o
            return 440 * pow(2, Double(min(108, max(24, m)) - 69) / 12)
        }
        let araliklar: [Int]
        switch k.akor {
        case "k": araliklar = [0, 2, 4]
        case "k7": araliklar = [0, 2, 4, 6]
        case "k9": araliklar = [0, 4, 6, 8]
        case "k6": araliklar = [0, 2, 4, 5]
        case "k4": araliklar = [0, 3, 4]
        default: araliklar = [0]
        }
        return araliklar.map { hz(taban + $0) }
    }
}

/// Bir ruh hâlinin müziği: armoni, tempo ve canlı kodlayıcının paleti.
struct Stil {
    var bpm: Double
    var gam: [Int]
    var kokMidi: Int
    var ilerleyisler: [[Int]]    // ölçü başına akor kökü (gam derecesi)
    var doku: Double             // yağmur dokusu
    var palet: Palet

    static let majör = [0, 2, 4, 5, 7, 9, 11]
    static let lidya = [0, 2, 4, 6, 7, 9, 11]
    static let dor = [0, 2, 3, 5, 7, 9, 10]
    static let eolya = [0, 2, 3, 5, 7, 8, 10]
    static let miksolidya = [0, 2, 4, 5, 7, 9, 10]
    static let frigya = [0, 1, 3, 5, 7, 8, 10]

    static let hepsi: [Duygu: Stil] = [
        // Sakin: lidya, keçeli piyano, geniş pad; yazdıkça arpej, bas ve fırça girer.
        .sakin: Stil(bpm: 66, gam: lidya, kokMidi: 53, ilerleyisler: [[0, 4, 5, 3], [0, 3, 4, 1], [0, 5, 3, 4], [0, 1, 0, 4]],
                     doku: 0.12, palet: Palet(
            ezgiSes: ["piyano"], ezgiOktav: 6, arpejSes: ["piyano", "kalimba"], arpejOktav: 5,
            padAkor: ["k7", "k9", "<k7 k9>"], padOktav: 5, bas: ["0 ~ ~ <~ 4>", "0 ~ ~ ~", "0 ~ 4 ~"],
            eslik: ["n \"<~ [~ 7?]>\" # s \"cin\" # octave 6 # gain 0.3 # pan 0.8 # delay 0.5  -- enerji 0-0.5"],
            ritim: [["s \"~ br ~ br?\" # gain 0.6 # pan 0.6  -- enerji 0.6", "s \"br(3,8)\" # gain 0.5  -- enerji 0.6"]],
            ezgiDonusum: ["", "every 4 rev $ ", "sometimesBy 0.15 (ply 2) $ ", "every 3 (0.125 ~>) $ ", "rarely (|+ n 2) $ "])),
        // Hüzünlü: eolya, yavaş, piyano ve yağmur; arada uzak bir çan.
        .huzunlu: Stil(bpm: 60, gam: eolya, kokMidi: 57, ilerleyisler: [[0, 5, 2, 6], [0, 3, 4, 0], [0, 5, 3, 4], [0, 6, 5, 4]],
                       doku: 0.35, palet: Palet(
            ezgiSes: ["piyano"], ezgiOktav: 5, ezgiLegato: 2.2, arpejSes: ["piyano"], arpejOktav: 4, arpejEnerji: 0.3,
            padAkor: ["k", "k7"], padOktav: 4, bas: ["0 ~ ~ ~", "0 ~ ~ -1"], basEnerji: 0.55,
            eslik: ["n \"<~ ~ ~ 7?>\" # s \"cin\" # octave 6 # gain 0.4 # pan 0.8 # delay 0.5",
                    "n \"[~ k ~ ~]\" # s \"piyano\" # octave 4 # gain 0.3 # legato 1.5 # pan 0.4  -- enerji 0.3"],
            ritim: [["s \"~ ~ br ~\" # gain 0.45  -- enerji 0.7"]],
            ezgiDonusum: ["", "every 4 rev $ ", "sometimesBy 0.2 (0.125 ~>) $ ",
                          "off 0.375 ((|+ n 7) . (# gain 0.25)) $ "])),
        // Umutlu: majör, elektrik piyano akorları, kalimba ezgisi; hızlandıkça bas, hışırtı, kick.
        .umutlu: Stil(bpm: 78, gam: majör, kokMidi: 60, ilerleyisler: [[0, 4, 5, 3], [0, 3, 4, 4], [5, 3, 0, 4], [0, 5, 3, 4]],
                      doku: 0.05, palet: Palet(
            ezgiSes: ["kalimba", "epiyano"], ezgiOktav: 6, ezgiLegato: 1.5, arpejSes: ["epiyano", "kalimba"], arpejOktav: 5,
            padAkor: ["k", "k7"], padOktav: 4, bas: ["0 ~ 0 ~", "0 ~ ~ 4", "[0 ~] [~ 0] ~ 4"], basEnerji: 0.3,
            eslik: ["n \"[k ~ ~ k] [~ k ~ ~]\" # s \"epiyano\" # gain 0.38 # legato 1.4 # pan 0.4",
                    "n \"~ k ~ k\" # s \"epiyano\" # gain 0.36 # legato 0.9 # pan 0.35",
                    "n \"k(3,8)\" # s \"epiyano\" # gain 0.36 # legato 1.2 # pan 0.4"],
            ritim: [["s \"~ hh ~ hh\" # gain 0.6 # pan 0.7  -- enerji 0.45", "s \"hh*4?\" # gain 0.5 # pan 0.7  -- enerji 0.45"],
                    ["s \"bd ~ ~ ~\" # gain 0.55  -- enerji 0.65", "s \"bd(3,8)\" # gain 0.5  -- enerji 0.75"]],
            ezgiDonusum: ["", "jux rev $ ", "sometimesBy 0.25 (ply 2) $ ", "off 0.25 ((|+ n 2) . (# gain 0.3)) $ ",
                          "every 4 (0.25 ~>) $ "], oklidHh: true)),
        // Coşkulu: miksolidya, daha hızlı, ritim önde.
        .coskulu: Stil(bpm: 92, gam: miksolidya, kokMidi: 62, ilerleyisler: [[0, 6, 3, 0], [0, 3, 6, 3], [0, 4, 6, 3]],
                       doku: 0, palet: Palet(
            ezgiSes: ["kalimba", "epiyano"], ezgiOktav: 6, ezgiLegato: 1, arpejSes: ["kalimba"], arpejOktav: 6, arpejEnerji: 0.2,
            padAkor: ["k"], padOktav: 4, bas: ["[0 ~ 0 4] [~ 0 ~ 4]", "0(3,8)", "[0 0] ~ 4 ~"], basEnerji: 0,
            eslik: ["n \"[k ~ k ~] [~ k ~ k?]\" # s \"epiyano\" # gain 0.36 # legato 0.9 # pan 0.35",
                    "n \"k(5,8)\" # s \"epiyano\" # gain 0.34 # legato 0.8 # pan 0.35"],
            ritim: [["s \"hh*8?0.8\" # gain 0.5 # pan 0.7  -- enerji 0.25"],
                    ["s \"bd ~ [~ bd?] ~\" # gain 0.55  -- enerji 0.4", "s \"bd(3,8)\" # gain 0.55  -- enerji 0.4"],
                    ["s \"~ br ~ br\" # gain 0.5 # pan 0.35  -- enerji 0.55"]],
            ezgiDonusum: ["", "jux rev $ ", "every 2 (fast 2) $ ", "sometimesBy 0.3 (ply 2) $ ", "iter 4 $ "], oklidHh: true)),
        // Derin, gergin: frigya, alçak piyano, uzak çan, kalp atışı gibi kick.
        .gergin: Stil(bpm: 56, gam: frigya, kokMidi: 52, ilerleyisler: [[0, 1, 0, 6], [0, 1, 6, 5], [0, 6, 1, 0]],
                      doku: 0.18, palet: Palet(
            ezgiSes: ["piyano"], ezgiOktav: 4, ezgiLegato: 2.5, arpejSes: ["piyano"], arpejOktav: 5, arpejEnerji: 0.5,
            padAkor: ["k", "k4"], padOktav: 4, bas: ["0 ~ ~ ~", "0 ~ 1 ~"], basEnerji: 0.6,
            eslik: ["n \"<~ 4 ~ ~>/2\" # s \"cin\" # octave 6 # gain 0.35 # pan 0.2 # delay 0.5"],
            ritim: [["s \"[bd bd?] ~ ~ ~\" # gain 0.45  -- enerji 0.3", "s \"bd ~ ~ [~ bd]\" # gain 0.45  -- enerji 0.3"]],
            ezgiDonusum: ["", "every 4 rev $ ", "chunk 4 (|+ n 1) $ ", "sometimesBy 0.2 (0.25 ~>) $ "])),
    ]
}
