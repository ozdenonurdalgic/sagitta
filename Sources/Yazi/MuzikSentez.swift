import AVFoundation
import os

/// Müzik sentezleyicisi: tümü yerelde, gerçek zamanlı üretilir (indirme yok, lisans sorunu yok).
/// Çalgılar: keçeli piyano (kısmi sesler + çift tel vuruşu + çekiç), elektrik piyano (FM), pad (üç saw + süzgeç),
/// kalimba, bas, yumuşak davul (kick, fırça, hışırtı). Sonra stereo gecikme → AVAudioUnitReverb (büyük salon).
/// Örnek dosyası varsa (Resources/Muzik/Ornekler, bkz. DURUM.md) ileride buraya eklenebilir.
///
/// Gerçek zaman kuralı: ses iş parçacığında bellek ayırma yok; sesler önceden ayrılmış bir dizide,
/// olaylar kilitli küçük bir halka kuyruktan (trylock) alınır.
final class MuzikSentez {
    enum Calgi: Int32 { case piyano, epiyano, pad, kalimba, bas, kick, firca, hisirti, cin }

    struct Nota {
        var zaman: Int64        // örnek cinsinden mutlak zaman
        var calgi: Calgi
        var frekans: Double
        var sure: Double        // saniye (bırakma öncesi)
        var guc: Double         // 0…1
        var pan: Double         // -1…1
        var gonder: Double      // gecikmeye gönderim
    }

    private struct Ses {
        var aktif = false
        var calgi: Calgi = .piyano
        var f = 0.0, guc = 0.0, panL = 0.7, panR = 0.7, gonder = 0.0
        var yas: Int64 = 0, uzunluk: Int64 = 0
        var p0 = 0.0, p1 = 0.0, p2 = 0.0, p3 = 0.0     // faz biriktiricileri
        var lp = 0.0, lp2 = 0.0, bp = 0.0             // süzgeç durumları
        var birakDuzey = 1.0
    }

    let sr: Double
    private(set) var engine: AVAudioEngine?
    private var reverb: AVAudioUnitReverb?

    private let sesSayisi = 64
    private let sesler: UnsafeMutablePointer<Ses>
    private let kuyrukBoyu = 512
    private let kuyruk: UnsafeMutablePointer<Nota>
    private var kBas = 0, kSon = 0
    private var kilit = os_unfair_lock()

    private let gecikmeBoyu: Int
    private let gecL: UnsafeMutablePointer<Float>
    private let gecR: UnsafeMutablePointer<Float>
    private var gecYaz = 0

    /// Ses iş parçacığının saati (örnek). Ana iş parçacığı okur.
    private(set) var saat: Int64 = 0
    // Ana iş parçacığından yazılır, sesten okunur (tek Double; kopma zararsız).
    var hedefDuzey = 0.0
    var gecikmeSure = 0.375      // saniye
    var hisirtiDuzey = 0.0       // yağmur/plak dokusu
    var parlaklik = 0.5          // pad süzgeci
    private var duzey = 0.0
    private var tohum: UInt32 = 0x1234_5678
    private var dokuLP = 0.0, dokuLP2 = 0.0

    init() {
        // Sabit hız: aygıt biçimini sormak aygıt yokken çöküyor; dönüşümü karıştırıcı yapar.
        sr = 48000
        sesler = .allocate(capacity: sesSayisi)
        sesler.initialize(repeating: Ses(), count: sesSayisi)
        kuyruk = .allocate(capacity: kuyrukBoyu)
        kuyruk.initialize(repeating: Nota(zaman: 0, calgi: .piyano, frekans: 0, sure: 0, guc: 0, pan: 0, gonder: 0),
                          count: kuyrukBoyu)
        gecikmeBoyu = Int(sr * 2)
        gecL = .allocate(capacity: gecikmeBoyu); gecL.initialize(repeating: 0, count: gecikmeBoyu)
        gecR = .allocate(capacity: gecikmeBoyu); gecR.initialize(repeating: 0, count: gecikmeBoyu)
    }

    // MARK: - Ana iş parçacığı

    var calisiyor: Bool { engine?.isRunning ?? false }

    func baslat() {
        if engine == nil { kur() }
        guard let e = engine else { return }
        if !e.isRunning { try? e.start() }
    }

    /// Sessizliğe indikten sonra motoru durdur (pil ve işlemci için).
    func durdur() { engine?.pause() }

    var sessiz: Bool { duzey < 0.0005 && hedefDuzey == 0 }

    func ekle(_ n: Nota) {
        os_unfair_lock_lock(&kilit)
        let sonraki = (kSon + 1) % kuyrukBoyu
        if sonraki != kBas { kuyruk[kSon] = n; kSon = sonraki }
        os_unfair_lock_unlock(&kilit)
    }

    /// Bekleyen notaları boşalt (ruh hâli değişince eski desenin geleceği silinsin).
    func temizle(sonrasi: Int64) {
        os_unfair_lock_lock(&kilit)
        var yeni = kBas
        var i = kBas
        while i != kSon {
            if kuyruk[i].zaman < sonrasi { kuyruk[yeni] = kuyruk[i]; yeni = (yeni + 1) % kuyrukBoyu }
            i = (i + 1) % kuyrukBoyu
        }
        kSon = yeni
        os_unfair_lock_unlock(&kilit)
    }

    private func kur() {
        let e = AVAudioEngine()
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else { return }
        let kaynak = AVAudioSourceNode(format: fmt) { [unowned self] _, _, frameCount, abl -> OSStatus in
            let b = UnsafeMutableAudioBufferListPointer(abl)
            guard b.count >= 2, let l = b[0].mData?.assumingMemoryBound(to: Float.self),
                  let r = b[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            self.uret(l, r, Int(frameCount))
            return noErr
        }
        let rv = AVAudioUnitReverb()
        rv.loadFactoryPreset(.largeHall)
        rv.wetDryMix = 32
        e.attach(kaynak)
        e.attach(rv)
        e.connect(kaynak, to: rv, format: fmt)
        e.connect(rv, to: e.mainMixerNode, format: fmt)
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: e,
                                               queue: .main) { [weak self] _ in
            guard let self, self.hedefDuzey > 0 else { return }
            try? self.engine?.start()
        }
        engine = e
        reverb = rv
    }

    // MARK: - Ses iş parçacığı

    @inline(__always) private func gurultu() -> Double {
        tohum ^= tohum << 13; tohum ^= tohum >> 17; tohum ^= tohum << 5
        return Double(tohum) / Double(UInt32.max) * 2 - 1
    }

    private func kuyruktanAl(_ son: Int64) {
        guard os_unfair_lock_trylock(&kilit) else { return }
        while kBas != kSon, kuyruk[kBas].zaman < son {
            let n = kuyruk[kBas]
            kBas = (kBas + 1) % kuyrukBoyu
            baslat(n)
        }
        os_unfair_lock_unlock(&kilit)
    }

    private func baslat(_ n: Nota) {
        // Boş ses yoksa en yaşlı sesi çal.
        var sec = -1
        var enYasli: Int64 = -1
        for i in 0..<sesSayisi {
            if !sesler[i].aktif { sec = i; break }
            if sesler[i].yas > enYasli { enYasli = sesler[i].yas; sec = i }
        }
        guard sec >= 0 else { return }
        var s = Ses()
        s.aktif = true
        s.calgi = n.calgi
        s.f = n.frekans
        s.guc = n.guc
        let a = (n.pan + 1) * .pi / 4
        s.panL = cos(a); s.panR = sin(a)
        s.gonder = n.gonder
        s.uzunluk = Int64(max(0.01, n.sure) * sr)
        if n.calgi == .piyano { s.p3 = max(0.6, min(4.5, 3.2 * pow(220 / n.frekans, 0.4))) }
        // Zamanında başlamadıysa (gecikmeli) baştan çal; erken gelmişse bekle.
        s.yas = min(0, saat - n.zaman)
        sesler[sec] = s
    }

    func uret(_ l: UnsafeMutablePointer<Float>, _ r: UnsafeMutablePointer<Float>, _ n: Int) {
        kuyruktanAl(saat + Int64(n))
        let dt = 1 / sr
        let gecN = max(1, min(gecikmeBoyu - 1, Int(gecikmeSure * sr)))
        let doku = hisirtiDuzey
        for i in 0..<n {
            var L = 0.0, R = 0.0, G = 0.0
            for v in 0..<sesSayisi where sesler[v].aktif {
                let x = ornek(&sesler[v], dt)
                L += x * sesler[v].panL
                R += x * sesler[v].panR
                G += x * sesler[v].gonder
            }
            // Doku: yumuşak yağmur (süzülmüş gürültü + seyrek damla).
            if doku > 0 {
                let w = gurultu()
                dokuLP += 0.08 * (w - dokuLP)
                dokuLP2 += 0.02 * (dokuLP - dokuLP2)
                var d = (dokuLP - dokuLP2) * 0.9
                if tohum % 9000 == 0 { d += gurultu() * 0.4 }
                L += d * doku * 0.5
                R += (d * 0.8 + gurultu() * 0.004) * doku * 0.5
            }
            // Stereo ping-pong gecikme.
            let okuma = (gecYaz - gecN + gecikmeBoyu) % gecikmeBoyu
            let dl = Double(gecL[okuma]), dr = Double(gecR[okuma])
            gecL[gecYaz] = Float(G * 0.5 + dr * 0.38)
            gecR[gecYaz] = Float(dl * 0.38)
            gecYaz = (gecYaz + 1) % gecikmeBoyu
            L += dl * 0.55; R += dr * 0.55

            duzey += (hedefDuzey - duzey) * 0.00004   // ~0,6 sn'de yumuşak geçiş
            l[i] = Float(tanh(L * 0.55) * duzey)
            r[i] = Float(tanh(R * 0.55) * duzey)
        }
        saat += Int64(n)
    }

    /// Tek sesin bir örneği.
    @inline(__always) private func ornek(_ s: inout Ses, _ dt: Double) -> Double {
        s.yas += 1
        if s.yas <= 0 { return 0 }
        let t = Double(s.yas) * dt
        let birakildi = s.yas > s.uzunluk
        let tb = birakildi ? Double(s.yas - s.uzunluk) * dt : 0
        let f = s.f, g = s.guc
        let ikiPi = 2 * Double.pi
        var y = 0.0
        switch s.calgi {
        case .piyano:
            // Keçeli piyano: hafif inarmonik kısmiler, üst kısmiler daha çabuk söner; çift tel vuruşu.
            let tau = s.p3
            let parlak = 0.42 + 0.35 * g
            var amp = 1.0
            // Kısmi k'nın sönümü: exp(-t/tk), tk = tau/(1+0.65(k-1)) → çarpanla yinelemeli (az exp).
            var e1 = exp(-t / (tau * 0.18)), e2 = exp(-t / tau)
            let r1 = exp(-t * 0.65 / (tau * 0.18)), r2 = exp(-t * 0.65 / tau)
            for k in 1...7 {
                let kd = Double(k)
                let fk = f * kd * (1 + 0.00035 * kd * kd)
                if fk > 9000 || amp < 0.002 { break }
                let env = 0.55 * e1 + 0.45 * e2
                y += amp * env * sin(ikiPi * fk * t)
                if k <= 2 { y += amp * 0.5 * env * sin(ikiPi * fk * 1.0009 * t) }
                amp *= parlak / (kd * 0.35 + 0.65)
                e1 *= r1; e2 *= r2
            }
            y *= 0.32
            // Çekiç: kısa, boğuk vuruş.
            if t < 0.02 {
                s.lp += 0.25 * (gurultu() - s.lp)
                y += s.lp * exp(-t / 0.004) * 0.25 * g
            }
            y *= min(1, t / 0.0015)
            if birakildi { y *= exp(-tb / 0.28); if tb > 1.4 { s.aktif = false } }
            if t > tau * 4 || (birakildi && tb > 1.4) { s.aktif = false }
            // Keçe: tek kutuplu alçak geçiren
            let fc = 1800 + 3200 * g
            s.lp2 += (1 - exp(-ikiPi * fc * dt)) * (y - s.lp2)
            y = s.lp2
        case .epiyano:
            let I = (0.6 + 1.6 * g) * exp(-t / 0.5) + 0.25
            s.p0 += f * dt; if s.p0 > 1 { s.p0 -= 1 }
            let mod = sin(ikiPi * s.p0)
            y = sin(ikiPi * s.p0 + I * mod) * exp(-t / 2.4)
            y += sin(ikiPi * f * 14 * t) * 0.05 * g * exp(-t / 0.04)
            y *= 0.45 * min(1, t / 0.002)
            y *= 1 + 0.12 * sin(ikiPi * 4.5 * t)   // hafif tremolo
            if birakildi { y *= exp(-tb / 0.2); if tb > 1 { s.aktif = false } }
            if t > 8 { s.aktif = false }
        case .pad:
            // Üç hafif ayrık saw + bir oktav altı sinüs; yavaş açılan süzgeç.
            @inline(__always) func saw(_ p: inout Double, _ h: Double) -> Double {
                let inc = h * dt
                p += inc; if p >= 1 { p -= 1 }
                var v = 2 * p - 1
                if p < inc { let x = p / inc; v -= x + x - x * x - 1 }          // polyBLEP
                else if p > 1 - inc { let x = (p - 1) / inc; v -= x * x + x + x + 1 }
                return v
            }
            let saw = saw(&s.p0, f * 0.996) + saw(&s.p1, f) + saw(&s.p2, f * 1.004)
            s.p3 += f * 0.5 * dt; if s.p3 >= 1 { s.p3 -= 1 }
            let x = saw / 3 + 0.5 * sin(ikiPi * s.p3)
            let fc = 350 + 1400 * parlaklik * (0.85 + 0.15 * sin(ikiPi * 0.07 * t))
            let k = 2 * sin(.pi * min(fc, sr / 6) * dt)
            s.lp += k * s.bp
            let hp = x - s.lp - 0.9 * s.bp
            s.bp += k * hp
            let atak = min(1, t / 2.2)
            var env = atak * atak * (3 - 2 * atak)
            if birakildi { env *= exp(-tb / 1.6); if tb > 6 { s.aktif = false } }
            y = s.lp * env * 0.22
        case .kalimba:
            y = sin(ikiPi * f * t) * exp(-t / 0.9) + 0.35 * sin(ikiPi * f * 5.95 * t) * exp(-t / 0.09)
                + 0.15 * sin(ikiPi * f * 3.02 * t) * exp(-t / 0.25)
            y *= 0.4 * min(1, t / 0.001)
            if t > 4 { s.aktif = false }
        case .bas:
            s.p0 += f * dt; if s.p0 >= 1 { s.p0 -= 1 }
            let x = sin(ikiPi * s.p0) + 0.22 * sin(2 * ikiPi * s.p0) + 0.06 * sin(3 * ikiPi * s.p0)
            var env = min(1, t / 0.012) * (0.7 + 0.3 * exp(-t / 0.25))
            if birakildi { env *= exp(-tb / 0.12); if tb > 0.8 { s.aktif = false } }
            s.lp += (1 - exp(-ikiPi * 700 * dt)) * (x - s.lp)
            y = s.lp * env * 0.55
        case .kick:
            let ff = 44 + 70 * exp(-t / 0.035)
            s.p0 += ff * dt
            y = sin(ikiPi * s.p0) * exp(-t / 0.28) * 0.7 * min(1, t / 0.002)
            if t > 1 { s.aktif = false }
        case .firca:
            // Fırça: bant geçiren gürültü, yumuşak süpürme.
            let w = gurultu()
            let fc = 3500.0
            let k = 2 * sin(.pi * fc * dt)
            s.lp += k * s.bp
            let hp = w - s.lp - 1.2 * s.bp
            s.bp += k * hp
            let env = min(1, t / 0.012) * exp(-t / 0.09)
            y = s.bp * env * 0.16
            if t > 0.6 { s.aktif = false }
        case .hisirti:
            // Shaker / hi-hat: yüksek geçiren gürültü, çok kısa.
            let w = gurultu()
            s.lp += 0.35 * (w - s.lp)
            y = (w - s.lp) * exp(-t / 0.028) * 0.12 * min(1, t / 0.003)
            if t > 0.3 { s.aktif = false }
        case .cin:
            // Çan / zil: armonik olmayan kısmiler, uzun sönüm, ufak.
            y = sin(ikiPi * f * t) * exp(-t / 2.5) + 0.4 * sin(ikiPi * f * 2.76 * t) * exp(-t / 1.1)
                + 0.2 * sin(ikiPi * f * 5.4 * t) * exp(-t / 0.4)
            y *= 0.16 * min(1, t / 0.003)
            if t > 7 { s.aktif = false }
        }
        return y * g
    }
}
