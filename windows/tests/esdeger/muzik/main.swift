// Müzik mantığının mac (Swift) ve Windows (TS) eşdeğerliği. Bkz. calistir.sh.
import Foundation

let data = FileHandle.standardInput.readDataToEndOfFile()
let girdi = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
Desen.oturum = 0x1234_5678_9ABC
var out: [String: Any] = [:]

func olayJ(_ o: TOlay) -> [Any] {
    let k = o.k
    return [o.bas, o.sure, k.n ?? NSNull(), k.akor ?? NSNull(), k.s ?? NSNull(), k.gain ?? NSNull(), k.pan ?? NSNull(),
            k.legato ?? NSNull(), k.octave ?? NSNull(), k.delay ?? NSNull()]
}

out["desen"] = (girdi["desen"] as! [String]).map { s -> [[Any]] in
    (0..<6).map { c in Desen.coz(s).olaylar(dongu: c).map { [$0.bas, $0.sure, $0.deger] } }
}
out["oklid"] = (1...8).flatMap { k in (k...12).map { n in Desen.oklid(k, n, k % 3).map { $0 ? 1 : 0 } } }

func programJ(_ metin: String) -> [String: Any] {
    let p = TidalProgram.coz(metin)
    return ["hatalar": p.hatalar, "satirlar": p.satirlar.map { s -> [String: Any] in
        ["ad": s.ad, "kod": s.kod, "enerji": [s.enerji.lowerBound, s.enerji.upperBound],
         "olaylar": (-1..<9).map { c in s.desen.sorgu(c).map(olayJ) }]
    }]
}
out["tidal"] = (girdi["tidal"] as! [String]).map(programJ)

out["duygu"] = (girdi["duygu"] as! [String]).map { m -> [String: Any] in
    var p: [String: Double] = [:]
    for (d, v) in Duygu.puanlar(m) { p[d.rawValue] = v }
    return ["puan": p, "tahmin": Duygu.tahmin(m)?.rawValue ?? NSNull(), "sade": Duygu.sadelestir(m)]
}

func palet(_ j: [String: Any]) -> Palet {
    var p = Palet(ezgiSes: j["ezgiSes"] as! [String], ezgiOktav: j["ezgiOktav"] as! Int, arpejSes: j["arpejSes"] as! [String],
                  arpejOktav: j["arpejOktav"] as! Int, padAkor: j["padAkor"] as! [String], padOktav: j["padOktav"] as! Int,
                  bas: j["bas"] as! [String], ezgiDonusum: j["ezgiDonusum"] as! [String])
    if let x = j["ezgiLegato"] as? Double { p.ezgiLegato = x }
    if let x = j["arpejEnerji"] as? Double { p.arpejEnerji = x }
    if let x = j["basEnerji"] as? Double { p.basEnerji = x }
    if let x = j["eslik"] as? [String] { p.eslik = x }
    if let x = j["ritim"] as? [[String]] { p.ritim = x }
    if let x = j["oklidHh"] as? Bool { p.oklidHh = x }
    return p
}
var uret: [Any] = []
for (i, pj) in (girdi["paletler"] as! [[String: Any]]).enumerated() {
    for t in 0..<6 {
        var z = Zar(UInt64(1000 + i * 77 + t * 13_001) &* 0x9E37_79B9)
        let metin = Uretici.program(palet(pj), uzunluk: 8, &z, yerel: nil)
        uret.append(["metin": metin, "zar": String(z.next()), "prog": programJ(metin)])
    }
}
out["uretici"] = uret
var z = Zar(42)
out["rastgele"] = (0..<200).map { i -> [Any] in
    [Int.random(in: 0..<(i % 9 + 1), using: &z), Double.random(in: 0..<1, using: &z), Double.random(in: 0...1, using: &z),
     Double.random(in: -4...4, using: &z)]
}
out["enerji"] = [0, 10, 20, 100, 260, 400].map { YazmaIzi.enerji(hiz: Double($0)) }
let j = try! JSONSerialization.data(withJSONObject: out, options: [.sortedKeys])
FileHandle.standardOutput.write(j)
