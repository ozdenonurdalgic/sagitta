// Okuma özelliklerinin saf mantığı için küçük sınama.
// Çalıştırmak için (geçici klasörde):
//   cp scripts/okuma_test.swift /tmp/t/main.swift && swiftc Sources/Yazi/ReadingLogic.swift /tmp/t/main.swift -o /tmp/t/t && /tmp/t/t
import Foundation

var fails = 0
func check(_ c: Bool, _ m: String, line: Int = #line) { if !c { fails += 1; print("HATA \(line): \(m)") } }

let bism = "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n"
let text = bism + "Sabah erkenden kalktım. Hava soğuktu! Sonra çay demledim.\n\nİkinci paragraf ⟦buraya bak⟧ burada. Devamı var mı?\n⟦sadece not⟧\nÜçüncü \"alıntı.\" Son"

// İskelet
let o = ReadingLogic.outline(text)
check(o.count == 3, "iskelet sayısı \(o.count) \(o.map(\.first))")
check(o.first?.first == "Sabah erkenden kalktım.", "ilk cümle \(o.first?.first ?? "")")
check(o.first?.words == 8, "kelime \(o.first?.words ?? -1)")
check(o.count > 1 && o[1].first == "İkinci paragraf burada.", "not ayıklama \(o.count > 1 ? o[1].first : "")")
check(o.count > 2 && o[2].first == "Üçüncü \"alıntı.\"", "tırnak")
check(ReadingLogic.outline("").isEmpty, "boş")
check(ReadingLogic.outline(bism).isEmpty, "yalnız bismillah")
check(ReadingLogic.outline(String(repeating: "kelime ", count: 60))[0].first.hasSuffix("…"), "kırpma")
check(ReadingLogic.outline("3.14 sayısı. İkinci")[0].first == "3.14 sayısı.", "ondalık")

// Cümleler
let ns = text as NSString
let paras = ReadingLogic.paragraphs(ns)
check(ReadingLogic.sentences(ns, in: paras[0]).map { ns.substring(with: $0) }
      == ["Sabah erkenden kalktım.", "Hava soğuktu!", "Sonra çay demledim."], "cümleler")

// Sesli okuma
let q = ReadingLogic.speechQueue(text, from: 0)
check(q.count == 7, "okuma sayısı \(q.count) \(q.map(\.1))")
check(!q.contains { $0.1.contains("⟦") || $0.1.contains("بِسْمِ") }, "not/bismillah okunmaz")
check(q.count > 3 && q[3].1 == "İkinci paragraf burada.", "boşluk sadeleşir")
let mid = ns.range(of: "Devamı").location
check(ReadingLogic.speechQueue(text, from: mid).first?.1.hasPrefix("İkinci") == true, "paragraf başından")
check(ReadingLogic.speechQueue(text, from: ns.length).isEmpty, "sonda boş")

// Yankı
check(ReadingLogic.fold("IŞIĞI Çiçek İnce") == "isigi cicek ince", "sadeleştirme \(ReadingLogic.fold("IŞIĞI Çiçek İnce"))")
check(ReadingLogic.stem("Gözlerinde") == "gozle", "kök")
check(ReadingLogic.stem("ve") == nil && ReadingLogic.stem("Çünkü") == nil && ReadingLogic.stem("sonra") == nil, "sık kelimeler")
let e = "Gözleri yorgundu. Kadın gözlerini kapadı ve bir şey düşündü, çünkü çünkü."
let er = ReadingLogic.echoes(e).map { (e as NSString).substring(with: $0) }
check(er == ["Gözleri", "gözlerini"], "yankı \(er)")
check(ReadingLogic.echoes("Deniz " + String(repeating: "x", count: 400) + " denizler").isEmpty, "uzak tekrar")
check(ReadingLogic.echoes("Deniz ⟦deniz⟧ kıyı").isEmpty, "notlar sayılmaz")
check(ReadingLogic.echoes("Deniz ve denize karşı").count == 2, "deniz/denize")
check(ReadingLogic.echoes(bism + "Deniz denize").count == 2, "bismillah sonrası")

// İlham önbelleği
check(ReadingLogic.roughChange("abcdef", "abcdef") == 0, "aynı")
check(ReadingLogic.roughChange("abcdef", "abXdef") == 1, "tek harf")
check(ReadingLogic.roughChange("abc", "abcdefgh") == 5, "ekleme")
check(ReadingLogic.roughChange("aaaa", "aa") == 2, "örtüşme")
check(ReadingLogic.roughChange("", "") == 0, "boş")

// Kesikler
let d = Date(timeIntervalSince1970: 0)
let file = ReadingLogic.cutEntry("ilk kesik\nikinci satır", date: d) + ReadingLogic.cutEntry("yeni kesik", date: d)
let cuts = ReadingLogic.parseCuts(file)
check(cuts.count == 2 && cuts[0].1 == "yeni kesik" && cuts[1].1 == "ilk kesik\nikinci satır", "kesikler \(cuts)")
check(ReadingLogic.parseCuts("").isEmpty, "kesik yok")

print(fails == 0 ? "TAMAM" : "\(fails) hata")
exit(fails == 0 ? 0 : 1)
