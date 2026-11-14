// Derin okuma (fn 3) mantığı için sınama.
//   mkdir -p /tmp/d && cp scripts/test/derin_test.swift /tmp/d/main.swift &&
//   swiftc Sources/Yazi/ReadingLogic.swift Sources/Yazi/DerinOkumaMantik.swift /tmp/d/main.swift -o /tmp/d/t && /tmp/d/t
import Foundation

var fails = 0
func check(_ c: Bool, _ m: String, line: Int = #line) { if !c { fails += 1; print("HATA \(line): \(m)") } }
typealias M = DerinOkumaMantik

let bism = "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n"
let text = bism + "Bir. İki cümle.\n\nÜç ⟦not⟧ dört. Beş son\n⟦yalnız not⟧\n\nAltı yedi."
let ns = text as NSString
func s(_ r: NSRange) -> String { ns.substring(with: r) }

// İleri mod: imleç sonda → son paragrafın son cümlesi en önde.
var p = M.parcalar(ns, imlec: ns.length)
check(!p.contains { s($0.range).contains("بِسْمِ") }, "bismillah dışarıda")
check(p.last.map { s($0.range) } == "Altı yedi.", "son parça \(p.last.map { s($0.range) } ?? "")")
check(p.last?.tur == .simdiki && p.last?.z == M.simdikiZ, "son cümle önde")
// Parçalar sıralı ve örtüşmez.
for (a, b) in zip(p, p.dropFirst()) { check(a.range.upperBound <= b.range.location, "sıra \(s(a.range)) / \(s(b.range))") }
// Not ayrı katmanda.
let not = p.first { s($0.range) == "⟦not⟧" }
check(not?.tur == .not && not?.z == M.notZ, "not katmanı")
// Yalnız nottan oluşan paragraf da gösterilir.
check(p.contains { s($0.range) == "⟦yalnız not⟧" }, "yalnız not paragrafı")
// İlk paragraf en geride: 3 paragraf uzakta.
let ilk = p.first!
check(s(ilk.range).hasPrefix("Bir."), "ilk parça \(s(ilk.range))")
check(abs(ilk.z - max(M.enGeri, M.paragrafZ - 3 * M.adim)) < 1e-9, "ilk z \(ilk.z)")

// Serbest mod: imleç "Üç" cümlesinin içinde → o cümle önde, sonraki paragraflar da geride.
let ic = (text as NSString).range(of: "dört").location
p = M.parcalar(ns, imlec: ic)
let sim = p.filter { $0.tur == .simdiki }.map { s($0.range) }
check(sim == ["Üç ", " dört."], "şu anki cümle (not hariç) \(sim)")
let alti = p.first { s($0.range).hasPrefix("Altı") }
check(alti.map { abs($0.z - (M.paragrafZ - 2 * M.adim)) < 1e-9 } == true, "sonraki paragraf geride \(alti?.z ?? 0)")

// Boş metin.
check(M.parcalar("" as NSString, imlec: 0).isEmpty, "boş")
check(M.parcalar(bism as NSString, imlec: 3).isEmpty, "yalnız bismillah")

// Sıçrama: 0'da 0, tepe 1, sonra oturur.
check(M.sicrama(0) == 0 && abs(M.sicrama(0.35) - 1) < 1e-9 && M.sicrama(3) == 0, "sıçrama")
// Kayma: öndeki parça kopyalarda ayrılır.
check(M.kayma(z: 1, birim: 10, sag: false) == -5 && M.kayma(z: 1, birim: 10, sag: true) == 5, "kayma")

// Sıçratma: aralığın içi öne çıkar, parçalar bölünür.
let tek = [M.Parca(range: NSRange(location: 0, length: 10), z: 0.2, tur: .metin)]
let sc = M.sicrat(tek, [(NSRange(location: 3, length: 4), 0.5)])
check(sc.map(\.range.location) == [0, 3, 7] && sc.map(\.range.length) == [3, 4, 3], "sıçrat bölme \(sc)")
check(abs(sc[1].z - 0.7) < 1e-9 && sc[0].z == 0.2, "sıçrat z")
check(M.sicrat(tek, []) == tek, "sıçrat boş")

print(fails == 0 ? "derin okuma: hepsi geçti" : "derin okuma: \(fails) hata")
exit(fails == 0 ? 0 : 1)
