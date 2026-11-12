import AVFoundation

/// Daktilo zili ve şaryo sesi. Mechvibes paketlerinde yok; burada, yerelde sentezlenir
/// (indirme yok). Tuş sesinin düzeyine uyar, tuş sesi "Kapalı" ise susar.
final class Zil {
    static let shared = Zil()

    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    private var engine: AVAudioEngine?
    private var players: [AVAudioPlayerNode] = []
    private var next = 0
    private lazy var bellBuffer = makeBell()
    private lazy var carriageBuffer = makeCarriage()

    private init() {}

    /// Tuş sesinin düzeyi; kapalıysa nil.
    private var volume: Float? {
        let k = KeySound.shared
        guard k.packID != KeySound.off else { return nil }
        return KeySound.volumes.first { $0.0 == k.volumeName }?.1 ?? 0.35
    }

    func bell() { play(bellBuffer, gain: 0.8) }
    func carriage() { play(carriageBuffer, gain: 0.9) }

    private func play(_ b: AVAudioPCMBuffer?, gain: Float) {
        guard let b, let v = volume, let e = ensureEngine() else { return }
        e.mainMixerNode.outputVolume = v
        let p = players[next]
        next = (next + 1) % players.count
        p.volume = gain
        p.scheduleBuffer(b, at: nil, options: [.interrupts])
        if !p.isPlaying { p.play() }
    }

    /// Motor ilk seste kurulur; daktilo kullanılmıyorsa hiç açılmaz.
    private func ensureEngine() -> AVAudioEngine? {
        if engine == nil {
            let e = AVAudioEngine()
            for _ in 0..<3 {
                let p = AVAudioPlayerNode()
                e.attach(p)
                e.connect(p, to: e.mainMixerNode, format: format)
                players.append(p)
            }
            NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: e,
                                                   queue: .main) { [weak self] _ in self?.restart() }
            engine = e
        }
        restart()
        return (engine?.isRunning ?? false) ? engine : nil
    }

    private func restart() {
        guard let e = engine else { return }
        if !e.isRunning { try? e.start() }
        for p in players where !p.isPlaying && e.isRunning { p.play() }
    }

    // MARK: - Sentez

    private func buffer(seconds: Double, _ fill: (UnsafeMutablePointer<Float>, Int, Double) -> Void) -> AVAudioPCMBuffer? {
        let n = Int(seconds * format.sampleRate)
        guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(n)),
              let ch = b.floatChannelData?[0] else { return nil }
        b.frameLength = AVAudioFrameCount(n)
        fill(ch, n, format.sampleRate)
        return b
    }

    /// Yumuşak zil: birkaç sönümlenen sinüs kısmisi, yumuşak başlangıç.
    private func makeBell() -> AVAudioPCMBuffer? {
        buffer(seconds: 1.8) { out, n, sr in
            let f0 = 1318.5   // Mi6
            let partials: [(ratio: Double, amp: Double, tau: Double)] = [
                (1.0, 1.0, 0.85), (2.0, 0.22, 0.45), (2.76, 0.16, 0.30), (5.40, 0.05, 0.12), (1.003, 0.35, 0.95)]
            for i in 0..<n {
                let t = Double(i) / sr
                let attack = t < 0.006 ? 0.5 - 0.5 * cos(.pi * t / 0.006) : 1
                var s = 0.0
                for p in partials { s += p.amp * exp(-t / p.tau) * sin(2 * .pi * f0 * p.ratio * t) }
                out[i] = Float(s * attack * 0.16)
            }
        }
    }

    /// Şaryo "zzzip": süzülmüş gürültü, yükselen bant, cırcır dokusu; sonda hafif bir tok vuruş.
    private func makeCarriage() -> AVAudioPCMBuffer? {
        buffer(seconds: 0.55) { out, n, sr in
            var seed: UInt32 = 0x9E3779B9
            func noise() -> Double {
                seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
                return Double(seed) / Double(UInt32.max) * 2 - 1
            }
            // Durum değişkenli süzgeç (bant geçiren).
            var low = 0.0, band = 0.0
            let sweep = 0.36
            for i in 0..<n {
                let t = Double(i) / sr
                var s = 0.0
                if t < sweep {
                    let p = t / sweep
                    let fc = 520 + 1900 * p * p
                    let f = 2 * sin(.pi * fc / sr)
                    let q = 0.35
                    low += f * band
                    let high = noise() - low - q * band
                    band += f * high
                    let env = min(1, t / 0.03) * (1 - p * 0.55)
                    let ratchet = 0.62 + 0.38 * abs(sin(.pi * t * 58))
                    s += band * env * ratchet * 0.55
                }
                let tt = t - sweep
                if tt >= 0 {
                    // Kolun dayandığı yer: alçak, kısa, yumuşak.
                    s += 0.5 * exp(-tt / 0.045) * sin(2 * .pi * 150 * tt) * min(1, tt / 0.003)
                    s += 0.12 * exp(-tt / 0.02) * noise()
                }
                out[i] = Float(s * 0.3)
            }
        }
    }
}
