// Derle (main.swift adıyla): swiftc -D DUYGU -D TIDAL Sources/Yazi/MuzikDesen.swift Sources/Yazi/MuzikDuygu.swift
//   Sources/Yazi/MuzikTidal.swift Sources/Yazi/MuzikUretici.swift main.swift
import Foundation
var hata = 0
func esit(_ a: String, _ b: String, _ ad: String) { if a != b { print("HATA \(ad): \(a) != \(b)"); hata += 1 } }
func goster(_ s: String, _ d: Int) -> String {
    Desen.coz(s).olaylar(dongu: d).map { o in "\(o.deger)@\(String(format: "%.3g", o.bas))" }.joined(separator: " ")
}
esit(goster("0 2 4 ~", 0), "0@0 2@0.25 4@0.5", "dizi")
esit(goster("0 [2 4]", 0), "0@0 2@0.5 4@0.75", "alt")
esit(goster("<0 3 5>", 4), "3@0", "sira")
esit((0..<4).map { goster("<a <b c>>", $0) }.joined(separator: ","), "a@0,b@0,a@0,c@0", "ic sira")
esit(goster("hh*4", 0), "hh@0 hh@0.25 hh@0.5 hh@0.75", "hizli")
esit(goster("[a b c d]/2", 1), "c@0 d@0.5", "yavas")
esit(goster("0!3 2", 0), "0@0 0@0.25 0@0.5 2@0.75", "tekrar")
esit(goster("[0, 4]", 0), "0@0 4@0", "yigin")
esit(goster("<a b>*2", 0), "a@0 b@0.5", "hizli sira")
let b = (0..<200).map { goster("x?", $0) }.filter { !$0.isEmpty }.count
if b < 60 || b > 140 { print("HATA belki: \(b)"); hata += 1 }
esit(goster("x?", 7), goster("x?", 7), "belki belirlenimli")
esit(goster("[[ bozuk", 0), "bozuk@0", "bozuk girdi hoşgörülü")
#if DUYGU
let d = Duygu.tahmin("bugün çok yalnızım, gözyaşlarım durmuyor, onu özledim")
esit(d?.rawValue ?? "nil", "huzunlu", "duygu hüzün")
esit(Duygu.tahmin("harika bir gün! dans ettik, güldük, çok mutluyuz!")?.rawValue ?? "nil", "coskulu", "duygu coşku")
esit(Duygu.tahmin("masa") .map { $0.rawValue } ?? "nil", "nil", "duygu yok")
#endif
esit(goster("x(3,8)", 0), "x@0 x@0.375 x@0.75", "öklid")
esit(goster("a@3 b", 0), "a@0 b@0.75", "pay")
esit(goster("a _ _ b", 0), "a@0 b@0.75", "uzatma")
let secimler = Set((0..<40).map { goster("[a | b | c]", $0) })
if secimler.count != 3 { print("HATA seçim: \(secimler)"); hata += 1 }
#if TIDAL
func t(_ kod: String, _ c: Int = 0) -> String {
    do {
        return try Tidal.degerlendir(kod).sorgu(c).map { o in
            var s = o.k.s ?? (o.k.akor ?? "") + (o.k.n.map { String(format: "%g", $0) } ?? "")
            if let g = o.k.gain { s += "g\(g)" }
            if let p = o.k.pan { s += "p\(p)" }
            return s + "@" + String(format: "%.3g", o.bas)
        }.joined(separator: " ")
    } catch { return "HATA: \(error)" }
}
esit(t(#"n "0 2""#), "0@0 2@0.5", "tidal n")
esit(t(#"s "bd(3,8)""#), "bd@0 bd@0.375 bd@0.75", "tidal öklid")
esit(t(#"rev $ n "0 2 4 6""#), "6@0 4@0.25 2@0.5 0@0.75", "rev")
esit(t(#"every 2 rev $ n "0 1""#, 0), "1@0 0@0.5", "every 0")
esit(t(#"every 2 rev $ n "0 1""#, 1), "0@0 1@0.5", "every 1")
esit(t(#"fast 2 $ n "0 1""#), "0@0 1@0.25 0@0.5 1@0.75", "fast")
esit(t(#"slow 2 $ n "0 1""#, 1), "1@0", "slow")
esit(t(#"n "0 2" # gain 0.5"#), "0g0.5@0 2g0.5@0.5", "#")
esit(t(#"n "0 2" |+ n 7"#), "7@0 9@0.5", "|+")
esit(t(#"n "0 2" + n "<0 3>""#, 1), "3@0 5@0.5", "+ sıra")
esit(t(#"0.25 ~> n "0 2""#), "0@0.25 2@0.75", "~>")
esit(t(#"off 0.25 (|+ n 7) $ n "0""#), "0@0 7@0.25", "off")
esit(t(#"jux rev $ n "0 2""#), "0p0.15@0 2p0.85@0 2p0.15@0.5 0p0.85@0.5", "jux")
esit(t(#"ply 2 $ n "0 2""#), "0@0 0@0.25 2@0.5 2@0.75", "ply")
esit(t(#"stack [n "0", s "bd*2"]"#), "0@0 bd@0 bd@0.5", "stack")
esit(t(#"cat [n "0", n "5"]"#, 1), "5@0", "cat")
esit(t(#"every 2 (fast 2 . rev) $ n "0 1""#), "1@0 0@0.25 1@0.5 0@0.75", "bileşim")
esit(t(#"sometimesBy 1 (# gain 0.1) $ n "0""#), "0g0.1@0", "sometimesBy 1")
esit(t(#"sometimesBy 0 (# gain 0.1) $ n "0""#), "0@0", "sometimesBy 0")
esit(t(#"n "k7 k'2""#), "k70@0 k2@0.5", "akor")
esit(t(#"iter 4 $ n "0 1 2 3""#, 1), "1@0 2@0.25 3@0.5 0@0.75", "iter")
esit(t(#"(1/4) ~> n "0""#), "0@0.25", "kesir")
esit(t(#"n "0" |+ n (-2)"#), "-2@0", "eksi sayı")
if !t(#"n "0" # bilinmez 3"#).hasPrefix("HATA") { print("HATA: bilinmeyen ad geçti"); hata += 1 }
if !t(#"n "0 ("#).hasPrefix("HATA") { print("HATA: yarım ifade geçti"); hata += 1 }
let prog = TidalProgram.coz("""
d1 $ n "0" # s "pad"
d2 $ s "bd*2"   -- enerji 0.4-0.8
   # gain 0.3
d3 $ bozuk (
""")
esit("\(prog.satirlar.count) \(prog.hatalar.count)", "2 1", "program")
esit(prog.satirlar.count > 1 ? "\(prog.satirlar[1].enerji)" : "", "0.4...0.8", "enerji aralığı")
#endif
print(hata == 0 ? "muzik testleri geçti" : "\(hata) hata")
exit(hata == 0 ? 0 : 1)
