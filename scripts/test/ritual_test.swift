import Foundation
// Ritüel saf mantık testleri: swiftc Sources/Yazi/Takvim.swift scripts/test/ritual_test.swift -o /tmp/rt && /tmp/rt
var fails = 0
func expect(_ c: Bool, _ m: String) { if !c { fails += 1; print("HATA:", m) } else { print("ok:", m) } }
let ist = TimeZone(identifier: "Europe/Istanbul")!
var cal = Calendar(identifier: .gregorian); cal.timeZone = ist
let d = cal.date(from: DateComponents(year: 2026, month: 11, day: 12, hour: 15))!

// Tarih satırı
expect(Takvim.miladi(d, tz: ist) == "12 Kasım 2026", "miladi \(Takvim.miladi(d, tz: ist))")
let h = Takvim.hicri(d, tz: ist)
expect(h == "2 Cemaziyelahir 1448", "hicri \(h)")
let r1 = cal.date(from: DateComponents(year: 2026, month: 2, day: 19, hour: 12))!
expect(Takvim.hicri(r1, tz: ist).contains("Ramazan 1447"), "ramazan 1447: \(Takvim.hicri(r1, tz: ist))")
expect(Takvim.sayi(1234) == "1.234" && Takvim.sayi(12) == "12" && Takvim.sayi(1234567) == "1.234.567", "sayi")
let line = TemmetSatiri.make(date: d, words: 1234, tz: ist); print(line)
expect(line == "Temmet · 12 Kasım 2026 · 2 Cemaziyelahir 1448 · 1.234 kelime", "temmet satırı")

// Kelime sayısı, temmet bulma, son cümle
let doc = "بِسْمِ اللَّهِ\nBir gün yola çıktım. Deniz ⟦not burada⟧ maviydi ve\n" + line + "\n"
expect(Metin.wordCount(doc) == 7, "kelime sayısı \(Metin.wordCount(doc))")
expect(TemmetSatiri.range(in: doc as NSString) != nil, "temmet bulunur")
expect(TemmetSatiri.range(in: "Temmet değil · x" as NSString) == nil, "yanlış temmet yok")
expect(TemmetSatiri.range(in: "a Temmet · x" as NSString) == nil, "satır ortasında temmet sayılmaz")
expect(Metin.lastSentence(doc) == "Deniz maviydi ve", "yarım cümle '\(Metin.lastSentence(doc) ?? "nil")'")
let full = "بِسْمِ\nİlk cümle. İkinci cümle bitti.\n\n"
expect(Metin.lastSentence(full) == "İkinci cümle bitti.", "tam cümle '\(Metin.lastSentence(full) ?? "")'")
expect(Metin.lastSentence("بِسْمِ\n\n") == nil, "boş yazı")
expect(Metin.lastSentence("Dedi ki: \"Gel!\"") == "Dedi ki: \"Gel!\"", "tırnak")
expect(Metin.lastSentence("Bitti.\nYeni paragraf yarım") == "Yeni paragraf yarım", "paragraf sınırı")
let long = String(repeating: "kelime ", count: 60) + "son"
let ls = Metin.lastSentence(long)!; expect(ls.hasPrefix("…") && ls.count <= 162 && ls.hasSuffix("son"), "uzun kırpılır")

// Güneş: İstanbul (UTC+3), 12 Kasım 2026 ≈ imsak 06.15, güneş 07.47, öğle 12.48, ikindi 15.26, akşam 17.47
let v = Gunes.vakitler(for: d, lat: 41.01, lon: 28.98, tz: ist)
let f = DateFormatter(); f.timeZone = ist; f.dateFormat = "HH:mm"
print([v.imsak, v.gunes, v.ogle, v.ikindi, v.aksam, v.yatsi].map(f.string))
func near(_ x: Date, _ day: Date, _ hh: Int, _ mm: Int, _ tol: Double = 8) -> Bool {
    let t = cal.date(bySettingHour: hh, minute: mm, second: 0, of: day)!; return abs(x.timeIntervalSince(t)) < tol * 60 }
expect(near(v.gunes, d, 7, 47), "gün doğumu"); expect(near(v.ogle, d, 12, 47), "öğle"); expect(near(v.aksam, d, 17, 47), "akşam")
expect(near(v.ikindi, d, 15, 25, 10), "ikindi"); expect(near(v.imsak, d, 6, 15, 12), "imsak")
let j = cal.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 12))!
let vj = Gunes.vakitler(for: j, lat: 41.01, lon: 28.98, tz: ist); print([vj.gunes, vj.aksam].map(f.string))
expect(near(vj.gunes, j, 5, 32, 10) && near(vj.aksam, j, 20, 39, 10), "haziran gün dönümü")
let osl = TimeZone(identifier: "Europe/Oslo")!
let vo = Gunes.vakitler(for: j, lat: 69.6, lon: 18.9, tz: osl)   // Tromsø: gece yarısı güneşi, çökmesin
expect(VakitIsigi.anchors(vo).count >= 3, "kutup yazı çapaları")

// Vakit ışığı tonu
for hh in [0, 3, 6, 8, 12, 15, 17, 19, 22] {
    let t = VakitIsigi.ton(at: cal.date(bySettingHour: hh, minute: 0, second: 0, of: d)!, v)
    print(hh, String(format: "%.3f r%.2f g%.2f b%.2f", t.amount, t.r, t.g, t.b)); expect(t.amount <= 0.08 + 1e-9, "ton sınırı \(hh)")
}
expect(VakitIsigi.ton(at: cal.date(bySettingHour: 13, minute: 0, second: 0, of: d)!, v).amount < 0.001, "öğle nötr")
let a0 = VakitIsigi.ton(at: v.gunBasi, v), a1 = VakitIsigi.ton(at: v.gunBasi.addingTimeInterval(86399), v)
expect(abs(a0.amount - a1.amount) < 0.001, "gece yarısında süreklilik")
var maxJump = 0.0, prev = VakitIsigi.ton(at: v.gunBasi, v)
for m in stride(from: 4, to: 1440, by: 4) {
    let t = VakitIsigi.ton(at: v.gunBasi.addingTimeInterval(Double(m) * 60), v)
    maxJump = max(maxJump, abs(t.amount - prev.amount), abs(t.r - prev.r) * t.amount); prev = t
}
expect(maxJump < 0.006, "4 dakikalık adımlar sezilmez (\(maxJump))")
let k = Gunes.konum(tz: ist, defaults: UserDefaults(suiteName: "yazi-test-\(UUID())")!); expect(k.lat == 41 && abs(k.lon - 28.98) < 0.01, "konum")
let kb = Gunes.konum(tz: TimeZone(identifier: "Europe/Berlin")!, defaults: UserDefaults(suiteName: "yazi-test-\(UUID())")!); expect(abs(kb.lon - 15) < 0.01, "berlin boylam")

// Mürekkep izi sayımı
let log = "gün:2026-11-12\n\nheader a/x.txt b/x.txt\n+++ b/x.txt\n+Merhaba dünya.\n-silinen\n@@ -1 +1 @@\n+بِسْمِ اللَّهِ\ngün:2026-11-11\n+abc 12\ngün:2026-11-12\n+ek\n"
let p = MurekkepSayim.parse(log); print(p)
expect(p["2026-11-12"] == 14 && p["2026-11-11"] == 3, "mürekkep sayımı")
expect(MurekkepSayim.leke(0) == nil && MurekkepSayim.leke(100_000)!.radius == 8.0, "leke")
if CommandLine.arguments.count > 1, let s = try? String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8) {
    let real = MurekkepSayim.parse(s)
    print("gerçek günlük:", real.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "))
}
print(fails == 0 ? "HEPSİ GEÇTİ" : "\(fails) HATA"); exit(fails == 0 ? 0 : 1)

// Dinî paket kapalı: "Son · " öneki, hicri yok, yine Temmet sayılır.
let sade = TemmetSatiri.make(date: d, words: 12, tz: ist, dini: false)
expect(sade.hasPrefix("Son · ") && !sade.contains("1448"), "sade bitiş satırı: \(sade)")
expect(TemmetSatiri.isTemmet(sade), "sade satır bitiş sayılır")
expect(TemmetSatiri.range(in: ("metin\n" + sade) as NSString) != nil, "sade satır bulunur")
if fails > 0 { exit(1) }
