// Her ruh hâlini iki enerji düzeyinde WAV'a çizer, tepe/RMS/süre ölçer.
// Derle (main.swift adıyla): swiftc -O Sources/Yazi/Muzik*.swift main.swift  → ./a.out <çıkış klasörü>
import AVFoundation
import AppKit
var kotu = false

enum Claude {   // sınamada sahte
    struct Reply { var text = ""; var usage: [String: Any] = [:]; var cost = 0.0; var model = "" }
    static func run(model: String, system: String, input: String, effort: String? = nil, timeout: TimeInterval = 120,
                    completion: @escaping (Result<Reply, Error>) -> Void) {}
    static func logUsage(kind: String, _ r: Reply) {}
}

final class Store {   // sınamada sahte
    static let shared = Store()
    let meta = URL(fileURLWithPath: NSTemporaryDirectory())
}

// Üretilen programlar hatasız mı, birbirinden farklı mı?
for d in Duygu.allCases {
    var z = Zar(UInt64.random(in: 1...UInt64.max))
    var metinler = Set<String>()
    var hatalar: [String] = []
    for _ in 0..<30 {
        let m = Uretici.program(Stil.hepsi[d]!.palet, uzunluk: 8, &z, yerel: nil)
        metinler.insert(m)
        hatalar += TidalProgram.coz(m).hatalar
    }
    print("\(d.rawValue): 30 programdan \(metinler.count) farklı, \(hatalar.count) hata \(hatalar.prefix(2))")
    if !hatalar.isEmpty { kotu = true }
}
let dir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let saniye = 24.0
for d in Duygu.allCases {
    for e in [0.1, 0.8] {
        let m = Muzik()
        let t0 = Date()
        let (l, r, sr) = m.cevrimdisi(d, enerji: e, saniye: saniye)
        let sure = Date().timeIntervalSince(t0)
        let tepe = max(l.map(abs).max()!, r.map(abs).max()!)
        let rms = sqrt(l.reduce(0) { $0 + Double($1 * $1) } / Double(l.count))
        let nan = l.contains { !$0.isFinite } || r.contains { !$0.isFinite }
        print(String(format: "%-8@ e=%.1f  tepe %.3f  rms %.4f  çizim %.2fs (%%%.1f gerçek zaman)%@", d.rawValue as NSString, e,
                     tepe, rms, sure, sure / saniye * 100, nan ? "  NaN!" : ""))
        if nan || tepe > 0.999 || rms < 0.002 { kotu = true }
        let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2)!
        let url = dir.appendingPathComponent("\(d.rawValue)-\(Int(e * 10)).wav")
        let f = try! AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: sr,
                                 AVNumberOfChannelsKey: 2, AVLinearPCMBitDepthKey: 16])
        let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(l.count))!
        b.frameLength = AVAudioFrameCount(l.count)
        for i in 0..<l.count { b.floatChannelData![0][i] = l[i]; b.floatChannelData![1][i] = r[i] }
        try! f.write(from: b)
    }
}
exit(kotu ? 1 : 0)
