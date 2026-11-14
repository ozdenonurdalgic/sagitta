// Mac (Swift) ile Windows (TypeScript) düzeltme mantığının aynı sonucu verdiğini sınar.
// swiftc ile Diff.swift, Notes.swift, QuickNotes.swift'le birlikte derlenir (bkz. calistir.sh).
import Foundation

let data = FileHandle.standardInput.readDataToEndOfFile()
let cases = try! JSONSerialization.jsonObject(with: data) as! [[String: Any]]
var out: [[String: Any]] = []
func ch(_ c: Change) -> [String: Any] { ["before": c.before, "from": c.from, "to": c.to, "after": c.after, "hint": c.hint] }
for c in cases {
    let a = c["a"] as! String, b = c["b"] as! String
    var r: [String: Any] = [:]
    r["hunks"] = Diff.hunks(a, b).map { [$0.o.lowerBound, $0.o.upperBound, $0.c.lowerBound, $0.c.upperBound] }
    if let reg = Diff.region(old: a as NSString, new: b as NSString, includeTail: false, protect: 0) {
        r["region"] = [reg.0.location, reg.0.length, reg.1 ?? -1]
    }
    if let reg = Diff.region(old: a as NSString, new: b as NSString, includeTail: true, protect: 0) {
        r["regionT"] = [reg.0.location, reg.0.length, reg.1 ?? -1]
    }
    let chs = Diff.changes(original: a, corrected: b, pre: "Önce. ", post: " Sonra", base: 3)
    r["changes"] = chs.map(ch)
    let text = "Önce. " + a + " Sonra"
    let (fixed, applied) = Diff.applyReporting(chs, to: text)
    r["fixed"] = fixed
    let p = Diff.plan(chs, on: text, protecting: nil)
    let inv = Diff.inverse(of: p, original: text)
    r["inverse"] = inv.map(ch)
    r["back"] = Diff.apply(inv, to: fixed)
    r["applied"] = applied.count
    r["due"] = Diff.roundDue(old: a as NSString, new: b as NSString, protect: 0, waited: 0)
    r["quick"] = QuickNotes.changes(in: b, protect: 0).map(ch)
    let (st, ms) = QuickNotes.strip(b)
    r["strip"] = st
    r["reinsert"] = QuickNotes.reinsert(ms, stripped: st, corrected: st.uppercased())
    if let edits = c["edits"] as? [[String]] {
        let sent = Notes.scan(b as NSString).closed.map { (b as NSString).substring(with: $0) }
        r["notes"] = Notes.changes(edits: edits.map { ($0[0], $0[1]) }, sent: sent, in: b).map(ch)
    }
    r["clip"] = { let x = Diff.clip(NSRange(location: 0, length: (b as NSString).length), in: b as NSString, limit: 30); return [x.location, x.length] }()
    // Okuma (ReadingLogic)
    r["outline"] = ReadingLogic.outline(b).map { [$0.range.location, $0.range.length, $0.first, $0.words] as [Any] }
    r["echoes"] = ReadingLogic.echoes(b + " " + a).map { [$0.location, $0.length] }
    r["speech"] = ReadingLogic.speechQueue(b, from: 0).map { [$0.0.location, $0.0.length, $0.1] as [Any] }
    r["speechMid"] = ReadingLogic.speechQueue(b, from: (b as NSString).length / 2).map { [$0.0.location, $0.0.length] }
    r["fold"] = ReadingLogic.fold(b)
    r["stripNotes"] = ReadingLogic.stripNotes(b)
    r["cuts"] = ReadingLogic.parseCuts("=== 1 Ocak 2026, 10.00 ===\n\(a)\n\n=== 2 Ocak 2026, 11.30 ===\n\(b)\n\n").map { [$0.0, $0.1] }
    // Takvim
    let i = out.count
    let tarih = Date(timeIntervalSince1970: 1_700_000_000 + Double(i) * 86_400 * 37.3)
    let ist = TimeZone(identifier: "Europe/Istanbul")!
    r["temmet"] = TemmetSatiri.make(date: tarih, words: i * 137, tz: ist, dini: i % 2 == 0)
    r["temmetRange"] = TemmetSatiri.range(in: (b + "\n" + TemmetSatiri.make(date: tarih, words: 3, tz: ist) + "\nson") as NSString).map { [$0.location, $0.length] } ?? []
    r["sonCumle"] = Metin.lastSentence(b, limit: 40) ?? NSNull()
    r["kelime"] = Metin.wordCount(b)
    r["body"] = Metin.body(b)
    let v = Gunes.vakitler(for: tarih, lat: 41.0 + Double(i % 7) * 3, lon: 28.98 - Double(i % 5) * 20, tz: ist)
    r["vakit"] = [v.imsak, v.gunes, v.ogle, v.ikindi, v.aksam, v.yatsi, v.gunBasi].map { Int(($0.timeIntervalSince1970 * 1000).rounded()) }
    let tn = VakitIsigi.ton(at: tarih.addingTimeInterval(Double(i) * 3700), v)
    r["ton"] = [tn.r, tn.g, tn.b, tn.amount].map { ($0 * 1e9).rounded() / 1e9 }
    r["murekkep"] = MurekkepSayim.parse("gün: 2026-11-0\(i % 9)\n+" + b + "\n+++ x\n-silinen\n")
    out.append(r)
}
let o = try! JSONSerialization.data(withJSONObject: out, options: [.sortedKeys])
FileHandle.standardOutput.write(o)
