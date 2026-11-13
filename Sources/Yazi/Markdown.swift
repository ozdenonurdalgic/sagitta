import AppKit

/// Kılavuzdaki bir bölüm (## başlığı): kenar çubuğu ve arama için.
struct BelgeBolumu {
    let baslik: String
    /// Başlığın metindeki yeri.
    let konum: Int
    /// Başlıktan bir sonraki bölüme kadar.
    var aralik: NSRange
    /// Aramada kullanılan sadeleştirilmiş metin.
    var sade: String
}

/// Küçük bir Markdown çizici: başlıklar, paragraflar, listeler, alıntı, kod, ayraç,
/// **kalın**, *italik*, `kod` ve [bağlantı](adres). WebKit gerekmez; Theme yazı tipleriyle çizer.
/// HTML yorumları (<!-- … -->) gösterilmez.
enum MarkdownCizer {
    typealias Nitelik = [NSAttributedString.Key: Any]

    static func ciz(_ kaynak: String, govde: CGFloat = 15) -> (NSAttributedString, [BelgeBolumu]) {
        let temiz = kaynak.replacingOccurrences(of: "<!--[\\s\\S]*?-->", with: "", options: .regularExpression)
        let out = NSMutableAttributedString()
        var bolumler: [BelgeBolumu] = []
        var paragraf: [String] = []
        var liste: (girinti: Int, isaret: String, metin: String)?
        var kodda = false
        var kod: [String] = []

        let govdeFont = Pastel.font(govde)

        func ps(once: CGFloat = 0, sonra: CGFloat = 10, bas: CGFloat = 0, ilk: CGFloat? = nil,
                satir: CGFloat = 1.35, hiza: NSTextAlignment = .natural) -> NSMutableParagraphStyle {
            let p = NSMutableParagraphStyle()
            p.paragraphSpacingBefore = once
            p.paragraphSpacing = sonra
            p.headIndent = bas
            p.firstLineHeadIndent = ilk ?? bas
            p.lineHeightMultiple = satir
            p.alignment = hiza
            p.baseWritingDirection = .leftToRight
            return p
        }

        func paragrafiBitir() {
            guard !paragraf.isEmpty else { return }
            let metin = paragraf.joined(separator: " ")
            paragraf = []
            satirIci(metin, [.font: govdeFont, .foregroundColor: Theme.ink, .paragraphStyle: ps()], out)
            out.append(NSAttributedString(string: "\n", attributes: [.font: govdeFont, .paragraphStyle: ps()]))
        }

        func listeyiBitir() {
            guard let l = liste else { return }
            liste = nil
            let girinti = CGFloat(l.girinti) * 20 + 6
            let p = ps(sonra: 5, bas: girinti + 20, ilk: girinti)
            p.tabStops = [NSTextTab(textAlignment: .left, location: girinti + 20)]
            let isaretFont = l.isaret == "•" ? Pastel.font(govde) : Pastel.ui(govde - 2, medium: true)
            out.append(NSAttributedString(string: l.isaret + "\t", attributes: [
                .font: isaretFont, .foregroundColor: Theme.lavender, .paragraphStyle: p]))
            satirIci(l.metin, [.font: govdeFont, .foregroundColor: Theme.ink, .paragraphStyle: p], out)
            out.append(NSAttributedString(string: "\n", attributes: [.font: govdeFont, .paragraphStyle: p]))
        }

        func herseyiBitir() { paragrafiBitir(); listeyiBitir() }

        for satir in temiz.components(separatedBy: "\n") {
            let t = satir.trimmingCharacters(in: .whitespaces)

            if t.hasPrefix("```") {
                herseyiBitir()
                if kodda {
                    let f = Pastel.mono(govde - 2)
                    for (i, k) in kod.enumerated() {
                        let p = ps(once: i == 0 ? 2 : 0, sonra: i == kod.count - 1 ? 12 : 0, bas: 18, satir: 1.25)
                        out.append(NSAttributedString(string: (k.isEmpty ? " " : k) + "\n", attributes: [
                            .font: f, .foregroundColor: Theme.ink, .backgroundColor: Theme.card, .paragraphStyle: p]))
                    }
                    kod = []
                }
                kodda.toggle()
                continue
            }
            if kodda { kod.append(satir); continue }

            if t.isEmpty { herseyiBitir(); continue }

            // Başlıklar
            if let m = t.range(of: "^#{1,3} ", options: .regularExpression) {
                herseyiBitir()
                let seviye = t.distance(from: m.lowerBound, to: m.upperBound) - 1
                let metin = String(t[m.upperBound...])
                let (boy, once, sonra): (CGFloat, CGFloat, CGFloat) =
                    seviye == 1 ? (govde * 1.8, 4, 16) : seviye == 2 ? (govde * 1.38, 26, 10) : (govde * 1.12, 14, 6)
                let font = seviye == 3 ? Pastel.font(boy, bold: true) : Pastel.font(boy)
                let renk = seviye == 3 ? Theme.lavender : Theme.ink
                let yer = out.length
                if seviye == 2 {
                    bolumler.append(BelgeBolumu(baslik: metin, konum: yer, aralik: NSRange(location: yer, length: 0), sade: ""))
                }
                satirIci(metin, [.font: font, .foregroundColor: renk, .paragraphStyle: ps(once: once, sonra: sonra, satir: 1.15)], out)
                out.append(NSAttributedString(string: "\n", attributes: [.font: font, .paragraphStyle: ps(once: once, sonra: sonra, satir: 1.15)]))
                continue
            }

            // Ayraç
            if t == "---" || t == "***" || t == "* * *" {
                herseyiBitir()
                out.append(NSAttributedString(string: "·   ·   ·\n", attributes: [
                    .font: Pastel.font(govde), .foregroundColor: Theme.faint,
                    .paragraphStyle: ps(once: 8, sonra: 18, hiza: .center)]))
                continue
            }

            // Alıntı
            if t.hasPrefix(">") {
                herseyiBitir()
                let metin = String(t.dropFirst()).trimmingCharacters(in: .whitespaces)
                satirIci(metin, [.font: Pastel.font(govde, italic: true), .foregroundColor: Theme.lavender,
                                 .paragraphStyle: ps(sonra: 10, bas: 22)], out)
                out.append(NSAttributedString(string: "\n", attributes: [.font: govdeFont, .paragraphStyle: ps(sonra: 10, bas: 22)]))
                continue
            }

            // Liste maddesi
            let bosluk = satir.prefix { $0 == " " }.count
            if let m = t.range(of: "^([-*•]|[0-9]+\\.) ", options: .regularExpression) {
                herseyiBitir()
                let isaret = String(t[m.lowerBound..<m.upperBound]).trimmingCharacters(in: .whitespaces)
                liste = (min(3, bosluk / 2), ["-", "*", "•"].contains(isaret) ? "•" : isaret, String(t[m.upperBound...]))
                continue
            }
            // Maddenin devamı
            if liste != nil, bosluk >= 2 {
                liste!.metin += " " + t
                continue
            }
            listeyiBitir()
            paragraf.append(t)
        }
        if kodda {
            let f = Pastel.mono(govde - 2)
            for k in kod {
                out.append(NSAttributedString(string: k + "\n", attributes: [.font: f, .foregroundColor: Theme.ink,
                                                                            .paragraphStyle: ps(sonra: 0, bas: 18)]))
            }
        }
        herseyiBitir()

        // Bölüm aralıkları ve arama metni.
        let ns = out.string as NSString
        for i in bolumler.indices {
            let bas = bolumler[i].konum
            let son = i + 1 < bolumler.count ? bolumler[i + 1].konum : ns.length
            bolumler[i].aralik = NSRange(location: bas, length: son - bas)
            bolumler[i].sade = Pastel.sade(ns.substring(with: bolumler[i].aralik))
        }
        return (out, bolumler)
    }

    /// Satır içi biçimler: **kalın**, *italik*, `kod`, [bağlantı](adres), \kaçış.
    static func satirIci(_ s: String, _ temel: Nitelik, _ out: NSMutableAttributedString) {
        let chars = Array(s)
        var i = 0
        var kalin = false, italik = false
        var tampon = ""
        let font = temel[.font] as? NSFont ?? Pastel.font(15)

        func nitelik() -> Nitelik {
            var a = temel
            var f = font
            if kalin { f = NSFontManager.shared.convert(f, toHaveTrait: .boldFontMask) }
            if italik { f = NSFontManager.shared.convert(f, toHaveTrait: .italicFontMask) }
            a[.font] = f
            return a
        }
        func bosalt() {
            guard !tampon.isEmpty else { return }
            out.append(NSAttributedString(string: tampon, attributes: nitelik()))
            tampon = ""
        }
        func ara(_ c: Character, from: Int) -> Int? {
            var j = from
            while j < chars.count { if chars[j] == c { return j }; j += 1 }
            return nil
        }

        while i < chars.count {
            let c = chars[i]
            if c == "\\", i + 1 < chars.count { tampon.append(chars[i + 1]); i += 2; continue }
            if c == "`", let son = ara("`", from: i + 1) {
                bosalt()
                var a = temel
                a[.font] = Pastel.mono(max(10, font.pointSize - 1.5))
                a[.backgroundColor] = Theme.card
                out.append(NSAttributedString(string: "\u{2009}" + String(chars[(i + 1)..<son]) + "\u{2009}", attributes: a))
                i = son + 1
                continue
            }
            if c == "*", i + 1 < chars.count, chars[i + 1] == "*" { bosalt(); kalin.toggle(); i += 2; continue }
            if c == "*", (i + 1 < chars.count && chars[i + 1] != " ") || italik { bosalt(); italik.toggle(); i += 1; continue }
            if c == "[", let kap = ara("]", from: i + 1), kap + 1 < chars.count, chars[kap + 1] == "(",
               let par = ara(")", from: kap + 2) {
                bosalt()
                let metin = String(chars[(i + 1)..<kap])
                let adres = String(chars[(kap + 2)..<par])
                if let u = URL(string: adres) ?? URL(string: adres.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") {
                    var a = nitelik()
                    a[.link] = u
                    out.append(NSAttributedString(string: metin, attributes: a))
                } else {
                    tampon += metin
                }
                i = par + 1
                continue
            }
            tampon.append(c)
            i += 1
        }
        bosalt()
    }
}
