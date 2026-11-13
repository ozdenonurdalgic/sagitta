import AppKit

/// Yazarken arkada çalan müzik (fn M, varsayılan kapalı). Desenler MuzikDesen'in mini-notasyonuyla yazılır,
/// sesler MuzikSentez'de yerelde üretilir. Otomatik modda yazma hızı enerjiyi (katman sayısı, yoğunluk),
/// son dakikanın duygusu ruh hâlini (gam, tempo, çalgılar) belirler. Token harcamaz; isteğe bağlı olarak
/// duyguyu birkaç dakikada bir Claude haiku seçer (Müzik → "Duyguyu Claude seçsin", varsayılan kapalı).
final class Muzik {
    static let shared = Muzik()
    static let degisti = Notification.Name("YaziMuzikDegisti")

    // MARK: - Ayarlar (UserDefaults)

    private let d = UserDefaults.standard

    var acik: Bool {
        get { d.bool(forKey: "muzik.acik") }
        set { d.set(newValue, forKey: "muzik.acik"); newValue ? basla() : bitir(); duyur() }
    }

    /// "otomatik" ya da bir Duygu.rawValue
    var mod: String {
        get { d.string(forKey: "muzik.mod") ?? "otomatik" }
        set { d.set(newValue, forKey: "muzik.mod"); if let x = Duygu(rawValue: newValue) { istenen = x }; duyur() }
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

    private func duyur() { NotificationCenter.default.post(name: Self.degisti, object: self) }

    // MARK: - Durum

    private lazy var sentez = MuzikSentez()
    private var zamanlayici: Timer?
    private var dongu = 0
    private var sonrakiDongu: Int64 = 0
    private(set) var duygu: Duygu = .sakin
    private var istenen: Duygu = .sakin
    private var aday: Duygu?
    private(set) var enerji = 0.15
    private var iz = YazmaIzi()
    private var sonAnaliz: TimeInterval = 0
    private var sonClaude: TimeInterval = 0
    private var claudeBekliyor = false
    private var calStilleri: [Duygu: Stil] = Stil.hepsi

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

    private func basla() {
        sentez.baslat()
        guard sentez.calisiyor else { return }
        sentez.hedefDuzey = duzey
        if zamanlayici == nil {
            sonrakiDongu = sentez.saat + Int64(0.15 * sentez.sr)
            let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.tik() }
            RunLoop.main.add(t, forMode: .common)
            zamanlayici = t
        }
    }

    private func bitir() {
        sentez.hedefDuzey = 0
        sentez.temizle(sonrasi: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            guard let self, !self.acik else { return }
            self.zamanlayici?.invalidate()
            self.zamanlayici = nil
            self.sentez.durdur()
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
        // Motor durup kalktıysa (cihaz değişti) geride kalma.
        if sonrakiDongu < saat { sonrakiDongu = saat + Int64(0.1 * sr) }
        while sonrakiDongu < saat + Int64(0.6 * sr) {
            // Ruh hâli ancak ölçü başında değişir.
            if duygu != istenen { duygu = istenen; dongu = 0 }
            let stil = calStilleri[duygu] ?? Stil.hepsi[.sakin]!
            let uzunluk = stil.olcuSaniye
            planla(stil, dongu: dongu, bas: sonrakiDongu, uzunluk: uzunluk, sr: sr)
            sentez.gecikmeSure = 60 / stil.bpm * 0.75
            sentez.parlaklik = 0.3 + 0.6 * enerji
            sentez.hisirtiDuzey = yagmur ? stil.doku : 0
            sonrakiDongu += Int64(uzunluk * sr)
            dongu += 1
        }
    }

    /// Sınama ve dinleme için motorsuz çizim (scripts/test/muzik_dinle.swift).
    func cevrimdisi(_ d: Duygu, enerji e: Double, saniye: Double) -> (l: [Float], r: [Float], sr: Double) {
        istenen = d; duygu = d; enerji = e; dongu = 0
        sentez.hedefDuzey = duzey
        sonrakiDongu = sentez.saat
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

    private func planla(_ stil: Stil, dongu: Int, bas: Int64, uzunluk: Double, sr: Double) {
        let kok = stil.ilerleyis[((dongu % stil.ilerleyis.count) + stil.ilerleyis.count) % stil.ilerleyis.count]
        var tohum = Desen.karistir(UInt64(dongu), 77)
        func rastgele() -> Double {
            tohum = Desen.karistir(tohum, 1)
            return Double(tohum % 10_000) / 10_000
        }
        for k in stil.katmanlar where enerji >= k.minEnerji && enerji <= k.maxEnerji {
            for o in k.desen.olaylar(dongu: dongu) {
                let insan = (rastgele() - 0.5) * 0.012 * k.insan
                let zaman = bas + Int64(max(0, o.bas * uzunluk + insan) * sr)
                let guc = k.guc * (0.82 + 0.18 * rastgele()) * (0.85 + 0.3 * enerji)
                let sure = o.sure * uzunluk * k.uzat
                for f in frekanslar(o.deger, stil: stil, kok: kok, katman: k) {
                    sentez.ekle(.init(zaman: zaman, calgi: k.calgi, frekans: f, sure: sure, guc: guc,
                                      pan: k.pan + (rastgele() - 0.5) * k.genislik, gonder: k.gonder))
                }
            }
        }
    }

    /// Bir desen değerini frekanslara çevir: sayı = akorun kökünden gam derecesi, "k"/"k7" = akor, davul adları = sabit.
    private func frekanslar(_ v: String, stil: Stil, kok: Int, katman k: Katman) -> [Double] {
        func hz(_ derece: Int) -> Double {
            let n = stil.gam.count
            let o = Desen.tabanBol(derece, n)
            let m = stil.kokMidi + k.oktav + stil.gam[derece - o * n] + 12 * o
            return 440 * pow(2, Double(m - 69) / 12)
        }
        switch v {
        case "k": return [0, 2, 4].map { hz(kok + $0) }
        case "k7": return [0, 2, 4, 6].map { hz(kok + $0) }
        case "k9": return [0, 4, 6, 8].map { hz(kok + $0) }
        case "bd", "br", "hh", "x": return [60]
        default:
            guard let n = Int(v) else { return [] }
            return [hz(kok + n)]
        }
    }
}

/// Bir katman: tek çalgı, tek desen.
struct Katman {
    var calgi: MuzikSentez.Calgi
    var desen: Desen
    var oktav = 0            // yarım ses (12 = bir oktav)
    var guc = 0.6
    var pan = 0.0
    var genislik = 0.3       // her notada pan oynaması
    var gonder = 0.15        // gecikmeye
    var uzat = 1.0           // olay süresinin katı (pad > 1: üst üste biner)
    var insan = 1.0          // zamanlama gevşekliği
    var minEnerji = 0.0
    var maxEnerji = 1.0

    init(_ c: MuzikSentez.Calgi, _ d: String, oktav: Int = 0, guc: Double = 0.6, pan: Double = 0, genislik: Double = 0.3,
         gonder: Double = 0.15, uzat: Double = 1, insan: Double = 1, min: Double = 0, max: Double = 1) {
        calgi = c; desen = Desen.coz(d); self.oktav = oktav; self.guc = guc; self.pan = pan; self.genislik = genislik
        self.gonder = gonder; self.uzat = uzat; self.insan = insan; minEnerji = min; maxEnerji = max
    }
}

/// Bir ruh hâlinin müziği.
struct Stil {
    var bpm: Double
    var gam: [Int]
    var kokMidi: Int
    var ilerleyis: [Int]     // ölçü başına akor kökü (gam derecesi)
    var doku: Double         // yağmur dokusu
    var katmanlar: [Katman]

    var olcuSaniye: Double { 4 * 60 / bpm }

    static let majör = [0, 2, 4, 5, 7, 9, 11]
    static let lidya = [0, 2, 4, 6, 7, 9, 11]
    static let dor = [0, 2, 3, 5, 7, 9, 10]
    static let eolya = [0, 2, 3, 5, 7, 8, 10]
    static let miksolidya = [0, 2, 4, 5, 7, 9, 10]
    static let frigya = [0, 1, 3, 5, 7, 8, 10]

    static let hepsi: [Duygu: Stil] = [
        // Sakin: lidya, keçeli piyano, geniş pad; yazdıkça arpej ve fırça girer.
        .sakin: Stil(bpm: 66, gam: lidya, kokMidi: 53, ilerleyis: [0, 4, 5, 3], doku: 0.12, katmanlar: [
            Katman(.pad, "k7", guc: 0.55, genislik: 0.6, gonder: 0, uzat: 1.15, insan: 0),
            Katman(.piyano, "<[~ 4 ~ 2?] [0 ~ ~ 4?] [~ 2 4 ~] [7? ~ 4 ~]>", oktav: 12, guc: 0.55, pan: 0.1, gonder: 0.25, uzat: 2),
            Katman(.piyano, "[0 4 7 4 9? 7 4 2?]", guc: 0.32, pan: -0.2, gonder: 0.2, uzat: 1.6, min: 0.35),
            Katman(.bas, "0 ~ ~ <~ 4>", oktav: -12, guc: 0.45, genislik: 0, gonder: 0, uzat: 0.9, min: 0.5),
            Katman(.firca, "~ br ~ br?", guc: 0.6, pan: 0.25, gonder: 0, min: 0.6),
        ]),
        // Hüzünlü: eolya, yavaş, piyano ve yağmur; arada uzak bir çan.
        .huzunlu: Stil(bpm: 60, gam: eolya, kokMidi: 57, ilerleyis: [0, 5, 2, 6], doku: 0.35, katmanlar: [
            Katman(.pad, "k", oktav: -12, guc: 0.5, genislik: 0.6, gonder: 0, uzat: 1.15, insan: 0),
            Katman(.piyano, "<[0 ~ 2 ~] [4 ~ 3 2] [~ 0 ~ -1] [0 ~ ~ ~]>", guc: 0.55, gonder: 0.3, uzat: 2.2),
            Katman(.piyano, "[~ k ~ ~]", oktav: -12, guc: 0.3, pan: -0.15, gonder: 0.1, uzat: 1.5, min: 0.3),
            Katman(.cin, "<~ ~ ~ 7?>", oktav: 12, guc: 0.4, pan: 0.4, gonder: 0.5),
            Katman(.bas, "0 ~ ~ ~", oktav: -24, guc: 0.4, genislik: 0, gonder: 0, uzat: 0.95, min: 0.55),
        ]),
        // Umutlu: majör, elektrik piyano akorları, kalimba ezgisi; hızlandıkça bas, hışırtı, kick.
        .umutlu: Stil(bpm: 78, gam: majör, kokMidi: 60, ilerleyis: [0, 4, 5, 3], doku: 0.05, katmanlar: [
            Katman(.pad, "k", oktav: -12, guc: 0.4, genislik: 0.6, gonder: 0, uzat: 1.1, insan: 0),
            Katman(.epiyano, "[k ~ ~ k] [~ k ~ ~]", guc: 0.38, pan: -0.15, gonder: 0.15, uzat: 1.4),
            Katman(.kalimba, "<[0 2 4 ~] [4 ~ 2 0] [5 4 2 ~] [2 ~ 0 ~]>", oktav: 12, guc: 0.5, pan: 0.25, gonder: 0.35),
            Katman(.bas, "0 ~ 0 ~", oktav: -24, guc: 0.45, genislik: 0, gonder: 0, uzat: 0.8, min: 0.3),
            Katman(.hisirti, "~ hh ~ hh", guc: 0.6, pan: 0.3, gonder: 0, min: 0.45),
            Katman(.kick, "bd ~ ~ ~", guc: 0.55, genislik: 0, gonder: 0, insan: 0.3, min: 0.65),
        ]),
        // Coşkulu: miksolidya, daha hızlı, ritim önde.
        .coskulu: Stil(bpm: 92, gam: miksolidya, kokMidi: 62, ilerleyis: [0, 6, 3, 0], doku: 0, katmanlar: [
            Katman(.pad, "k", oktav: -12, guc: 0.35, genislik: 0.6, gonder: 0, uzat: 1.1, insan: 0),
            Katman(.epiyano, "[k ~ k ~] [~ k ~ k?]", guc: 0.36, pan: -0.2, gonder: 0.12, uzat: 0.9),
            Katman(.kalimba, "[0 2 4 7]*2?0.7", oktav: 12, guc: 0.4, pan: 0.3, gonder: 0.3),
            Katman(.bas, "[0 ~ 0 4] [~ 0 ~ 4]", oktav: -24, guc: 0.45, genislik: 0, gonder: 0, uzat: 0.7),
            Katman(.hisirti, "hh*8?0.8", guc: 0.5, pan: 0.3, gonder: 0, min: 0.25),
            Katman(.kick, "bd ~ [~ bd?] ~", guc: 0.55, genislik: 0, gonder: 0, insan: 0.3, min: 0.4),
            Katman(.firca, "~ br ~ br", guc: 0.5, pan: -0.2, gonder: 0, min: 0.55),
        ]),
        // Derin, gergin: frigya, alçak piyano, uzak çan, kalp atışı gibi kick.
        .gergin: Stil(bpm: 56, gam: frigya, kokMidi: 52, ilerleyis: [0, 1, 0, 6], doku: 0.18, katmanlar: [
            Katman(.pad, "k", oktav: -12, guc: 0.55, genislik: 0.5, gonder: 0, uzat: 1.15, insan: 0),
            Katman(.piyano, "<[0 ~ ~ ~] [~ ~ 1 ~] [~ 0 ~ ~] [~ ~ ~ -2]>", oktav: -12, guc: 0.6, gonder: 0.3, uzat: 2.5),
            Katman(.cin, "<~ 4 ~ ~>/2", oktav: 12, guc: 0.35, pan: -0.4, gonder: 0.5),
            Katman(.kick, "[bd bd?] ~ ~ ~", guc: 0.45, genislik: 0, gonder: 0, insan: 0.2, min: 0.3),
            Katman(.piyano, "[0 ~ 1 ~ 0 ~ 4? ~]", guc: 0.3, pan: 0.2, gonder: 0.2, uzat: 1.2, min: 0.5),
        ]),
    ]
}
