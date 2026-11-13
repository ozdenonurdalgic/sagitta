import AVFoundation
import AppKit

/// Tuş sesi: gerçek mekanik klavye kayıtları (Mechvibes paketleri, MIT) ve Sagitta'nın
/// kendi sentezlediği daktilo/yumuşak paketler (scripts/synth_sounds.py). Kaynaklar: Sounds/SOUNDS.md.
/// Her tuşa basışta ve bırakışta ayrı ses; harflerde 12 farklı tuştan rastgele biri.
final class KeySound {
    static let shared = KeySound()

    /// Paket türü (Ayarlar'da gruplamak için).
    enum Category: String, CaseIterable {
        case mekanik = "Mekanik"
        case daktilo = "Daktilo"
        case yumusak = "Yumuşak"

        /// Arayüz dilinde görünen ad (rawValue Türkçe anahtardır).
        var ad: String {
            switch self {
            case .mekanik: return L("Mekanik")
            case .daktilo: return L("Daktilo")
            case .yumusak: return L("Yumuşak")
            }
        }
    }

    struct Pack {
        let id: String
        let title: String
        var category: Category = .mekanik
    }
    // Kimlikler UserDefaults'ta saklanır ve Sounds/ altındaki klasör adlarıdır.
    static let packs: [Pack] = [
        Pack(id: "eg-oreo", title: L("EG Oreo — tok, derin (thock)")),
        Pack(id: "topre-purple-hybrid-pbt", title: L("Topre — kremsi, yumuşak")),
        Pack(id: "cherrymx-brown-pbt", title: L("Cherry MX Brown — hafif tıkırtı")),
        Pack(id: "cherrymx-brown-abs", title: L("Cherry MX Brown (ABS) — daha parlak tıkırtı")),
        Pack(id: "cherrymx-black-abs", title: L("Cherry MX Black — ağır, lineer")),
        Pack(id: "cherrymx-black-pbt", title: L("Cherry MX Black (PBT) — ağır, daha tok")),
        Pack(id: "cherrymx-red-abs", title: L("Cherry MX Red — hafif, lineer")),
        Pack(id: "eg-crystal-purple", title: L("EG Crystal Purple — parlak")),
        Pack(id: "cherrymx-blue-pbt", title: L("Cherry MX Blue — tıklamalı, belirgin")),
        Pack(id: "cherrymx-blue-abs", title: L("Cherry MX Blue (ABS) — tıklamalı, keskin")),
        Pack(id: "daktilo-sentez", title: L("Eski daktilo — çekiç kâğıda"), category: .daktilo),
        Pack(id: "yumusak-kece", title: L("Keçe — alçak, boğuk"), category: .yumusak),
        Pack(id: "damla", title: L("Damla — neredeyse sessiz"), category: .yumusak),
    ]
    static func packs(in c: Category) -> [Pack] { packs.filter { $0.category == c } }

    /// Müzik ruh hâllerinin arayüz dilindeki adları. Muzik*.swift sınamalarda tek başına derlendiği
    /// için (scripts/test/muzik_*.swift) çeviri orada değil burada; `Duygu.baslik` Türkçe kalır.
    static func duyguAdi(_ d: Duygu) -> String {
        switch d {
        case .sakin: return L("Sakin")
        case .huzunlu: return L("Hüzünlü")
        case .umutlu: return L("Umutlu")
        case .coskulu: return L("Coşkulu")
        case .gergin: return L("Derin, gergin")
        }
    }
    /// Çalan Kod penceresinin başlığı (MuzikKodPenceresi.baslik'a verilir).
    static var calanKodBasligi: String { L("Çalan Kod") }
    static let off = "kapali"
    // Düzey adları UserDefaults'ta saklanır (Türkçe anahtar); gösterirken `duzeyAdi(_:)`.
    static let volumes: [(String, Float)] = [("Fısıltı", 0.18), ("Kısık", 0.35), ("Orta", 0.6), ("Yüksek", 0.9)]

    /// Saklanan düzey adının (tuş sesi ve müzik ortak) arayüz dilindeki karşılığı.
    static func duzeyAdi(_ ad: String) -> String {
        switch ad {
        case "Fısıltı": return L("Fısıltı")
        case "Kısık": return L("Kısık")
        case "Orta": return L("Orta")
        case "Yüksek": return L("Yüksek")
        case "Kapalı": return L("Kapalı")
        default: return ad
        }
    }

    var packID: String {
        get { UserDefaults.standard.string(forKey: "tusSesi") ?? "eg-oreo" }
        set { UserDefaults.standard.set(newValue, forKey: "tusSesi"); load() }
    }
    /// Her tuşta aynı tek ses (bırakma sesi yok, boşluk/Enter/sil farkı yok). Varsayılan açık:
    /// amaç mekanik klavye ya da daktilo taklidi değil, sakin bir dokunuş hissi.
    var uniform: Bool {
        get { UserDefaults.standard.object(forKey: "tusSesiTek") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "tusSesiTek") }
    }

    var volumeName: String {
        get { UserDefaults.standard.string(forKey: "tusSesiDuzey") ?? "Kısık" }
        set { UserDefaults.standard.set(newValue, forKey: "tusSesiDuzey"); applyVolume() }
    }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var next = 0
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var letters: [Int] = []
    private var lastLetter = -1
    private var heldLetter: [UInt16: Int] = [:]

    private init() {
        for _ in 0..<12 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            players.append(p)
        }
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine,
                                               queue: .main) { [weak self] _ in self?.restart() }
        load()
    }

    private func load() {
        buffers = [:]
        letters = []
        engine.stop()
        guard packID != Self.off,
              let dir = Bundle.main.resourceURL?.appendingPathComponent("Sounds/\(packID)") else { return }
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        var format: AVAudioFormat?
        for url in files where url.pathExtension == "wav" {
            guard let f = try? AVAudioFile(forReading: url),
                  let b = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)),
                  (try? f.read(into: b)) != nil else { continue }
            buffers[url.deletingPathExtension().lastPathComponent] = b
            format = f.processingFormat
        }
        letters = (0..<20).filter { buffers["harf\($0)_d"] != nil }
        guard let format else { return }
        for p in players { engine.connect(p, to: engine.mainMixerNode, format: format) }
        applyVolume()
        restart()
    }

    private func restart() {
        guard !buffers.isEmpty else { return }
        if !engine.isRunning { try? engine.start() }
        for p in players where !p.isPlaying { p.play() }
    }

    private func applyVolume() {
        engine.mainMixerNode.outputVolume = Self.volumes.first { $0.0 == volumeName }?.1 ?? 0.35
    }

    private func name(for keyCode: UInt16, down: Bool) -> String? {
        switch keyCode {
        case 49: return "bosluk"
        case 36, 76: return "enter"
        case 51, 117: return "sil"
        default:
            guard !letters.isEmpty else { return nil }
            if down {
                var i = letters.randomElement()!
                if letters.count > 1 { while i == lastLetter { i = letters.randomElement()! } }
                lastLetter = i
                heldLetter[keyCode] = i
                return "harf\(i)"
            }
            // Bırakırken aynı tuşun bırakma sesi.
            return heldLetter.removeValue(forKey: keyCode).map { "harf\($0)" }
        }
    }

    /// Klavye olayında çağrılır.
    func handle(_ e: NSEvent) {
        guard !buffers.isEmpty else { return }
        let down = e.type == .keyDown
        if down && e.isARepeat { return }
        if uniform {
            guard down, let b = buffers["harf0_d"] ?? buffers.first(where: { $0.key.hasSuffix("_d") })?.value else { return }
            play(b, gain: 1)
            return
        }
        guard let base = name(for: e.keyCode, down: down),
              let b = buffers[base + (down ? "_d" : "_u")] else { return }
        play(b, gain: down ? 1 : 0.7)
    }

    private func play(_ b: AVAudioPCMBuffer, gain: Float) {
        restart()
        let p = players[next]
        next = (next + 1) % players.count
        p.volume = gain
        p.scheduleBuffer(b, at: nil, options: [.interrupts])
        if !p.isPlaying { p.play() }
    }

    /// Menüden paket seçince kısa bir örnek: birkaç harf, boşluk, birkaç harf.
    func preview() {
        guard !buffers.isEmpty else { return }
        let seq: [(UInt16, Double)] = [(0, 0), (1, 0.13), (2, 0.24), (49, 0.40), (3, 0.58), (4, 0.69), (5, 0.82), (36, 1.05)]
        if uniform, let b = buffers["harf0_d"] ?? buffers.first(where: { $0.key.hasSuffix("_d") })?.value {
            for (_, t) in seq { DispatchQueue.main.asyncAfter(deadline: .now() + t) { [self] in play(b, gain: 1) } }
            return
        }
        for (code, t) in seq {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [self] in
                if let n = name(for: code, down: true), let b = buffers[n + "_d"] { play(b, gain: 1) }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { [self] in
                    if let n = name(for: code, down: false), let b = buffers[n + "_u"] { play(b, gain: 0.7) }
                }
            }
        }
    }
}
