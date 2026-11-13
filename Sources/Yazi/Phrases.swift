import Foundation

/// Hazır kalıplar: dinî ifadelerin doğru yazımı ve birkaç kısaltma. Kurallar gibi yerelde
/// uygulanır (token harcamaz), kurallar.json'a yazılmaz, silinemez; Dinî paketle gelir (Paket.dini).
enum Phrases {
    struct Item {
        /// Düzenli ifade (büyük/küçük harfe duyarsız). Kısaltmalarda birebir metin.
        let pattern: String
        let to: String
        let shortcut: Bool
        var title: String { shortcut ? "\(pattern)  →  \(to)" : to }
    }

    static let items: [Item] = [
        Item(pattern: "selam[uüiı]n\\s+aleyk[uü]m", to: "selamün aleyküm", shortcut: false),
        Item(pattern: "aleyk[uü]m\\s*(?:es)?selam", to: "aleyküm selam", shortcut: false),
        Item(pattern: "in[sş]all?ah", to: "inşallah", shortcut: false),
        Item(pattern: "ma[sş]all?ah", to: "maşallah", shortcut: false),
        Item(pattern: "elhamd[uü]l[iı]ll?ah", to: "elhamdülillah", shortcut: false),
        Item(pattern: "s[uü]bhanall?ah", to: "sübhanallah", shortcut: false),
        Item(pattern: "esta[gğ]f[iıuü]r[uü]llah", to: "estağfurullah", shortcut: false),
        Item(pattern: "b[iı]smill?ah", to: "bismillah", shortcut: false),
        Item(pattern: "/sav", to: "sallallahu aleyhi ve sellem", shortcut: true),
        Item(pattern: "/ra", to: "radıyallahu anh", shortcut: true),
        Item(pattern: "/cc", to: "celle celâlühû", shortcut: true),
        Item(pattern: "/as", to: "aleyhisselam", shortcut: true),
    ]

    private static let tr = Locale(identifier: "tr_TR")

    private static let compiled: [(NSRegularExpression, Item)] = items.compactMap { it in
        let body = it.shortcut ? NSRegularExpression.escapedPattern(for: it.pattern) : it.pattern
        let pat = "(?<![\\p{L}\\p{N}])" + body + "(?![\\p{L}\\p{N}])"
        let opts: NSRegularExpression.Options = it.shortcut ? [] : [.caseInsensitive]
        return (try? NSRegularExpression(pattern: pat, options: opts)).map { ($0, it) }
    }

    /// Kalıpları uygular. İlk harfin büyüklüğü korunur (İnsallah → İnşallah).
    static func apply(to s: String) -> String {
        var out = s
        for (re, it) in compiled {
            let ns = out as NSString
            let matches = re.matches(in: out, range: NSRange(location: 0, length: ns.length))
            guard !matches.isEmpty else { continue }
            let m = NSMutableString(string: out)
            for r in matches.reversed() {
                let found = ns.substring(with: r.range)
                var to = it.to
                if !it.shortcut, let f = found.first {
                    let rest = String(to.dropFirst())
                    let head = String(to.prefix(1))
                    to = (f.isUppercase ? head.uppercased(with: tr) : head.lowercased(with: tr)) + rest
                }
                if found != to { m.replaceCharacters(in: r.range, with: to) }
            }
            out = m as String
        }
        return out
    }

    /// Kalıplar Türkçe yazımdır: Dinî paket açık ve yazı dili Türkçeyken uygulanır.
    static var active: Bool { Paket.dini.isOn && Dil.yazi == .tr }

    /// Düzeltme promptuna eklenen şapka satırı (yalnızca Türkçe).
    static func promptSuffix(_ d: Dil) -> String { d == .tr ? promptSuffixTR : "" }
    static let promptSuffixTR = "\nŞapkalı kelimeleri anlama göre yaz: hâlâ (henüz) / hala (babanın kız kardeşi), kâr (kazanç) / kar, âlem, hikâye."
}
