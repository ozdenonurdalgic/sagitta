// Derle: swiftc -o /tmp/mt Sources/Yazi/MuzikDesen.swift Sources/Yazi/MuzikDuygu.swift scripts/test/muzik_test.swift -module-name M  (main.swift adıyla)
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
print(hata == 0 ? "muzik testleri geçti" : "\(hata) hata")
exit(hata == 0 ? 0 : 1)
